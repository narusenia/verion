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


#line 606
void writeLightingZero_0(uint pixel_0, float3 emission_0, KernelContext_0 thread* kernelContext_5)
{
    uint lo_0 = 89U * pixel_0;

#line 608
    uint i_2 = 0U;
    for(;;)
    {

#line 609
        if(i_2 < 12U)
        {
        }
        else
        {

#line 609
            break;
        }

#line 610
        *(kernelContext_5->lightingOut_0+(lo_0 + i_2)) = 0.0f;

#line 609
        i_2 = i_2 + 1U;

#line 609
    }

    *(kernelContext_5->lightingOut_0+(lo_0 + 12U)) = emission_0.x;
    *(kernelContext_5->lightingOut_0+(lo_0 + 13U)) = emission_0.y;
    *(kernelContext_5->lightingOut_0+(lo_0 + 14U)) = emission_0.z;

#line 613
    i_2 = 15U;
    for(;;)
    {

#line 614
        if(i_2 < 89U)
        {
        }
        else
        {

#line 614
            break;
        }

#line 615
        *(kernelContext_5->lightingOut_0+(lo_0 + i_2)) = 0.0f;

#line 614
        i_2 = i_2 + 1U;

#line 614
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


#line 517
float opacityAt_0(uint instIdx_1, uint prim_0, float2 bary_1, KernelContext_0 thread* kernelContext_16)
{
    uint _S89 = instIdx_1 * 16U;

#line 519
    uint mi_0 = kernelContext_16->instances_0[_S89 + 2U] * 44U;
    float op_0 = kernelContext_16->materials_0[mi_0 + 22U];
    uint tex_0 = uint(kernelContext_16->materials_0[mi_0 + 23U]);

#line 521
    bool _S90;
    if(tex_0 > 0U)
    {

#line 522
        _S90 = op_0 > 0.0f;

#line 522
    }
    else
    {

#line 522
        _S90 = false;

#line 522
    }

#line 522
    float op_1;

#line 522
    if(_S90)
    {
        uint tri_0 = kernelContext_16->instances_0[_S89 + 1U] + 3U * prim_0;
        uint vo_0 = kernelContext_16->instances_0[_S89];



        uint _S91 = 8U * (kernelContext_16->indices_0[tri_0] + vo_0);

#line 529
        float2 uv0_0 = float2(kernelContext_16->uvs_0[_S91], kernelContext_16->uvs_0[_S91 + 1U]);
        uint _S92 = 8U * (kernelContext_16->indices_0[tri_0 + 1U] + vo_0);
        uint _S93 = 8U * (kernelContext_16->indices_0[tri_0 + 2U] + vo_0);
        float2 uv_0 = uv0_0 + float2(bary_1.x)  * (float2(kernelContext_16->uvs_0[_S92], kernelContext_16->uvs_0[_S92 + 1U]) - uv0_0) + float2(bary_1.y)  * (float2(kernelContext_16->uvs_0[_S93], kernelContext_16->uvs_0[_S93 + 1U]) - uv0_0);

#line 532
        op_1 = op_0 * (((&kernelContext_16->texHeap_0->textures_0)->data_0[tex_0 - 1U]).sample((kernelContext_16->texHeap_0->linearSampler_0), (uv_0), level((0.0f)))).x;

#line 522
    }
    else
    {

#line 522
        op_1 = op_0;

#line 522
    }

#line 537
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


#line 540 "shaders/aerion/resolve_direct.slang"
float shadowTransmittance_0(float3 o_6, float3 d_3, float tmax_0, KernelContext_0 thread* kernelContext_17)
{

#line 540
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

#line 552
            bool _S95 = ((&q_1)->next());

#line 552
            if(_S95)
            {
            }
            else
            {

#line 552
                break;
            }

#line 552
        }
        uint _S96 = (_slang_committed_intersection_type_to_uint((&q_1)->get_committed_intersection_type()));

#line 553
        if(_S96 == 1U)
        {

#line 553
            _S94 = 0.0f;

#line 553
        }
        else
        {

#line 553
            _S94 = 1.0f;

#line 553
        }

#line 553
        return _S94;
    }

#line 553
    uint layer_0 = 0U;

#line 553
    float3 _S97 = o_6;

#line 553
    _S94 = tmax_0;

#line 553
    float trans_0 = 1.0f;


    for(;;)
    {

#line 556
        if(layer_0 < 8U)
        {
        }
        else
        {

#line 556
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

#line 565
            bool _S98 = ((&q_2)->next());

#line 565
            if(_S98)
            {
            }
            else
            {

#line 565
                break;
            }

#line 565
        }
        uint _S99 = (_slang_committed_intersection_type_to_uint((&q_2)->get_committed_intersection_type()));

#line 566
        if(_S99 != 1U)
        {

#line 567
            return trans_0;
        }

#line 568
        uint _S100 = ((&q_2)->get_committed_instance_id());

#line 568
        uint _S101 = ((&q_2)->get_committed_primitive_id());

#line 568
        float2 _S102 = ((&q_2)->get_committed_triangle_barycentric_coord());

#line 568
        float _S103 = opacityAt_0(_S100, _S101, _S102, kernelContext_17);
        float trans_1 = trans_0 * (1.0f - clamp(_S103, 0.0f, 1.0f));
        if(trans_1 < 0.004999999888241291f)
        {

#line 571
            return 0.0f;
        }

#line 572
        float _S104 = ((&q_2)->get_committed_distance());

#line 572
        float adv_0 = _S104 + 9.9999997473787516e-05f;
        float3 _S105 = _S97 + d_3 * float3(adv_0) ;
        float _S106 = _S94 - adv_0;
        if(_S106 <= 0.0f)
        {

#line 576
            return trans_1;
        }

#line 556
        layer_0 = layer_0 + 1U;

#line 556
        _S97 = _S105;

#line 556
        _S94 = _S106;

#line 556
        trans_0 = trans_1;

#line 556
    }

#line 578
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
    float dispersion_0;
    float fSel_0;
    float coat_0;
    float coatAlpha_0;
    float coatP_0;
    float3 sheenColor_0;
    float sheenAlpha_0;
    float sheenP_0;
};


#line 463
float3 multiscatterFactor_0(const Surface_0 thread* s_4, float cosO_2, KernelContext_0 thread* kernelContext_19)
{
    if(kernelContext_19->params_0[10U] == 0U)
    {

#line 466
        return float3(1.0f) ;
    }

#line 466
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


#line 457
struct Lobes_0
{
    float3 diffuse_0;
    float3 specular_0;
};


#line 472
Lobes_0 evalLobes_0(const Surface_0 thread* s_5, float3 woL_0, float3 wiL_0, KernelContext_0 thread* kernelContext_20)
{
    float3 hh_0 = normalize(woL_0 + wiL_0);
    float _S120 = max(dot(woL_0, hh_0), 0.0f);
    float _S121 = woL_0.z;

#line 476
    float _S122 = 4.0f * _S121;

#line 476
    float core_0 = DAniso_0(hh_0, s_5->alphaX_0, s_5->alphaY_0) * G1Aniso_0(woL_0, s_5->alphaX_0, s_5->alphaY_0) * G1Aniso_0(wiL_0, s_5->alphaX_0, s_5->alphaY_0) / _S122;

#line 476
    float _S123 = s_5->transmission_0;

    thread Lobes_0 l_1;

#line 478
    bool outSide_0;

    if((s_5->transmission_0) > 0.0f)
    {

#line 480
        outSide_0 = (s_5->dispersion_0) > 9.9999997473787516e-05f;

#line 480
    }
    else
    {

#line 480
        outSide_0 = false;

#line 480
    }

#line 480
    float3 dielSpec_0;

#line 480
    if(outSide_0)
    {

#line 480
        float _S124 = s_5->ior_0;

        float h_6 = (s_5->ior_0 - 1.0f) * 0.02500000037252903f * s_5->dispersion_0;
        float _S125 = max(s_5->ior_0 - h_6, 1.0f);
        float _S126 = max(s_5->ior_0, 1.0f);
        float _S127 = max(s_5->ior_0 + h_6, 1.0f);
        if((s_5->eta_1) >= 1.0f)
        {

#line 486
            outSide_0 = true;

#line 486
        }
        else
        {

#line 486
            outSide_0 = _S124 <= 1.0f;

#line 486
        }

#line 486
        float _S128;

        if(outSide_0)
        {

#line 488
            _S128 = _S125;

#line 488
        }
        else
        {

#line 488
            _S128 = 1.0f / _S125;

#line 488
        }

#line 488
        float _S129 = fresnelDielectric_0(_S120, _S128);
        if(outSide_0)
        {

#line 489
            _S128 = _S126;

#line 489
        }
        else
        {

#line 489
            _S128 = 1.0f / _S126;

#line 489
        }

#line 489
        float _S130 = fresnelDielectric_0(_S120, _S128);
        if(outSide_0)
        {

#line 490
            _S128 = _S127;

#line 490
        }
        else
        {

#line 490
            _S128 = 1.0f / _S127;

#line 490
        }

#line 490
        dielSpec_0 = float3((1.0f - s_5->metallic_0))  * (float3(_S123)  * float3(_S129, _S130, fresnelDielectric_0(_S120, _S128)) + float3((1.0f - _S123))  * float3(fresnelDielectric_0(_S120, _S125), fresnelDielectric_0(_S120, _S126), fresnelDielectric_0(_S120, _S127))) * float3(core_0) ;

#line 480
    }
    else
    {

#line 480
        dielSpec_0 = float3(((1.0f - s_5->metallic_0) * (_S123 * fresnelDielectric_0(_S120, s_5->eta_1) + (1.0f - _S123) * fresnelDielectric_0(_S120, s_5->ior_0)) * core_0)) ;

#line 480
    }

#line 480
    float _S131 = s_5->metallic_0;

#line 480
    float3 _S132 = s_5->albedo_0;

#line 501
    float3 _S133 = float3(s_5->metallic_0)  * schlick_0(s_5->albedo_0, _S120);

#line 501
    float3 _S134 = multiscatterFactor_0(s_5, _S121, kernelContext_20);

#line 501
    (&l_1)->specular_0 = _S133 * _S134 * float3(core_0)  + dielSpec_0;
    float _S135 = wiL_0.z;

#line 502
    (&l_1)->diffuse_0 = float3(((1.0f - _S131) * (1.0f - _S123) * (1.0f - s_5->fSel_0)))  * _S132 * float3((_S135 / 3.1415927410125732f)) ;

#line 502
    float _S136 = s_5->sheenP_0;
    if((s_5->sheenP_0) > 0.0f)
    {

#line 503
        float3 _S137 = float3((1.0f - _S136)) ;

        (&l_1)->specular_0 = _S137 * (&l_1)->specular_0 + s_5->sheenColor_0 * float3(sheenCore_0(_S121, _S135, hh_0.z, s_5->sheenAlpha_0)) ;
        (&l_1)->diffuse_0 = (&l_1)->diffuse_0 * _S137;

#line 503
    }

#line 503
    float _S138 = s_5->coat_0;

#line 508
    if((s_5->coat_0) > 0.0f)
    {

#line 508
        float3 _S139 = float3((1.0f - s_5->coatP_0)) ;


        (&l_1)->specular_0 = _S139 * (&l_1)->specular_0 + float3((_S138 * fresnelDielectric_0(_S120, 1.5f) * (D_0(hh_0.z, s_5->coatAlpha_0) * G1_0(_S121, s_5->coatAlpha_0) * G1_0(_S135, s_5->coatAlpha_0) / _S122))) ;
        (&l_1)->diffuse_0 = (&l_1)->diffuse_0 * _S139;

#line 508
    }

#line 514
    return l_1;
}


#line 64
float lum_0(float3 c_1)
{

#line 64
    return dot(c_1, float3(0.2125999927520752f, 0.71520000696182251f, 0.072200000286102295f));
}


#line 581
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

#line 591
    bool _S140;

    if(any(isnan(u_4)))
    {

#line 593
        _S140 = true;

#line 593
    }
    else
    {

#line 593
        _S140 = any(isinf(u_4));

#line 593
    }

#line 593
    if(_S140)
    {

#line 593
        _S140 = true;

#line 593
    }
    else
    {

#line 593
        _S140 = any(isnan(s_7));

#line 593
    }

#line 593
    if(_S140)
    {

#line 593
        _S140 = true;

#line 593
    }
    else
    {

#line 593
        _S140 = any(isinf(s_7));

#line 593
    }

#line 593
    if(_S140)
    {

#line 594
        return;
    }

#line 595
    uint _S141 = min(slot_0, 3U);
    float w_5 = lum_0(u_4);
    float wd_0 = w_5 + lum_0(s_7);
    (&(*slots_0)[_S141])->u_3 = (&(*slots_0)[_S141])->u_3 + u_4;
    (&(*slots_0)[_S141])->w_4 = (&(*slots_0)[_S141])->w_4 + w_5;
    (&(*slots_0)[_S141])->wr_0 = (&(*slots_0)[_S141])->wr_0 + w_5 * r_5;
    (&(*slots_0)[_S141])->s_6 = (&(*slots_0)[_S141])->s_6 + s_7;
    (&(*slots_0)[_S141])->wdWi_0 = (&(*slots_0)[_S141])->wdWi_0 + float3(wd_0)  * wi_0;
    (&(*slots_0)[_S141])->wdLit_0 = (&(*slots_0)[_S141])->wdLit_0 + wd_0 * lit_0;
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
    uint _S142 = min(uint(x_3), n_4 - 1U);

    uint _S143 = base_1 + 2U * _S142;

#line 330
    uint _S144;

#line 330
    if((x_3 - float(_S142)) < table_0[_S143])
    {

#line 330
        _S144 = _S142;

#line 330
    }
    else
    {

#line 330
        _S144 = (as_type<uint>((table_0[_S143 + 1U])));

#line 330
    }

#line 330
    return _S144;
}


#line 117
float3 transformPoint_0(uint base_2, float3 p_4, KernelContext_0 thread* kernelContext_21)
{

#line 117
    InstXform_0 _S145 = loadInstXform_0(base_2, kernelContext_21);

#line 117
    thread InstXform_0 _S146 = _S145;

#line 117
    float3 _S147 = xformPoint_0(&_S146, p_4);

    return _S147;
}


#line 137
float3 transformNormal_0(uint base_3, float3 n_5, KernelContext_0 thread* kernelContext_22)
{

#line 137
    InstXform_0 _S148 = loadInstXform_0(base_3, kernelContext_22);

#line 137
    thread InstXform_0 _S149 = _S148;

#line 137
    NormalXform_0 _S150 = makeNormalXform_0(&_S149);

#line 137
    thread NormalXform_0 _S151 = _S150;

#line 137
    float3 _S152 = xformNormal_0(&_S151, n_5);

    return _S152;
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


#line 618
void writeLightingFull_0(uint pixel_1, float3 directDiffuse_0, float3 indirectDiffuse_0, float3 specular_1, float3 emission_1, float visLit_0, float visTotal_0, const array<SlotAccum_0, int(4)> thread* slots_1, uint slotMask_0, const array<float3, int(8)> thread* lightGroups_0, KernelContext_0 thread* kernelContext_23)
{

#line 630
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

#line 647
    uint slot_1 = 0U;
    for(;;)
    {

#line 648
        if(slot_1 < 4U)
        {
        }
        else
        {

#line 648
            break;
        }
        if((slotMask_0 & (1U << slot_1)) == 0U)
        {

#line 651
            slot_1 = slot_1 + 1U;

#line 648
            continue;
        }


        uint o_8 = lo_1 + 17U + 12U * slot_1;

#line 652
        uint _S153 = slot_1;

#line 652
        float3 _S154 = (&(*slots_1)[_S153])->u_3;
        *(kernelContext_23->lightingOut_0+o_8) = (&(*slots_1)[_S153])->u_3.x;
        *(kernelContext_23->lightingOut_0+(o_8 + 1U)) = _S154.y;
        *(kernelContext_23->lightingOut_0+(o_8 + 2U)) = _S154.z;
        *(kernelContext_23->lightingOut_0+(o_8 + 3U)) = (&(*slots_1)[_S153])->w_4;
        *(kernelContext_23->lightingOut_0+(o_8 + 4U)) = (&(*slots_1)[_S153])->wr_0;

#line 657
        float3 _S155 = (&(*slots_1)[_S153])->s_6;
        *(kernelContext_23->lightingOut_0+(o_8 + 5U)) = (&(*slots_1)[_S153])->s_6.x;
        *(kernelContext_23->lightingOut_0+(o_8 + 6U)) = _S155.y;
        *(kernelContext_23->lightingOut_0+(o_8 + 7U)) = _S155.z;

#line 660
        float3 _S156 = (&(*slots_1)[_S153])->wdWi_0;
        *(kernelContext_23->lightingOut_0+(o_8 + 8U)) = (&(*slots_1)[_S153])->wdWi_0.x;
        *(kernelContext_23->lightingOut_0+(o_8 + 9U)) = _S156.y;
        *(kernelContext_23->lightingOut_0+(o_8 + 10U)) = _S156.z;
        *(kernelContext_23->lightingOut_0+(o_8 + 11U)) = (&(*slots_1)[_S153])->wdLit_0;

#line 648
        slot_1 = slot_1 + 1U;

#line 648
    }

#line 648
    uint g_0 = 0U;

#line 666
    for(;;)
    {

#line 666
        if(g_0 < 8U)
        {
        }
        else
        {

#line 666
            break;
        }
        uint go_0 = lo_1 + 65U + g_0 * 3U;

#line 668
        float3 _S157 = (*lightGroups_0)[g_0];
        *(kernelContext_23->lightingOut_0+go_0) = (*lightGroups_0)[g_0].x;
        *(kernelContext_23->lightingOut_0+(go_0 + 1U)) = _S157.y;
        *(kernelContext_23->lightingOut_0+(go_0 + 2U)) = _S157.z;

#line 666
        g_0 = g_0 + 1U;

#line 666
    }

#line 673
    return;
}


[[kernel]] void resolve_direct(uint3 tid_0 [[thread_position_in_grid]], uint device* params_1 [[buffer(15)]], texture2d<uint, access::sample> vbuffer_1 [[texture(0)]], float device* envPixels_1 [[buffer(11)]], float device* beautyOut_1 [[buffer(16)]], texture2d<float, access::read_write> texDirectOut_1 [[texture(1)]], texture2d<float, access::read_write> texIndirectOut_1 [[texture(2)]], texture2d<float, access::read_write> texSpecOut_1 [[texture(3)]], texture2d<float, access::read_write> texEmissiveOut_1 [[texture(4)]], float device* lightingOut_1 [[buffer(17)]], texture2d<float, access::read_write> texGuideOut_1 [[texture(5)]], texture2d<uint, access::read_write> texIdsOut_1 [[texture(6)]], float device* normalsOut_1 [[buffer(18)]], float device* albedoDepth_1 [[buffer(19)]], uint device* objectIds_1 [[buffer(20)]], uint device* materialIds_1 [[buffer(21)]], float device* coverage_1 [[buffer(22)]], float device* motionOut_1 [[buffer(23)]], float device* uvSdfOut_1 [[buffer(24)]], float device* tangentOut_1 [[buffer(25)]], uint device* instances_1 [[buffer(5)]], uint device* indices_1 [[buffer(4)]], float device* positions_1 [[buffer(2)]], float device* materials_1 [[buffer(7)]], float device* uvs_1 [[buffer(12)]], float device* vnormals_1 [[buffer(13)]], TexHeap_default_0 constant* texHeap_1 [[buffer(0)]], float device* prevPositions_1 [[buffer(3)]], float device* prevInstances_1 [[buffer(6)]], float device* vfaceSdf_1 [[buffer(14)]], uint device* lights_1 [[buffer(8)]], metal::raytracing::acceleration_structure<metal::raytracing::instancing> scene_1 [[buffer(1)]], float device* emitters_1 [[buffer(9)]], float device* emitCdf_1 [[buffer(10)]])
{

#line 677
    bool _S158;

#line 677
    float dist_0;

#line 677
    float lcWrap_0;

#line 677
    float lLift_0;

#line 677
    float3 wi_1;

#line 677
    float3 liRad_0;

#line 677
    float3 lSpec_0;

#line 677
    float3 lSpec_1;

#line 677
    thread KernelContext_0 kernelContext_24;

#line 677
    (&kernelContext_24)->params_0 = params_1;

#line 677
    (&kernelContext_24)->vbuffer_0 = vbuffer_1;

#line 677
    (&kernelContext_24)->envPixels_0 = envPixels_1;

#line 677
    (&kernelContext_24)->beautyOut_0 = beautyOut_1;

#line 677
    (&kernelContext_24)->texDirectOut_0 = texDirectOut_1;

#line 677
    (&kernelContext_24)->texIndirectOut_0 = texIndirectOut_1;

#line 677
    (&kernelContext_24)->texSpecOut_0 = texSpecOut_1;

#line 677
    (&kernelContext_24)->texEmissiveOut_0 = texEmissiveOut_1;

#line 677
    (&kernelContext_24)->lightingOut_0 = lightingOut_1;

#line 677
    (&kernelContext_24)->texGuideOut_0 = texGuideOut_1;

#line 677
    (&kernelContext_24)->texIdsOut_0 = texIdsOut_1;

#line 677
    (&kernelContext_24)->normalsOut_0 = normalsOut_1;

#line 677
    (&kernelContext_24)->albedoDepth_0 = albedoDepth_1;

#line 677
    (&kernelContext_24)->objectIds_0 = objectIds_1;

#line 677
    (&kernelContext_24)->materialIds_0 = materialIds_1;

#line 677
    (&kernelContext_24)->coverage_0 = coverage_1;

#line 677
    (&kernelContext_24)->motionOut_0 = motionOut_1;

#line 677
    (&kernelContext_24)->uvSdfOut_0 = uvSdfOut_1;

#line 677
    (&kernelContext_24)->tangentOut_0 = tangentOut_1;

#line 677
    (&kernelContext_24)->instances_0 = instances_1;

#line 677
    (&kernelContext_24)->indices_0 = indices_1;

#line 677
    (&kernelContext_24)->positions_0 = positions_1;

#line 677
    (&kernelContext_24)->materials_0 = materials_1;

#line 677
    (&kernelContext_24)->uvs_0 = uvs_1;

#line 677
    (&kernelContext_24)->vnormals_0 = vnormals_1;

#line 677
    (&kernelContext_24)->texHeap_0 = texHeap_1;

#line 677
    (&kernelContext_24)->prevPositions_0 = prevPositions_1;

#line 677
    (&kernelContext_24)->prevInstances_0 = prevInstances_1;

#line 677
    (&kernelContext_24)->vfaceSdf_0 = vfaceSdf_1;

#line 677
    (&kernelContext_24)->lights_0 = lights_1;

#line 677
    (&kernelContext_24)->scene_0 = scene_1;

#line 677
    (&kernelContext_24)->emitters_0 = emitters_1;

#line 677
    (&kernelContext_24)->emitCdf_0 = emitCdf_1;

    uint w_6 = params_1[0U];
    uint h_7 = params_1[1U];
    uint _S159 = tid_0.x;

#line 681
    bool writeLighting_0;

#line 681
    if(_S159 >= w_6)
    {

#line 681
        writeLighting_0 = true;

#line 681
    }
    else
    {

#line 681
        writeLighting_0 = (tid_0.y) >= h_7;

#line 681
    }

#line 681
    if(writeLighting_0)
    {

#line 682
        return;
    }
    uint _S160 = tid_0.y;

#line 684
    uint pixel_2 = _S160 * w_6 + _S159;
    bool skipLighting_0 = ((&kernelContext_24)->params_0[47U] & 1U) != 0U;
    bool needExtra_0 = ((&kernelContext_24)->params_0[47U] & 2U) != 0U;
    if(writeLightingCompiled_0)
    {

#line 687
        writeLighting_0 = !skipLighting_0;

#line 687
    }
    else
    {

#line 687
        writeLighting_0 = false;

#line 687
    }

#line 687
    if(writeLighting_0)
    {

#line 687
        writeLighting_0 = (&kernelContext_24)->params_0[12U] != 0U;

#line 687
    }
    else
    {

#line 687
        writeLighting_0 = false;

#line 687
    }
    uint _S161 = max((&kernelContext_24)->params_0[48U], 1U);
    uint _S162 = max((&kernelContext_24)->params_0[49U], 1U);

#line 689
    float _S163 = pf_0(50U, &kernelContext_24);

#line 689
    float _S164 = pf_0(51U, &kernelContext_24);

#line 689
    float _S165 = pf_0(2U, &kernelContext_24);



    bool isOrtho_1 = ((&kernelContext_24)->params_0[58U] & 1U) != 0U;

#line 693
    float _S166 = pf_0(59U, &kernelContext_24);

#line 693
    float pixelAspect_0;
    if(_S166 > 0.0f)
    {

#line 694
        float _S167 = pf_0(59U, &kernelContext_24);

#line 694
        pixelAspect_0 = _S167;

#line 694
    }
    else
    {

#line 694
        pixelAspect_0 = 1.0f;

#line 694
    }
    float aspect_3 = float(_S161) / float(_S162) * pixelAspect_0;
    bool _S168 = _S161 == w_6;

#line 696
    bool hasEnv_0;

#line 696
    if(_S168)
    {

#line 696
        hasEnv_0 = _S162 == h_7;

#line 696
    }
    else
    {

#line 696
        hasEnv_0 = false;

#line 696
    }

#line 696
    uint2 vbufCoord_0;
    if(hasEnv_0)
    {

#line 697
        vbufCoord_0 = tid_0.xy;

#line 697
    }
    else
    {

#line 699
        uint _S169 = (_S159 * 2U + 1U) * _S161 / (2U * w_6);

#line 699
        uint _S170 = min(_S169, _S161 - 1U);
        uint _S171 = (_S160 * 2U + 1U) * _S162 / (2U * h_7);

#line 700
        vbufCoord_0 = uint2(_S170, min(_S171, _S162 - 1U));

#line 697
    }



    float2 pxNativeRay_0 = float2(float(vbufCoord_0.x) + 0.5f - _S163, float(vbufCoord_0.y) + 0.5f - _S164);
    float2 pxUnjittered_0 = float2(float(_S159) + 0.5f, float(_S160) + 0.5f);
    thread float3 org_2;

#line 703
    thread float3 camDir_1;

#line 703
    float3 _S172 = pixelRay_0(pxNativeRay_0, _S161, _S162, _S165, aspect_3, isOrtho_1, &org_2, &camDir_1, &kernelContext_24);

    bool hasPrev_0 = (&kernelContext_24)->params_0[3U] != 0U;
    if((&kernelContext_24)->params_0[7U] > 0U)
    {

#line 706
        hasEnv_0 = (&kernelContext_24)->params_0[8U] > 0U;

#line 706
    }
    else
    {

#line 706
        hasEnv_0 = false;

#line 706
    }

#line 706
    float _S173 = pf_0(14U, &kernelContext_24);

#line 706
    float _S174 = pf_0(15U, &kernelContext_24);

#line 706
    float _S175 = pf_0(16U, &kernelContext_24);
    float3 sky_0 = float3(_S173, _S174, _S175);

    int3 _S176 = int3(int2(vbufCoord_0), int(0));

#line 709
    uint2 vis_0 = (((&kernelContext_24)->vbuffer_0).read(vec<uint,2>(((_S176)).xy), uint(((_S176)).z)).xy);


    uint _S177 = vis_0.x;

#line 712
    float2 motion_0;

#line 712
    float3 bg_0;

#line 712
    if(_S177 == 4294967295U)
    {
        if(hasPrev_0)
        {

#line 714
            float2 _S178 = projectPrevDir_0(_S172, float(w_6), float(h_7), aspect_3, pxUnjittered_0, &kernelContext_24);

#line 714
            motion_0 = _S178;

#line 714
        }
        else
        {

#line 714
            motion_0 = float2(0.0f) ;

#line 714
        }
        if(!skipLighting_0)
        {
            float3 _S179 = float3(0.0f) ;
            if((&kernelContext_24)->params_0[11U] == 0U)
            {

#line 719
                if(hasEnv_0)
                {

#line 719
                    float3 _S180 = envRadiance_0(_S172, &kernelContext_24);

#line 719
                    bg_0 = _S180;

#line 719
                }
                else
                {

#line 719
                    bg_0 = sky_0;

#line 719
                }

#line 718
            }
            else
            {

#line 718
                bg_0 = _S179;

#line 718
            }

            uint _S181 = 3U * pixel_2;

#line 720
            *((&kernelContext_24)->beautyOut_0+_S181) = bg_0.x;
            *((&kernelContext_24)->beautyOut_0+(_S181 + 1U)) = bg_0.y;
            *((&kernelContext_24)->beautyOut_0+(_S181 + 2U)) = bg_0.z;
            uint2 _S182 = tid_0.xy;

#line 723
            (&kernelContext_24)->texDirectOut_0.write(float4(0.0f, 0.0f, 0.0f, 1.0f),_S182);
            float4 _S183 = float4(0.0f, 0.0f, 0.0f, 0.0f);

#line 724
            (&kernelContext_24)->texIndirectOut_0.write(_S183,_S182);
            (&kernelContext_24)->texSpecOut_0.write(_S183,_S182);
            (&kernelContext_24)->texEmissiveOut_0.write(float4(bg_0, 0.0f),_S182);
            if(writeLightingCompiled_0)
            {
            }
            else
            {

#line 727
                writeLighting_0 = false;

#line 727
            }

#line 727
            if(writeLighting_0)
            {

#line 727
                writeLightingZero_0(pixel_2, bg_0, &kernelContext_24);

#line 727
            }

#line 715
        }

#line 730
        uint2 _S184 = tid_0.xy;

#line 730
        (&kernelContext_24)->texGuideOut_0.write(float4(0.0f, 0.0f, 0.0f, 0.0f),_S184);
        (&kernelContext_24)->texIdsOut_0.write(uint4(0U, 0U, int(0), int(0)),_S184);
        uint _S185 = 3U * pixel_2;

#line 732
        *((&kernelContext_24)->normalsOut_0+_S185) = 0.0f;
        uint _S186 = _S185 + 1U;

#line 733
        *((&kernelContext_24)->normalsOut_0+_S186) = 0.0f;
        uint _S187 = _S185 + 2U;

#line 734
        *((&kernelContext_24)->normalsOut_0+_S187) = 0.0f;
        uint _S188 = 4U * pixel_2;

#line 735
        *((&kernelContext_24)->albedoDepth_0+_S188) = 0.0f;
        *((&kernelContext_24)->albedoDepth_0+(_S188 + 1U)) = 0.0f;
        *((&kernelContext_24)->albedoDepth_0+(_S188 + 2U)) = 0.0f;
        *((&kernelContext_24)->albedoDepth_0+(_S188 + 3U)) = 0.0f;
        *((&kernelContext_24)->objectIds_0+pixel_2) = 0U;
        *((&kernelContext_24)->materialIds_0+pixel_2) = 0U;
        *((&kernelContext_24)->coverage_0+pixel_2) = 0.0f;
        uint _S189 = 2U * pixel_2;

#line 742
        *((&kernelContext_24)->motionOut_0+_S189) = motion_0.x;
        *((&kernelContext_24)->motionOut_0+(_S189 + 1U)) = motion_0.y;
        if(needExtra_0)
        {
            *((&kernelContext_24)->uvSdfOut_0+_S185) = 0.0f;
            *((&kernelContext_24)->uvSdfOut_0+_S186) = 0.0f;
            *((&kernelContext_24)->uvSdfOut_0+_S187) = -1.0f;
            *((&kernelContext_24)->tangentOut_0+_S185) = 0.0f;
            *((&kernelContext_24)->tangentOut_0+_S186) = 0.0f;
            *((&kernelContext_24)->tangentOut_0+_S187) = 0.0f;

#line 744
        }

#line 753
        return;
    }



    uint prim_1 = vis_0.y;
    uint inst_1 = _S177 * 16U;
    if((((&kernelContext_24)->instances_0[inst_1 + 3U] >> 24U) & 32U) != 0U)
    {
        uint _S190 = 3U * pixel_2;

#line 762
        *((&kernelContext_24)->beautyOut_0+_S190) = 0.0f;
        *((&kernelContext_24)->beautyOut_0+(_S190 + 1U)) = 0.0f;
        *((&kernelContext_24)->beautyOut_0+(_S190 + 2U)) = 0.0f;
        *((&kernelContext_24)->coverage_0+pixel_2) = 0.0f;
        *((&kernelContext_24)->objectIds_0+pixel_2) = 0U;
        *((&kernelContext_24)->materialIds_0+pixel_2) = 0U;
        uint2 _S191 = tid_0.xy;

#line 768
        float4 _S192 = float4(0.0f) ;

#line 768
        (&kernelContext_24)->texDirectOut_0.write(_S192,_S191);
        (&kernelContext_24)->texIndirectOut_0.write(_S192,_S191);
        (&kernelContext_24)->texSpecOut_0.write(float4(0.0f, 0.0f, 0.0f, -1.0f),_S191);
        (&kernelContext_24)->texEmissiveOut_0.write(_S192,_S191);
        (&kernelContext_24)->texGuideOut_0.write(_S192,_S191);
        (&kernelContext_24)->texIdsOut_0.write(uint4(0U, 0U, int(0), int(0)),_S191);
        return;
    }
    uint vo_1 = (&kernelContext_24)->instances_0[inst_1];
    uint tri_1 = (&kernelContext_24)->instances_0[inst_1 + 1U] + 3U * prim_1;
    uint matIdx_0 = (&kernelContext_24)->instances_0[inst_1 + 2U];
    uint mi_1 = matIdx_0 * 44U;

    uint i0_0 = (&kernelContext_24)->indices_0[tri_1] + vo_1;
    uint i1_0 = (&kernelContext_24)->indices_0[tri_1 + 1U] + vo_1;
    uint i2_0 = (&kernelContext_24)->indices_0[tri_1 + 2U] + vo_1;

#line 783
    InstXform_0 _S193 = loadInstXform_0(inst_1 + 4U, &kernelContext_24);

#line 783
    float3 _S194 = vertexPos_0(i0_0, &kernelContext_24);

#line 783
    thread InstXform_0 _S195 = _S193;

#line 783
    float3 _S196 = xformPoint_0(&_S195, _S194);

#line 783
    float3 _S197 = vertexPos_0(i1_0, &kernelContext_24);

#line 783
    thread InstXform_0 _S198 = _S193;

#line 783
    float3 _S199 = xformPoint_0(&_S198, _S197);

#line 783
    float3 _S200 = vertexPos_0(i2_0, &kernelContext_24);

#line 783
    thread InstXform_0 _S201 = _S193;

#line 783
    float3 _S202 = xformPoint_0(&_S201, _S200);

#line 789
    float3 e1_1 = _S199 - _S196;
    float3 e2_1 = _S202 - _S196;

    thread float hitT_0;
    thread float2 rawBary_0;
    bool _S203 = intersectTriPlane_0(org_2, _S172, _S196, e1_1, e2_1, &hitT_0, &rawBary_0);
    float2 bary_2 = clampBary_0(rawBary_0);
    float b1_2 = bary_2.x;
    float b2_3 = bary_2.y;
    float b0_0 = 1.0f - b1_2 - b2_3;

#line 798
    float3 _S204 = float3(b0_0) ;

#line 798
    float3 _S205 = float3(b1_2) ;

#line 798
    float3 _S206 = float3(b2_3) ;

    float3 p_5 = _S204 * _S196 + _S205 * _S199 + _S206 * _S202;
    float depth_0 = max(hitT_0, 0.0f) * - camDir_1.z;

    uint texBase_0 = uint((&kernelContext_24)->materials_0[mi_1 + 10U]);
    uint texMR_0 = uint((&kernelContext_24)->materials_0[mi_1 + 11U]);
    uint texEm_0 = uint((&kernelContext_24)->materials_0[mi_1 + 12U]);
    uint texNm_0 = uint((&kernelContext_24)->materials_0[mi_1 + 13U]);
    uint _S207 = mi_1 + 23U;
    uint _S208 = mi_1 + 34U;
    uint texCoat_0 = uint((&kernelContext_24)->materials_0[mi_1 + 36U]);
    uint texCoatRough_0 = uint((&kernelContext_24)->materials_0[mi_1 + 37U]);
    uint texSheenCol_0 = uint((&kernelContext_24)->materials_0[mi_1 + 38U]);
    uint texSheenRough_0 = uint((&kernelContext_24)->materials_0[mi_1 + 39U]);
    uint texTrans_0 = uint((&kernelContext_24)->materials_0[mi_1 + 40U]);
    uint texSss_0 = uint((&kernelContext_24)->materials_0[mi_1 + 41U]);
    bool hasAnyTex_0 = (((((((((((texBase_0 | texMR_0) | texEm_0) | texNm_0) | uint((&kernelContext_24)->materials_0[_S207])) | uint((&kernelContext_24)->materials_0[_S208])) | texCoat_0) | texCoatRough_0) | texSheenCol_0) | texSheenRough_0) | texTrans_0) | texSss_0) != 0U;

#line 815
    bool needUv_0;
    if(hasAnyTex_0)
    {

#line 816
        needUv_0 = true;

#line 816
    }
    else
    {

#line 816
        needUv_0 = needExtra_0;

#line 816
    }

#line 816
    if(needUv_0)
    {

#line 816
        needUv_0 = true;

#line 816
    }
    else
    {

#line 816
        needUv_0 = (&kernelContext_24)->materials_0[mi_1 + 32U] > 9.9999997473787516e-05f;

#line 816
    }

    float2 _S209 = float2(0.0f) ;

#line 818
    float2 uv_1;

#line 818
    float2 d1_0;

#line 818
    float2 d2_0;

#line 818
    float2 dUVdx_0;

#line 818
    float2 dUVdy_0;

#line 824
    if(needUv_0)
    {
        uint _S210 = 8U * i0_0;

#line 826
        float2 uv0_1 = float2((&kernelContext_24)->uvs_0[_S210], (&kernelContext_24)->uvs_0[_S210 + 1U]);
        uint _S211 = 8U * i1_0;
        uint _S212 = 8U * i2_0;
        float2 d1_1 = float2((&kernelContext_24)->uvs_0[_S211], (&kernelContext_24)->uvs_0[_S211 + 1U]) - uv0_1;
        float2 d2_1 = float2((&kernelContext_24)->uvs_0[_S212], (&kernelContext_24)->uvs_0[_S212 + 1U]) - uv0_1;
        float2 uv_2 = uv0_1 + float2(b1_2)  * d1_1 + float2(b2_3)  * d2_1;
        if(hasAnyTex_0)
        {

            thread float3 orgX_0;

#line 835
            thread float3 camDirX_0;

#line 835
            float3 _S213 = pixelRay_0(pxNativeRay_0 + float2(1.0f, 0.0f), _S161, _S162, _S165, aspect_3, isOrtho_1, &orgX_0, &camDirX_0, &kernelContext_24);

#line 835
            thread float3 orgY_0;

#line 835
            thread float3 camDirY_0;

#line 835
            float3 _S214 = pixelRay_0(pxNativeRay_0 + float2(0.0f, 1.0f), _S161, _S162, _S165, aspect_3, isOrtho_1, &orgY_0, &camDirY_0, &kernelContext_24);


            thread float tX_0;
            thread float2 baryX_0;
            bool okX_0 = intersectTriPlane_0(orgX_0, _S213, _S196, e1_1, e2_1, &tX_0, &baryX_0);

#line 838
            thread float tY_0;
            thread float2 baryY_0;

            bool okY_0 = intersectTriPlane_0(orgY_0, _S214, _S196, e1_1, e2_1, &tY_0, &baryY_0);
            if(okX_0)
            {

#line 842
                uv_1 = uv0_1 + float2(baryX_0.x)  * d1_1 + float2(baryX_0.y)  * d2_1 - uv_2;

#line 842
            }
            else
            {

#line 842
                uv_1 = _S209;

#line 842
            }
            if(okY_0)
            {

#line 843
                d1_0 = uv0_1 + float2(baryY_0.x)  * d1_1 + float2(baryY_0.y)  * d2_1 - uv_2;

#line 843
            }
            else
            {

#line 843
                d1_0 = _S209;

#line 843
            }

            float lx_0 = length(uv_1);
            if(lx_0 > 0.5f)
            {

#line 846
                uv_1 = uv_1 * float2((0.5f / lx_0)) ;

#line 846
            }
            float ly_0 = length(d1_0);
            if(ly_0 > 0.5f)
            {

#line 848
                d1_0 = d1_0 * float2((0.5f / ly_0)) ;

#line 848
            }

#line 832
        }
        else
        {

#line 832
            uv_1 = _S209;

#line 832
            d1_0 = _S209;

#line 832
        }

#line 821
        float2 _S215 = uv_1;
        float2 _S216 = d1_0;

#line 822
        uv_1 = uv_2;

#line 822
        d1_0 = d1_1;

#line 822
        d2_0 = d2_1;

#line 822
        dUVdx_0 = _S215;

#line 822
        dUVdy_0 = _S216;

    }
    else
    {

#line 824
        uv_1 = _S209;

#line 824
        d1_0 = _S209;

#line 824
        d2_0 = _S209;

#line 824
        dUVdx_0 = _S209;

#line 824
        dUVdy_0 = _S209;

#line 824
    }

#line 854
    float3 ng_1 = normalize(cross(e1_1, e2_1));
    bool outside_0 = (dot(ng_1, _S172)) <= 0.0f;
    if(outside_0)
    {

#line 856
        bg_0 = ng_1;

#line 856
    }
    else
    {

#line 856
        bg_0 = - ng_1;

#line 856
    }

#line 856
    float3 _S217 = vertexNormal_0(i0_0, &kernelContext_24);

#line 856
    float3 _S218 = vertexNormal_0(i1_0, &kernelContext_24);

#line 856
    float3 _S219 = vertexNormal_0(i2_0, &kernelContext_24);

#line 861
    float3 nsObj_0 = _S204 * _S217 + _S205 * _S218 + _S206 * _S219;
    float3 _S220 = float3(0.0f) ;


    bool hasSmoothNormals_0 = (dot(nsObj_0, nsObj_0)) > 9.999999960041972e-13f;

#line 865
    float3 ns_0;

#line 865
    float3 wn0_0;

#line 865
    float3 wn1_0;

#line 865
    float3 wn2_0;
    if(hasSmoothNormals_0)
    {

#line 866
        thread InstXform_0 _S221 = _S193;

#line 866
        NormalXform_0 _S222 = makeNormalXform_0(&_S221);

#line 866
        thread NormalXform_0 _S223 = _S222;

#line 866
        float3 _S224 = xformNormal_0(&_S223, _S217);

#line 866
        thread NormalXform_0 _S225 = _S222;

#line 866
        float3 _S226 = xformNormal_0(&_S225, _S218);

#line 866
        thread NormalXform_0 _S227 = _S222;

#line 866
        float3 _S228 = xformNormal_0(&_S227, _S219);

#line 872
        float3 ns_1 = normalize(_S204 * _S224 + _S205 * _S226 + _S206 * _S228);
        if((dot(ns_1, ng_1)) < 0.0f)
        {

#line 873
            ns_0 = - ns_1;

#line 873
        }
        else
        {

#line 873
            ns_0 = ns_1;

#line 873
        }

#line 873
        wn0_0 = _S224;

#line 873
        wn1_0 = _S226;

#line 873
        wn2_0 = _S228;

#line 866
    }
    else
    {

#line 866
        ns_0 = ng_1;

#line 866
        wn0_0 = _S220;

#line 866
        wn1_0 = _S220;

#line 866
        wn2_0 = _S220;

#line 866
    }

#line 866
    float3 n_6;

#line 876
    if(outside_0)
    {

#line 876
        n_6 = ns_0;

#line 876
    }
    else
    {

#line 876
        n_6 = - ns_0;

#line 876
    }

#line 881
    uint matFlags_0 = (as_type<uint>(((&kernelContext_24)->materials_0[mi_1 + 35U])));
    float3 albedo_1 = float3((&kernelContext_24)->materials_0[mi_1], (&kernelContext_24)->materials_0[mi_1 + 1U], (&kernelContext_24)->materials_0[mi_1 + 2U]);

#line 882
    float3 albedo_2;
    if((matFlags_0 & 1U) != 0U)
    {
        uint _S229 = 8U * i0_0;
        uint _S230 = 8U * i1_0;
        uint _S231 = 8U * i2_0;

#line 887
        albedo_2 = albedo_1 * (_S204 * float3((&kernelContext_24)->uvs_0[_S229 + 4U], (&kernelContext_24)->uvs_0[_S229 + 5U], (&kernelContext_24)->uvs_0[_S229 + 6U]) + _S205 * float3((&kernelContext_24)->uvs_0[_S230 + 4U], (&kernelContext_24)->uvs_0[_S230 + 5U], (&kernelContext_24)->uvs_0[_S230 + 6U]) + _S206 * float3((&kernelContext_24)->uvs_0[_S231 + 4U], (&kernelContext_24)->uvs_0[_S231 + 5U], (&kernelContext_24)->uvs_0[_S231 + 6U]));

#line 883
    }
    else
    {

#line 883
        albedo_2 = albedo_1;

#line 883
    }

#line 890
    float2 _S232 = float2(1.0f) ;
    float3 _S233 = float3(1.0f) ;

#line 891
    float2 texRM_0;
    if(texBase_0 > 0U)
    {

        if((matFlags_0 & 2U) != 0U)
        {
            uint _S234 = 8U * i0_0;
            uint _S235 = 8U * i1_0;
            uint _S236 = 8U * i2_0;

#line 899
            texRM_0 = float2(b0_0)  * float2((&kernelContext_24)->uvs_0[_S234 + 2U], (&kernelContext_24)->uvs_0[_S234 + 3U]) + float2(b1_2)  * float2((&kernelContext_24)->uvs_0[_S235 + 2U], (&kernelContext_24)->uvs_0[_S235 + 3U]) + float2(b2_3)  * float2((&kernelContext_24)->uvs_0[_S236 + 2U], (&kernelContext_24)->uvs_0[_S236 + 3U]);

#line 895
        }
        else
        {

#line 895
            texRM_0 = uv_1;

#line 895
        }

#line 895
        albedo_2 = albedo_2 * (((&(&kernelContext_24)->texHeap_0->textures_0)->data_0[texBase_0 - 1U]).sample(((&kernelContext_24)->texHeap_0->linearSampler_0), (texRM_0), gradient2d((dUVdx_0), (dUVdy_0)))).xyz;

#line 892
    }

#line 906
    bool _S237 = texMR_0 > 0U;

#line 906
    if(_S237)
    {

#line 906
        texRM_0 = (((&(&kernelContext_24)->texHeap_0->textures_0)->data_0[texMR_0 - 1U]).sample(((&kernelContext_24)->texHeap_0->linearSampler_0), (uv_1), gradient2d((dUVdx_0), (dUVdy_0)))).yz;

#line 906
    }
    else
    {

#line 906
        texRM_0 = _S232;

#line 906
    }

#line 906
    float3 texEmission_0;

#line 912
    if(texEm_0 > 0U)
    {

#line 912
        texEmission_0 = (((&(&kernelContext_24)->texHeap_0->textures_0)->data_0[texEm_0 - 1U]).sample(((&kernelContext_24)->texHeap_0->linearSampler_0), (uv_1), gradient2d((dUVdx_0), (dUVdy_0)))).xyz;

#line 912
    }
    else
    {

#line 912
        texEmission_0 = _S233;

#line 912
    }

#line 912
    float3 gbufNormal_0;

#line 912
    float3 n_7;

#line 918
    if(texNm_0 > 0U)
    {
        float _S238 = d1_0.x;

#line 920
        float _S239 = d2_0.y;

#line 920
        float _S240 = d2_0.x;

#line 920
        float _S241 = d1_0.y;

#line 920
        float det_0 = _S238 * _S239 - _S240 * _S241;

#line 920
        float3 _S242 = float3(det_0) ;
        float3 dPdu_0 = (e1_1 * float3(_S239)  - e2_1 * float3(_S241) ) / _S242;
        float3 dPdv_0 = (e2_1 * float3(_S238)  - e1_1 * float3(_S240) ) / _S242;
        float3 tg_0 = dPdu_0 - ns_0 * float3(dot(ns_0, dPdu_0)) ;
        if((abs(det_0)) > 9.99999968265522539e-21f)
        {

#line 924
            needUv_0 = (dot(tg_0, tg_0)) > 9.99999968265522539e-21f;

#line 924
        }
        else
        {

#line 924
            needUv_0 = false;

#line 924
        }

#line 924
        if(needUv_0)
        {
            float3 tg_1 = normalize(tg_0);
            float3 bt_0 = cross(ns_0, tg_1);
            if((dot(bt_0, dPdv_0)) > 0.0f)
            {

#line 928
                gbufNormal_0 = - bt_0;

#line 928
            }
            else
            {

#line 928
                gbufNormal_0 = bt_0;

#line 928
            }



            float3 nt_0 = (((&(&kernelContext_24)->texHeap_0->textures_0)->data_0[texNm_0 - 1U]).sample(((&kernelContext_24)->texHeap_0->linearSampler_0), (uv_1), gradient2d((dUVdx_0), (dUVdy_0)))).xyz * float3(2.0f)  - float3(1.0f) ;
            uint _S243 = mi_1 + 14U;

#line 933
            float3 ns_2 = normalize(float3((nt_0.x * (&kernelContext_24)->materials_0[_S243]))  * tg_1 + float3((nt_0.y * (&kernelContext_24)->materials_0[_S243]))  * gbufNormal_0 + float3(nt_0.z)  * ns_0);
            if(outside_0)
            {

#line 934
                n_7 = ns_2;

#line 934
            }
            else
            {

#line 934
                n_7 = - ns_2;

#line 934
            }

#line 924
        }
        else
        {

#line 924
            n_7 = n_6;

#line 924
        }

#line 918
    }
    else
    {

#line 918
        n_7 = n_6;

#line 918
    }

#line 939
    float sss_0 = (&kernelContext_24)->materials_0[mi_1 + 24U];
    if(texSss_0 > 0U)
    {

#line 940
        needUv_0 = sss_0 > 0.0f;

#line 940
    }
    else
    {

#line 940
        needUv_0 = false;

#line 940
    }

#line 940
    float sss_1;

#line 940
    if(needUv_0)
    {

#line 940
        sss_1 = clamp(sss_0 * (((&(&kernelContext_24)->texHeap_0->textures_0)->data_0[texSss_0 - 1U]).sample(((&kernelContext_24)->texHeap_0->linearSampler_0), (uv_1), gradient2d((dUVdx_0), (dUVdy_0)))).x, 0.0f, 1.0f);

#line 940
    }
    else
    {

#line 940
        sss_1 = sss_0;

#line 940
    }

#line 954
    bool _S244 = sss_1 > 0.0010000000474974513f;

#line 954
    float sssWrap_0;

#line 954
    float sssDiffMax_0;

#line 954
    float3 nSss_0;

#line 954
    float3 sssRadNorm_0;

#line 954
    if(_S244)
    {

        float3 aSss_0 = clamp(albedo_2, float3(0.0010000000474974513f) , float3(0.99900001287460327f) );


        float3 sssDiffLen_0 = float3((&kernelContext_24)->materials_0[mi_1 + 25U], (&kernelContext_24)->materials_0[mi_1 + 26U], (&kernelContext_24)->materials_0[mi_1 + 27U]) * rsqrt(max(_S233 - (float3(1.0f)  - exp(aSss_0 * (float3(-5.094059944152832f)  + aSss_0 * (float3(2.6118800640106201f)  - aSss_0 * float3(4.3180499076843262f) )))), float3(0.014999999664723873f) )) * float3(1.1499999761581421f) ;
        float _S245 = max(sssDiffLen_0.x, max(sssDiffLen_0.y, sssDiffLen_0.z));
        float sssSoft_0 = clamp(sss_1 * (0.18000000715255737f + _S245 * 0.64999997615814209f), 0.0f, 0.5f);
        float3 _S246 = normalize(mix(n_7, n_6, float3(sssSoft_0) ));
        if(sssSoft_0 > 0.0099999997764825821f)
        {

#line 964
            gbufNormal_0 = normalize(mix(n_7, n_6, float3((sssSoft_0 * 0.55000001192092896f)) ));

#line 964
        }
        else
        {

#line 964
            gbufNormal_0 = n_7;

#line 964
        }



        float _S247 = clamp(sss_1 * (0.2199999988079071f + 0.55000001192092896f * _S245), 0.0f, 0.55000001192092896f);
        if(_S245 > 9.9999997473787516e-06f)
        {

#line 969
            ns_0 = sssDiffLen_0 / float3(_S245) ;

#line 969
        }
        else
        {

#line 969
            ns_0 = _S233;

#line 969
        }

#line 969
        nSss_0 = _S246;

#line 969
        sssWrap_0 = _S247;

#line 969
        sssDiffMax_0 = _S245;

#line 969
        sssRadNorm_0 = ns_0;

#line 954
    }
    else
    {

#line 954
        gbufNormal_0 = n_7;

#line 954
        nSss_0 = n_7;

#line 954
        sssWrap_0 = 0.0f;

#line 954
        sssDiffMax_0 = 0.0f;

#line 954
        sssRadNorm_0 = _S233;

#line 954
    }

#line 971
    float3 volAbs_0 = float3((&kernelContext_24)->materials_0[mi_1 + 28U], (&kernelContext_24)->materials_0[mi_1 + 29U], (&kernelContext_24)->materials_0[mi_1 + 30U]);
    float volDensity_0 = (&kernelContext_24)->materials_0[mi_1 + 31U];

    float primOp_0 = (&kernelContext_24)->materials_0[mi_1 + 22U];
    uint texOp_0 = uint((&kernelContext_24)->materials_0[_S207]);
    if(texOp_0 > 0U)
    {

#line 976
        needUv_0 = primOp_0 > 0.0f;

#line 976
    }
    else
    {

#line 976
        needUv_0 = false;

#line 976
    }

#line 976
    float primOp_1;

#line 976
    if(needUv_0)
    {

#line 976
        primOp_1 = primOp_0 * (((&(&kernelContext_24)->texHeap_0->textures_0)->data_0[texOp_0 - 1U]).sample(((&kernelContext_24)->texHeap_0->linearSampler_0), (uv_1), gradient2d((dUVdx_0), (dUVdy_0)))).x;

#line 976
    }
    else
    {

#line 976
        primOp_1 = primOp_0;

#line 976
    }

#line 982
    float primOp_2 = clamp(primOp_1, 0.0f, 1.0f);

    float3 wo_0 = - _S172;
    float woN_0 = dot(n_7, wo_0);
    if(woN_0 < 0.05000000074505806f)
    {

#line 986
        n_7 = normalize(n_7 + wo_0 * float3((0.05000000074505806f - woN_0)) );

#line 986
    }

#line 991
    if(hasPrev_0)
    {

#line 991
        float3 _S248 = prevVertexPos_0(i0_0, &kernelContext_24);

        float3 _S249 = _S204 * _S248;

#line 993
        float3 _S250 = prevVertexPos_0(i1_0, &kernelContext_24);

#line 993
        float3 _S251 = _S249 + _S205 * _S250;

#line 993
        float3 _S252 = prevVertexPos_0(i2_0, &kernelContext_24);

#line 993
        float3 _S253 = prevTransformPoint_0(_S177, _S251 + _S206 * _S252, &kernelContext_24);

#line 993
        float2 _S254 = projectPrevPoint_0(_S253, float(w_6), float(h_7), aspect_3, pxUnjittered_0, &kernelContext_24);

#line 993
        motion_0 = _S254;

#line 991
    }
    else
    {

#line 991
        motion_0 = _S209;

#line 991
    }

#line 991
    bool fullGbuf_0;

#line 1001
    if(_S168)
    {

#line 1001
        fullGbuf_0 = _S162 == h_7;

#line 1001
    }
    else
    {

#line 1001
        fullGbuf_0 = false;

#line 1001
    }
    uint _S255 = 4U * pixel_2;

#line 1002
    *((&kernelContext_24)->albedoDepth_0+_S255) = albedo_2.x;
    uint _S256 = _S255 + 1U;

#line 1003
    *((&kernelContext_24)->albedoDepth_0+_S256) = albedo_2.y;
    uint _S257 = _S255 + 2U;

#line 1004
    *((&kernelContext_24)->albedoDepth_0+_S257) = albedo_2.z;
    uint _S258 = _S255 + 3U;

#line 1005
    *((&kernelContext_24)->albedoDepth_0+_S258) = depth_0;
    uint _S259 = 2U * pixel_2;

#line 1006
    *((&kernelContext_24)->motionOut_0+_S259) = motion_0.x;
    *((&kernelContext_24)->motionOut_0+(_S259 + 1U)) = motion_0.y;
    uint2 _S260 = tid_0.xy;

#line 1008
    (&kernelContext_24)->texGuideOut_0.write(float4(gbufNormal_0, depth_0),_S260);
    uint _S261 = _S177 + 1U;

#line 1009
    uint _S262 = matIdx_0 + 1U;

#line 1009
    (&kernelContext_24)->texIdsOut_0.write(uint4(_S261, _S262, int(0), int(0)),_S260);

#line 1009
    float transmission_1;

#line 1009
    float3 sheenColVal_0;

#line 1009
    float3 indirectDiffuse_1;
    if(fullGbuf_0)
    {
        uint _S263 = 3U * pixel_2;

#line 1012
        *((&kernelContext_24)->normalsOut_0+_S263) = gbufNormal_0.x;
        uint _S264 = _S263 + 1U;

#line 1013
        float _S265 = gbufNormal_0.y;

#line 1013
        *((&kernelContext_24)->normalsOut_0+_S264) = _S265;
        uint _S266 = _S263 + 2U;

#line 1014
        *((&kernelContext_24)->normalsOut_0+_S266) = gbufNormal_0.z;
        *((&kernelContext_24)->objectIds_0+pixel_2) = _S261;
        *((&kernelContext_24)->materialIds_0+pixel_2) = _S262;
        *((&kernelContext_24)->coverage_0+pixel_2) = 1.0f;
        if(needExtra_0)
        {

            float s0_0 = (&kernelContext_24)->vfaceSdf_0[i0_0];
            float s1_0 = (&kernelContext_24)->vfaceSdf_0[i1_0];
            float s2_1 = (&kernelContext_24)->vfaceSdf_0[i2_0];
            if(s0_0 >= 0.0f)
            {

#line 1024
                needUv_0 = s1_0 >= 0.0f;

#line 1024
            }
            else
            {

#line 1024
                needUv_0 = false;

#line 1024
            }

#line 1024
            if(needUv_0)
            {

#line 1024
                needUv_0 = s2_1 >= 0.0f;

#line 1024
            }
            else
            {

#line 1024
                needUv_0 = false;

#line 1024
            }

#line 1024
            if(needUv_0)
            {

#line 1024
                transmission_1 = b0_0 * s0_0 + b1_2 * s1_0 + b2_3 * s2_1;

#line 1024
            }
            else
            {

#line 1024
                transmission_1 = -1.0f;

#line 1024
            }


            float _S267 = d1_0.x;

#line 1027
            float _S268 = d2_0.x;

#line 1027
            float detT_0 = _S267 * d2_0.y - d1_0.y * _S268;

            if((abs(detT_0)) > 9.999999960041972e-13f)
            {

#line 1029
                sheenColVal_0 = (float3(_S267)  * e2_1 - float3(_S268)  * e1_1) / float3(detT_0) ;

#line 1029
            }
            else
            {

#line 1029
                sheenColVal_0 = _S220;

#line 1029
            }

            float3 tCand_0 = sheenColVal_0 - gbufNormal_0 * float3(dot(sheenColVal_0, gbufNormal_0)) ;
            if((dot(tCand_0, tCand_0)) <= 9.999999960041972e-13f)
            {
                if((abs(_S265)) < 0.89999997615814209f)
                {

#line 1034
                    indirectDiffuse_1 = float3(0.0f, 1.0f, 0.0f);

#line 1034
                }
                else
                {

#line 1034
                    indirectDiffuse_1 = float3(1.0f, 0.0f, 0.0f);

#line 1034
                }

#line 1034
                sheenColVal_0 = indirectDiffuse_1 - gbufNormal_0 * float3(dot(indirectDiffuse_1, gbufNormal_0)) ;

#line 1032
            }
            else
            {

#line 1032
                sheenColVal_0 = tCand_0;

#line 1032
            }

#line 1037
            float3 strandTangent_0 = normalize(sheenColVal_0);

            *((&kernelContext_24)->uvSdfOut_0+_S263) = uv_1.x;
            *((&kernelContext_24)->uvSdfOut_0+_S264) = uv_1.y;
            *((&kernelContext_24)->uvSdfOut_0+_S266) = transmission_1;
            *((&kernelContext_24)->tangentOut_0+_S263) = strandTangent_0.x;
            *((&kernelContext_24)->tangentOut_0+_S264) = strandTangent_0.y;
            *((&kernelContext_24)->tangentOut_0+_S266) = strandTangent_0.z;

#line 1018
        }

#line 1010
    }

#line 1048
    if(skipLighting_0)
    {

#line 1049
        return;
    }

    float3 emission_2 = float3((&kernelContext_24)->materials_0[mi_1 + 3U], (&kernelContext_24)->materials_0[mi_1 + 4U], (&kernelContext_24)->materials_0[mi_1 + 5U]) * texEmission_0;
    float metallic_2 = (&kernelContext_24)->materials_0[mi_1 + 6U] * texRM_0.y;
    float rough_1 = (&kernelContext_24)->materials_0[mi_1 + 7U] * texRM_0.x;
    float transmission_2 = (&kernelContext_24)->materials_0[mi_1 + 8U];
    if(texTrans_0 > 0U)
    {

#line 1056
        needUv_0 = transmission_2 > 0.0f;

#line 1056
    }
    else
    {

#line 1056
        needUv_0 = false;

#line 1056
    }

#line 1056
    if(needUv_0)
    {

#line 1056
        transmission_1 = clamp(transmission_2 * (((&(&kernelContext_24)->texHeap_0->textures_0)->data_0[texTrans_0 - 1U]).sample(((&kernelContext_24)->texHeap_0->linearSampler_0), (uv_1), gradient2d((dUVdx_0), (dUVdy_0)))).x, 0.0f, 1.0f);

#line 1056
    }
    else
    {

#line 1056
        transmission_1 = transmission_2;

#line 1056
    }

#line 1065
    float ior_1 = (&kernelContext_24)->materials_0[mi_1 + 9U];
    float _S269 = max(rough_1 * rough_1, 0.0010000000474974513f);

#line 1066
    float eta_2;
    if(outside_0)
    {

#line 1067
        eta_2 = ior_1;

#line 1067
    }
    else
    {

#line 1067
        eta_2 = 1.0f / ior_1;

#line 1067
    }

    thread float3 T_0;

#line 1069
    thread float3 B_0;
    float aniso_0 = clamp((&kernelContext_24)->materials_0[mi_1 + 32U], 0.0f, 1.0f);

#line 1070
    float alphaX_1;

#line 1070
    float2 ldUVdx_0;


    if(aniso_0 > 9.9999997473787516e-05f)
    {
        float _S270 = d2_0.y;

#line 1075
        float _S271 = d1_0.y;

#line 1075
        float detA_0 = d1_0.x * _S270 - d2_0.x * _S271;
        if((abs(detA_0)) > 9.99999968265522539e-21f)
        {

#line 1076
            sheenColVal_0 = (e1_1 * float3(_S270)  - e2_1 * float3(_S271) ) / float3(detA_0) ;

#line 1076
        }
        else
        {

#line 1076
            sheenColVal_0 = _S220;

#line 1076
        }
        float3 tgA_0 = sheenColVal_0 - n_7 * float3(dot(n_7, sheenColVal_0)) ;
        if((dot(tgA_0, tgA_0)) > 9.999999960041972e-13f)
        {
            float3 _S272 = normalize(tgA_0);

#line 1080
            T_0 = _S272;
            B_0 = cross(n_7, _S272);

#line 1078
        }
        else
        {

#line 1085
            basis_0(n_7, &T_0, &B_0);

#line 1078
        }

#line 1087
        float anisoRot_0 = (&kernelContext_24)->materials_0[mi_1 + 33U];
        float cs_0 = cos(anisoRot_0);
        float sn_0 = sin(anisoRot_0);
        float2 _S273 = float2(cs_0, sn_0);
        uint texAniso_0 = uint((&kernelContext_24)->materials_0[_S208]);
        if(texAniso_0 > 0U)
        {


            float3 aTex_0 = (((&(&kernelContext_24)->texHeap_0->textures_0)->data_0[texAniso_0 - 1U]).sample(((&kernelContext_24)->texHeap_0->linearSampler_0), (uv_1), gradient2d((dUVdx_0), (dUVdy_0)))).xyz;
            float2 mapDir_0 = aTex_0.xy * float2(2.0f)  - float2(1.0f) ;
            float mLen_0 = length(mapDir_0);
            if(mLen_0 > 9.9999997473787516e-05f)
            {
                float2 mapDir_1 = mapDir_0 / float2(mLen_0) ;
                float _S274 = mapDir_1.x;

#line 1102
                float _S275 = mapDir_1.y;

#line 1102
                ldUVdx_0 = float2(cs_0 * _S274 - sn_0 * _S275, sn_0 * _S274 + cs_0 * _S275);

#line 1099
            }
            else
            {

#line 1099
                ldUVdx_0 = _S273;

#line 1099
            }

#line 1099
            alphaX_1 = clamp(aniso_0 * aTex_0.z, 0.0f, 1.0f);

#line 1092
        }
        else
        {

#line 1092
            ldUVdx_0 = _S273;

#line 1092
            alphaX_1 = aniso_0;

#line 1092
        }

#line 1106
        float3 _S276 = normalize(float3(ldUVdx_0.x)  * T_0 + float3(ldUVdx_0.y)  * B_0);

#line 1106
        T_0 = _S276;
        B_0 = cross(n_7, _S276);

#line 1107
        alphaX_1 = max(mix(_S269, 1.0f, alphaX_1 * alphaX_1), 0.0010000000474974513f);

#line 1073
    }
    else
    {

#line 1113
        basis_0(n_7, &T_0, &B_0);

#line 1113
        alphaX_1 = _S269;

#line 1073
    }

#line 1115
    float _S277 = max(dot(wo_0, n_7), 9.9999997473787516e-05f);

#line 1115
    float3 woL_1 = float3(dot(wo_0, T_0), dot(wo_0, B_0), _S277);
    float fSel_1 = fresnelDielectric_0(_S277, ior_1);

    thread Surface_0 surf_0;
    (&surf_0)->albedo_0 = albedo_2;
    (&surf_0)->metallic_0 = metallic_2;
    (&surf_0)->alpha_1 = _S269;
    (&surf_0)->alphaX_0 = alphaX_1;
    (&surf_0)->alphaY_0 = _S269;
    (&surf_0)->transmission_0 = transmission_1;
    (&surf_0)->ior_0 = ior_1;
    (&surf_0)->eta_1 = eta_2;
    (&surf_0)->dispersion_0 = (&kernelContext_24)->materials_0[mi_1 + 21U];
    (&surf_0)->fSel_0 = fSel_1;
    float coatVal_0 = (&kernelContext_24)->materials_0[mi_1 + 15U];
    if(texCoat_0 > 0U)
    {

#line 1130
        needUv_0 = coatVal_0 > 0.0f;

#line 1130
    }
    else
    {

#line 1130
        needUv_0 = false;

#line 1130
    }

#line 1130
    float coatVal_1;

#line 1130
    if(needUv_0)
    {

#line 1130
        coatVal_1 = clamp(coatVal_0 * (((&(&kernelContext_24)->texHeap_0->textures_0)->data_0[texCoat_0 - 1U]).sample(((&kernelContext_24)->texHeap_0->linearSampler_0), (uv_1), gradient2d((dUVdx_0), (dUVdy_0)))).x, 0.0f, 1.0f);

#line 1130
    }
    else
    {

#line 1130
        coatVal_1 = coatVal_0;

#line 1130
    }

#line 1139
    float coatRoughVal_0 = (&kernelContext_24)->materials_0[mi_1 + 16U];
    if(texCoatRough_0 > 0U)
    {

#line 1140
        needUv_0 = coatRoughVal_0 > 0.0f;

#line 1140
    }
    else
    {

#line 1140
        needUv_0 = false;

#line 1140
    }

#line 1140
    float coatRoughVal_1;

#line 1140
    if(needUv_0)
    {

#line 1140
        coatRoughVal_1 = clamp(coatRoughVal_0 * (((&(&kernelContext_24)->texHeap_0->textures_0)->data_0[texCoatRough_0 - 1U]).sample(((&kernelContext_24)->texHeap_0->linearSampler_0), (uv_1), gradient2d((dUVdx_0), (dUVdy_0)))).y, 0.0f, 1.0f);

#line 1140
    }
    else
    {

#line 1140
        coatRoughVal_1 = coatRoughVal_0;

#line 1140
    }

#line 1149
    if(outside_0)
    {

#line 1149
        pixelAspect_0 = coatVal_1;

#line 1149
    }
    else
    {

#line 1149
        pixelAspect_0 = 0.0f;

#line 1149
    }

#line 1149
    (&surf_0)->coat_0 = pixelAspect_0;
    (&surf_0)->coatAlpha_0 = max(coatRoughVal_1 * coatRoughVal_1, 0.0010000000474974513f);
    (&surf_0)->coatP_0 = pixelAspect_0 * fresnelDielectric_0(_S277, 1.5f);
    float3 sheenColVal_1 = float3((&kernelContext_24)->materials_0[mi_1 + 18U], (&kernelContext_24)->materials_0[mi_1 + 19U], (&kernelContext_24)->materials_0[mi_1 + 20U]);
    if(texSheenCol_0 > 0U)
    {

#line 1153
        needUv_0 = any(sheenColVal_1 > (float3(0.0f) ));

#line 1153
    }
    else
    {

#line 1153
        needUv_0 = false;

#line 1153
    }

#line 1153
    if(needUv_0)
    {

#line 1153
        sheenColVal_0 = sheenColVal_1 * (((&(&kernelContext_24)->texHeap_0->textures_0)->data_0[texSheenCol_0 - 1U]).sample(((&kernelContext_24)->texHeap_0->linearSampler_0), (uv_1), gradient2d((dUVdx_0), (dUVdy_0)))).xyz;

#line 1153
    }
    else
    {

#line 1153
        sheenColVal_0 = sheenColVal_1;

#line 1153
    }

#line 1159
    if(outside_0)
    {

#line 1159
        ns_0 = sheenColVal_0;

#line 1159
    }
    else
    {

#line 1159
        ns_0 = _S220;

#line 1159
    }

#line 1159
    (&surf_0)->sheenColor_0 = ns_0;
    float _S278 = max(ns_0.x, max(ns_0.y, ns_0.z));
    float sheenRoughVal_0 = (&kernelContext_24)->materials_0[mi_1 + 17U];
    if(texSheenRough_0 > 0U)
    {

#line 1162
        needUv_0 = sheenRoughVal_0 > 0.0f;

#line 1162
    }
    else
    {

#line 1162
        needUv_0 = false;

#line 1162
    }

#line 1162
    float sheenRoughVal_1;

#line 1162
    if(needUv_0)
    {

#line 1162
        sheenRoughVal_1 = sheenRoughVal_0 * (((&(&kernelContext_24)->texHeap_0->textures_0)->data_0[texSheenRough_0 - 1U]).sample(((&kernelContext_24)->texHeap_0->linearSampler_0), (uv_1), gradient2d((dUVdx_0), (dUVdy_0)))).x;

#line 1162
    }
    else
    {

#line 1162
        sheenRoughVal_1 = sheenRoughVal_0;

#line 1162
    }

#line 1168
    float _S279 = max(sheenRoughVal_1, 0.070000000298023224f);
    (&surf_0)->sheenAlpha_0 = _S279 * _S279;
    if(_S278 > 0.0f)
    {

#line 1170
        float _S280 = sheenAlbedo_0(_S277, _S279, &kernelContext_24);

#line 1170
        pixelAspect_0 = _S278 * _S280;

#line 1170
    }
    else
    {

#line 1170
        pixelAspect_0 = 0.0f;

#line 1170
    }

#line 1170
    (&surf_0)->sheenP_0 = pixelAspect_0;

#line 1177
    thread array<SlotAccum_0, int(4)> slots_2;
    thread array<float3, int(8)> lightGroups_1;

#line 1178
    uint g_1 = 0U;
    for(;;)
    {

#line 1179
        if(g_1 < 8U)
        {
        }
        else
        {

#line 1179
            break;
        }

#line 1180
        lightGroups_1[g_1] = _S220;

#line 1179
        g_1 = g_1 + 1U;

#line 1179
    }

#line 1179
    uint layer_1;

    if(writeLightingCompiled_0)
    {

#line 1181
        layer_1 = 0U;

        for(;;)
        {

#line 1183
            if(layer_1 < 4U)
            {
            }
            else
            {

#line 1183
                break;
            }

#line 1183
            uint _S281 = layer_1;

            (&slots_2[_S281])->u_3 = _S220;
            (&slots_2[_S281])->w_4 = 0.0f;
            (&slots_2[_S281])->wr_0 = 0.0f;
            (&slots_2[_S281])->s_6 = _S220;
            (&slots_2[_S281])->wdWi_0 = _S220;
            (&slots_2[_S281])->wdLit_0 = 0.0f;

#line 1183
            layer_1 = layer_1 + 1U;

#line 1183
        }

#line 1181
    }

#line 1195
    if(hasSmoothNormals_0)
    {

#line 1195
        ns_0 = shadingPointOffset_0(p_5, _S196, _S199, _S202, wn0_0, wn1_0, wn2_0, b1_2, b2_3, bg_0);

#line 1195
    }
    else
    {

#line 1195
        ns_0 = p_5;

#line 1195
    }

#line 1195
    float3 _S282 = float3(9.9999997473787516e-05f) ;
    float3 _S283 = ns_0 + bg_0 * _S282;

#line 1196
    uint _S284 = recvMask_0(_S177, &kernelContext_24);

#line 1203
    uint lightCount_0 = (&kernelContext_24)->params_0[5U];

#line 1203
    bool useRestirDi_0;
    if(((&kernelContext_24)->params_0[47U] & 4U) != 0U)
    {

#line 1204
        useRestirDi_0 = lightCount_0 > 8U;

#line 1204
    }
    else
    {

#line 1204
        useRestirDi_0 = false;

#line 1204
    }

#line 1204
    bool isVolWater_0;

#line 1204
    bool inWater_0;

#line 1204
    bool promotedGuide_0;

#line 1204
    bool hasTexturedRM_0;

#line 1204
    bool inWater_1;

#line 1204
    bool _S285;

#line 1204
    float giWeight_0;

#line 1204
    float packedRough_0;

#line 1204
    float packedMetal_0;

#line 1204
    float visRatio_0;

#line 1204
    float visTotal_1;

#line 1204
    float visLit_1;

#line 1204
    float3 wSunScatter_0;

#line 1204
    float3 curOrg_0;

#line 1204
    float3 waterBodyColor_0;

#line 1204
    float3 directDiffuse_1;

#line 1204
    float3 specular_2;
    if(!useRestirDi_0)
    {

#line 1205
        layer_1 = 0U;

#line 1205
        indirectDiffuse_1 = _S220;

#line 1205
        wSunScatter_0 = _S220;

#line 1205
        giWeight_0 = 0.0f;

#line 1205
        packedRough_0 = 0.0f;
        for(;;)
        {

#line 1206
            if(layer_1 < lightCount_0)
            {
            }
            else
            {

#line 1206
                break;
            }
            uint o_9 = layer_1 * 20U;
            uint kind_0 = (&kernelContext_24)->lights_0[o_9];
            bool virt_0 = kind_0 == 3U;
            if(virt_0)
            {

#line 1211
                needUv_0 = !writeLighting_0;

#line 1211
            }
            else
            {

#line 1211
                needUv_0 = false;

#line 1211
            }

#line 1211
            if(needUv_0)
            {

#line 1211
                directDiffuse_1 = indirectDiffuse_1;

#line 1211
                specular_2 = wSunScatter_0;

#line 1211
                visTotal_1 = giWeight_0;

#line 1211
                visLit_1 = packedRough_0;
                layer_1 = layer_1 + 1U;

#line 1212
                indirectDiffuse_1 = directDiffuse_1;

#line 1212
                wSunScatter_0 = specular_2;

#line 1212
                giWeight_0 = visTotal_1;

#line 1212
                packedRough_0 = visLit_1;

#line 1206
                continue;
            }

#line 1213
            if(((&kernelContext_24)->lights_0[o_9 + 14U] & _S284) == 0U)
            {

#line 1213
                directDiffuse_1 = indirectDiffuse_1;

#line 1213
                specular_2 = wSunScatter_0;

#line 1213
                visTotal_1 = giWeight_0;

#line 1213
                visLit_1 = packedRough_0;
                layer_1 = layer_1 + 1U;

#line 1214
                indirectDiffuse_1 = directDiffuse_1;

#line 1214
                wSunScatter_0 = specular_2;

#line 1214
                giWeight_0 = visTotal_1;

#line 1214
                packedRough_0 = visLit_1;

#line 1206
                continue;
            }

#line 1216
            float3 col_0 = float3((as_type<float>(((&kernelContext_24)->lights_0[o_9 + 1U]))), (as_type<float>(((&kernelContext_24)->lights_0[o_9 + 2U]))), (as_type<float>(((&kernelContext_24)->lights_0[o_9 + 3U])))) * float3((as_type<float>(((&kernelContext_24)->lights_0[o_9 + 4U])))) ;
            float3 vec_0 = float3((as_type<float>(((&kernelContext_24)->lights_0[o_9 + 5U]))), (as_type<float>(((&kernelContext_24)->lights_0[o_9 + 6U]))), (as_type<float>(((&kernelContext_24)->lights_0[o_9 + 7U]))));
            float lRadius_0 = (as_type<float>(((&kernelContext_24)->lights_0[o_9 + 16U])));



            bool _S286 = kind_0 == 1U;

#line 1222
            if(_S286)
            {

#line 1222
                useRestirDi_0 = true;

#line 1222
            }
            else
            {

#line 1222
                useRestirDi_0 = virt_0;

#line 1222
            }

#line 1222
            if(useRestirDi_0)
            {
                float3 wi_2 = - normalize(vec_0);
                if(_S286)
                {

#line 1225
                    isVolWater_0 = lRadius_0 > 9.9999997473787516e-06f;

#line 1225
                }
                else
                {

#line 1225
                    isVolWater_0 = false;

#line 1225
                }

#line 1225
                if(isVolWater_0)
                {
                    float2 bnL_0 = stBlueNoise2_0(_S260, (&kernelContext_24)->params_0[4U], 64U + layer_1);

                    float cosT_1 = mix(cos(min(lRadius_0, 1.5697963237762451f)), 1.0f, bnL_0.x);
                    float sinT_0 = sqrt(max(1.0f - cosT_1 * cosT_1, 0.0f));
                    float phi_0 = 6.2831854820251465f * bnL_0.y;
                    thread float3 lt_0;

#line 1232
                    thread float3 lb_0;
                    basis_0(wi_2, &lt_0, &lb_0);

#line 1233
                    curOrg_0 = normalize(lt_0 * float3((cos(phi_0) * sinT_0))  + lb_0 * float3((sin(phi_0) * sinT_0))  + wi_2 * float3(cosT_1) );

#line 1225
                }
                else
                {

#line 1225
                    curOrg_0 = wi_2;

#line 1225
                }

#line 1225
                packedMetal_0 = 1.00000001504746622e+30f;

#line 1225
                waterBodyColor_0 = col_0;

#line 1222
            }
            else
            {

#line 1241
                float3 toL_0 = vec_0 - p_5;
                float _S287 = max(dot(toL_0, toL_0), 9.99999993922529029e-09f);
                float dist_1 = sqrt(_S287);
                float3 wi_3 = toL_0 / float3(dist_1) ;
                if(lRadius_0 > 9.9999997473787516e-06f)
                {

#line 1245
                    isVolWater_0 = dist_1 > lRadius_0;

#line 1245
                }
                else
                {

#line 1245
                    isVolWater_0 = false;

#line 1245
                }

#line 1245
                if(isVolWater_0)
                {
                    float2 bnL_1 = stBlueNoise2_0(_S260, (&kernelContext_24)->params_0[4U], 64U + layer_1);
                    float r_6 = lRadius_0 * sqrt(bnL_1.x);
                    float phi_1 = 6.2831854820251465f * bnL_1.y;
                    thread float3 lt_1;

#line 1250
                    thread float3 lb_1;
                    basis_0(wi_3, &lt_1, &lb_1);

                    float3 toS_0 = vec_0 + (lt_1 * float3(cos(phi_1))  + lb_1 * float3(sin(phi_1)) ) * float3(r_6)  - p_5;

                    float dist_2 = sqrt(max(dot(toS_0, toS_0), 9.99999993922529029e-09f));

#line 1255
                    curOrg_0 = toS_0 / float3(dist_2) ;

#line 1255
                    packedMetal_0 = dist_2;

#line 1245
                }
                else
                {

#line 1245
                    curOrg_0 = wi_3;

#line 1245
                    packedMetal_0 = dist_1;

#line 1245
                }

#line 1258
                float3 liRad_1 = col_0 / float3(_S287) ;
                uint _S288 = o_9 + 15U;

#line 1259
                if((&kernelContext_24)->lights_0[_S288] != 0U)
                {

#line 1259
                    float _S289 = iesFactor_0((&kernelContext_24)->lights_0[_S288] - 1U, - curOrg_0, &kernelContext_24);

#line 1259
                    waterBodyColor_0 = liRad_1 * float3(_S289) ;

#line 1259
                }
                else
                {

#line 1259
                    waterBodyColor_0 = liRad_1;

#line 1259
                }

                if(kind_0 == 2U)
                {

                    float att_0 = saturate(dot(float3((as_type<float>(((&kernelContext_24)->lights_0[o_9 + 8U]))), (as_type<float>(((&kernelContext_24)->lights_0[o_9 + 9U]))), (as_type<float>(((&kernelContext_24)->lights_0[o_9 + 10U])))), - curOrg_0) * (as_type<float>(((&kernelContext_24)->lights_0[o_9 + 11U]))) + (as_type<float>(((&kernelContext_24)->lights_0[o_9 + 12U]))));

#line 1264
                    directDiffuse_1 = waterBodyColor_0 * float3((att_0 * att_0)) ;

#line 1261
                }
                else
                {

#line 1261
                    directDiffuse_1 = waterBodyColor_0;

#line 1261
                }

#line 1261
                waterBodyColor_0 = directDiffuse_1;

#line 1222
            }

#line 1268
            float c_2 = dot(n_7, curOrg_0);
            float cSssRaw_0 = dot(nSss_0, curOrg_0);
            if(_S244)
            {

#line 1270
                visRatio_0 = max(0.0f, (cSssRaw_0 + sssWrap_0) / ((1.0f + sssWrap_0) * (1.0f + 0.5f * sssWrap_0)));

#line 1270
            }
            else
            {

#line 1270
                visRatio_0 = max(c_2, 0.0f);

#line 1270
            }
            if(_S244)
            {

#line 1271
                isVolWater_0 = sssDiffMax_0 > 9.9999997473787516e-05f;

#line 1271
            }
            else
            {

#line 1271
                isVolWater_0 = false;

#line 1271
            }

#line 1271
            if(isVolWater_0)
            {

#line 1271
                inWater_0 = outside_0;

#line 1271
            }
            else
            {

#line 1271
                inWater_0 = false;

#line 1271
            }
            float3 kD_0 = (&surf_0)->albedo_0 * float3(((1.0f - (&surf_0)->metallic_0) * (1.0f - (&surf_0)->transmission_0) * (1.0f - (&surf_0)->fSel_0) * (1.0f - (&surf_0)->coatP_0) / 3.1415927410125732f)) ;
            bool _S290 = c_2 > 0.0f;

#line 1273
            if(_S290)
            {

#line 1273
                promotedGuide_0 = true;

#line 1273
            }
            else
            {

#line 1273
                if(inWater_0)
                {

#line 1273
                    promotedGuide_0 = visRatio_0 > 0.0f;

#line 1273
                }
                else
                {

#line 1273
                    promotedGuide_0 = false;

#line 1273
                }

#line 1273
            }

#line 1273
            if(promotedGuide_0)
            {

#line 1273
                float _S291 = shadowTransmittance_0(_S283, curOrg_0, packedMetal_0 * 0.99900001287460327f, &kernelContext_24);


                thread Lobes_0 l_2;
                (&l_2)->diffuse_0 = _S220;
                (&l_2)->specular_0 = _S220;
                if(_S290)
                {
                    float3 wiL_1 = float3(dot(curOrg_0, T_0), dot(curOrg_0, B_0), c_2);

#line 1281
                    thread Surface_0 _S292 = surf_0;

#line 1281
                    Lobes_0 _S293 = evalLobes_0(&_S292, woL_1, wiL_1, &kernelContext_24);
                    l_2 = _S293;

#line 1279
                }

#line 1284
                if(inWater_0)
                {

#line 1284
                    hasTexturedRM_0 = visRatio_0 > 0.0f;

#line 1284
                }
                else
                {

#line 1284
                    hasTexturedRM_0 = false;

#line 1284
                }

#line 1284
                if(hasTexturedRM_0)
                {

                    (&l_2)->diffuse_0 = mix((&l_2)->diffuse_0, kD_0 * float3(visRatio_0)  * mix(_S233, float3(0.72000002861022949f)  + float3(0.2800000011920929f)  * sssRadNorm_0, float3((sss_1 * (1.0f - saturate(cSssRaw_0)))) ), float3(sss_1) );

#line 1284
                }

#line 1289
                float3 cd_0 = (&l_2)->diffuse_0 * waterBodyColor_0;
                float3 cs_1 = (&l_2)->specular_0 * waterBodyColor_0;
                if(!virt_0)
                {

#line 1291
                    float3 _S294 = float3(_S291) ;

                    float3 directDiffuse_2 = indirectDiffuse_1 + cd_0 * _S294;
                    float3 specular_3 = wSunScatter_0 + cs_1 * _S294;
                    if(writeLightingCompiled_0)
                    {

#line 1295
                        inWater_1 = writeLighting_0;

#line 1295
                    }
                    else
                    {

#line 1295
                        inWater_1 = false;

#line 1295
                    }

#line 1295
                    if(inWater_1)
                    {

#line 1296
                        lightGroups_1[(&kernelContext_24)->lights_0[o_9 + 17U] & 7U] = lightGroups_1[(&kernelContext_24)->lights_0[o_9 + 17U] & 7U] + (cd_0 + cs_1) * _S294;

#line 1295
                    }

#line 1295
                    directDiffuse_1 = directDiffuse_2;

#line 1295
                    specular_2 = specular_3;

#line 1291
                }
                else
                {

#line 1291
                    directDiffuse_1 = indirectDiffuse_1;

#line 1291
                    specular_2 = wSunScatter_0;

#line 1291
                }

#line 1298
                if(writeLightingCompiled_0)
                {

#line 1298
                    inWater_1 = writeLighting_0;

#line 1298
                }
                else
                {

#line 1298
                    inWater_1 = false;

#line 1298
                }

#line 1298
                if(inWater_1)
                {

#line 1298
                    _S285 = _S290;

#line 1298
                }
                else
                {

#line 1298
                    _S285 = false;

#line 1298
                }

#line 1298
                if(_S285)
                {
                    if(virt_0)
                    {

#line 1300
                        visTotal_1 = 0.0f;

#line 1300
                    }
                    else
                    {

#line 1300
                        visTotal_1 = lum_0(cd_0 + cs_1);

#line 1300
                    }
                    float visTotal_2 = giWeight_0 + visTotal_1;
                    float visLit_2 = packedRough_0 + _S291 * visTotal_1;

#line 1302
                    float3 _S295 = float3(c_2) ;
                    accumSlot_0(&slots_2, (&kernelContext_24)->lights_0[o_9 + 13U], cd_0 / _S295, cs_1 / _S295, curOrg_0, _S291, _S291 * c_2);

#line 1303
                    visTotal_1 = visTotal_2;

#line 1303
                    visLit_1 = visLit_2;

#line 1298
                }
                else
                {

#line 1298
                    visTotal_1 = giWeight_0;

#line 1298
                    visLit_1 = packedRough_0;

#line 1298
                }

#line 1273
            }
            else
            {

#line 1273
                directDiffuse_1 = indirectDiffuse_1;

#line 1273
                specular_2 = wSunScatter_0;

#line 1273
                visTotal_1 = giWeight_0;

#line 1273
                visLit_1 = packedRough_0;

#line 1273
            }

#line 1206
            layer_1 = layer_1 + 1U;

#line 1206
            indirectDiffuse_1 = directDiffuse_1;

#line 1206
            wSunScatter_0 = specular_2;

#line 1206
            giWeight_0 = visTotal_1;

#line 1206
            packedRough_0 = visLit_1;

#line 1206
        }

#line 1206
        directDiffuse_1 = indirectDiffuse_1;

#line 1206
        specular_2 = wSunScatter_0;

#line 1206
        visTotal_1 = giWeight_0;

#line 1206
        visLit_1 = packedRough_0;

#line 1205
    }
    else
    {

#line 1205
        directDiffuse_1 = _S220;

#line 1205
        specular_2 = _S220;

#line 1205
        visTotal_1 = 0.0f;

#line 1205
        visLit_1 = 0.0f;

#line 1205
    }

#line 1309
    uint emitterCount_0 = (&kernelContext_24)->params_0[6U];

#line 1309
    uint li_0;
    if(emitterCount_0 > 0U)
    {

        if(emitterCount_0 <= 8U)
        {

#line 1313
            needUv_0 = emitterCount_0 <= (max((&kernelContext_24)->params_0[45U], 1U));

#line 1313
        }
        else
        {

#line 1313
            needUv_0 = false;

#line 1313
        }

#line 1313
        if(needUv_0)
        {

            uint _S296 = (&kernelContext_24)->params_0[45U] / emitterCount_0;

#line 1316
            uint _S297 = max(_S296, 1U);
            float _S298 = 1.0f / float(_S297);

#line 1317
            layer_1 = 0U;
            for(;;)
            {

#line 1318
                if(layer_1 < emitterCount_0)
                {
                }
                else
                {

#line 1318
                    break;
                }
                uint e_0 = layer_1 * 16U;
                if(((as_type<uint>(((&kernelContext_24)->emitters_0[e_0 + 14U]))) & _S284) == 0U)
                {

#line 1322
                    layer_1 = layer_1 + 1U;

#line 1318
                    continue;
                }



                float3 a_4 = float3((&kernelContext_24)->emitters_0[e_0], (&kernelContext_24)->emitters_0[e_0 + 1U], (&kernelContext_24)->emitters_0[e_0 + 2U]);
                float3 b_2 = float3((&kernelContext_24)->emitters_0[e_0 + 3U], (&kernelContext_24)->emitters_0[e_0 + 4U], (&kernelContext_24)->emitters_0[e_0 + 5U]);
                float3 cTri_0 = float3((&kernelContext_24)->emitters_0[e_0 + 6U], (&kernelContext_24)->emitters_0[e_0 + 7U], (&kernelContext_24)->emitters_0[e_0 + 8U]);
                float3 _S299 = float3((&kernelContext_24)->emitters_0[e_0 + 9U], (&kernelContext_24)->emitters_0[e_0 + 10U], (&kernelContext_24)->emitters_0[e_0 + 11U]);
                float _S300 = (&kernelContext_24)->emitters_0[e_0 + 12U];
                float3 _S301 = normalize(cross(b_2 - a_4, cTri_0 - a_4));

#line 1328
                li_0 = 0U;

#line 1328
                indirectDiffuse_1 = directDiffuse_1;

#line 1328
                wSunScatter_0 = specular_2;

#line 1328
                giWeight_0 = visTotal_1;

#line 1328
                packedRough_0 = visLit_1;

                for(;;)
                {

#line 1330
                    if(li_0 < _S297)
                    {
                    }
                    else
                    {

#line 1330
                        break;
                    }
                    float2 bn_0 = stBlueNoise2_0(_S260, (&kernelContext_24)->params_0[4U], layer_1 * 8U + li_0);

                    float u2_0 = bn_0.y;
                    float su_0 = sqrt(bn_0.x);

                    float3 toL_1 = a_4 * float3((1.0f - su_0))  + b_2 * float3((su_0 * (1.0f - u2_0)))  + cTri_0 * float3((su_0 * u2_0))  - p_5;
                    float _S302 = max(dot(toL_1, toL_1), 9.99999997475242708e-07f);
                    float dist_3 = sqrt(_S302);
                    float3 wi_4 = toL_1 / float3(dist_3) ;
                    float cosi_1 = dot(n_7, wi_4);
                    float cosl_0 = abs(dot(_S301, wi_4));
                    uint _S303 = e_0 + 15U;

#line 1343
                    float sp_0 = areaSpreadFactor_0(cosl_0, (&kernelContext_24)->emitters_0[_S303]);
                    if(cosi_1 > 0.0f)
                    {

#line 1344
                        needUv_0 = cosl_0 > 9.9999997473787516e-06f;

#line 1344
                    }
                    else
                    {

#line 1344
                        needUv_0 = false;

#line 1344
                    }

#line 1344
                    if(needUv_0)
                    {

#line 1344
                        useRestirDi_0 = sp_0 > 0.0f;

#line 1344
                    }
                    else
                    {

#line 1344
                        useRestirDi_0 = false;

#line 1344
                    }

#line 1344
                    if(useRestirDi_0)
                    {

#line 1344
                        float _S304 = shadowTransmittance_0(_S283, wi_4, dist_3 * 0.99900001287460327f, &kernelContext_24);


                        float3 wiL_2 = float3(dot(wi_4, T_0), dot(wi_4, B_0), cosi_1);

#line 1347
                        thread Surface_0 _S305 = surf_0;

#line 1347
                        Lobes_0 _S306 = evalLobes_0(&_S305, woL_1, wiL_2, &kernelContext_24);

#line 1347
                        float3 _S307 = float3((_S300 * cosl_0 * sp_0 / _S302 * _S298)) ;


                        float3 cd_1 = _S306.diffuse_0 * _S299 * _S307;
                        float3 cs_2 = _S306.specular_0 * _S299 * _S307;
                        if(_S304 > 0.0f)
                        {

#line 1352
                            float3 _S308 = float3(_S304) ;

                            float3 directDiffuse_3 = indirectDiffuse_1 + cd_1 * _S308;
                            float3 specular_4 = wSunScatter_0 + cs_2 * _S308;
                            if(writeLightingCompiled_0)
                            {

#line 1356
                                isVolWater_0 = writeLighting_0;

#line 1356
                            }
                            else
                            {

#line 1356
                                isVolWater_0 = false;

#line 1356
                            }

#line 1356
                            if(isVolWater_0)
                            {

#line 1357
                                lightGroups_1[emitterLightGroup_0((&kernelContext_24)->emitters_0[_S303])] = lightGroups_1[emitterLightGroup_0((&kernelContext_24)->emitters_0[_S303])] + (cd_1 + cs_2) * _S308;

#line 1356
                            }

#line 1356
                            curOrg_0 = directDiffuse_3;

#line 1356
                            waterBodyColor_0 = specular_4;

#line 1352
                        }
                        else
                        {

#line 1352
                            curOrg_0 = indirectDiffuse_1;

#line 1352
                            waterBodyColor_0 = wSunScatter_0;

#line 1352
                        }

#line 1359
                        if(writeLightingCompiled_0)
                        {

#line 1359
                            isVolWater_0 = writeLighting_0;

#line 1359
                        }
                        else
                        {

#line 1359
                            isVolWater_0 = false;

#line 1359
                        }

#line 1359
                        if(isVolWater_0)
                        {
                            float vv_0 = lum_0(cd_1 + cs_2);
                            float visTotal_3 = giWeight_0 + vv_0;
                            float visLit_3 = packedRough_0 + _S304 * vv_0;

#line 1363
                            float3 _S309 = float3(cosi_1) ;
                            accumSlot_0(&slots_2, 3U, cd_1 / _S309, cs_2 / _S309, wi_4, _S304, _S304 * cosi_1);

#line 1364
                            packedMetal_0 = visTotal_3;

#line 1364
                            visRatio_0 = visLit_3;

#line 1359
                        }
                        else
                        {

#line 1359
                            packedMetal_0 = giWeight_0;

#line 1359
                            visRatio_0 = packedRough_0;

#line 1359
                        }

#line 1359
                        indirectDiffuse_1 = curOrg_0;

#line 1359
                        wSunScatter_0 = waterBodyColor_0;

#line 1359
                        giWeight_0 = packedMetal_0;

#line 1359
                        packedRough_0 = visRatio_0;

#line 1344
                    }

#line 1330
                    li_0 = li_0 + 1U;

#line 1330
                }

#line 1330
                directDiffuse_1 = indirectDiffuse_1;

#line 1330
                specular_2 = wSunScatter_0;

#line 1330
                visTotal_1 = giWeight_0;

#line 1330
                visLit_1 = packedRough_0;

#line 1318
                layer_1 = layer_1 + 1U;

#line 1318
            }

#line 1313
        }
        else
        {

#line 1373
            uint _S310 = max((&kernelContext_24)->params_0[45U], 1U);
            float _S311 = 1.0f / float(_S310);

#line 1374
            layer_1 = 0U;
            for(;;)
            {

#line 1375
                if(layer_1 < _S310)
                {
                }
                else
                {

#line 1375
                    break;
                }
                uint _S312 = layer_1 * 2U;
                float2 bn1_0 = stBlueNoise2_0(_S260, (&kernelContext_24)->params_0[4U], _S312 + 1U);

                float u1_0 = bn1_0.x;
                float u2_1 = bn1_0.y;

                uint e_1 = sampleAlias_0((&kernelContext_24)->emitCdf_0, 0U, emitterCount_0, stBlueNoise2_0(_S260, (&kernelContext_24)->params_0[4U], _S312).x) * 16U;
                if(((as_type<uint>(((&kernelContext_24)->emitters_0[e_1 + 14U]))) & _S284) == 0U)
                {

#line 1385
                    layer_1 = layer_1 + 1U;

#line 1375
                    continue;
                }

#line 1386
                float3 a_5 = float3((&kernelContext_24)->emitters_0[e_1], (&kernelContext_24)->emitters_0[e_1 + 1U], (&kernelContext_24)->emitters_0[e_1 + 2U]);
                float3 b_3 = float3((&kernelContext_24)->emitters_0[e_1 + 3U], (&kernelContext_24)->emitters_0[e_1 + 4U], (&kernelContext_24)->emitters_0[e_1 + 5U]);
                float3 cTri_1 = float3((&kernelContext_24)->emitters_0[e_1 + 6U], (&kernelContext_24)->emitters_0[e_1 + 7U], (&kernelContext_24)->emitters_0[e_1 + 8U]);
                float3 le_0 = float3((&kernelContext_24)->emitters_0[e_1 + 9U], (&kernelContext_24)->emitters_0[e_1 + 10U], (&kernelContext_24)->emitters_0[e_1 + 11U]);
                float area_0 = (&kernelContext_24)->emitters_0[e_1 + 12U];
                float _S313 = max((&kernelContext_24)->emitters_0[e_1 + 13U], 9.99999993922529029e-09f);

                float su_1 = sqrt(u1_0);

                float3 toL_2 = a_5 * float3((1.0f - su_1))  + b_3 * float3((su_1 * (1.0f - u2_1)))  + cTri_1 * float3((su_1 * u2_1))  - p_5;
                float _S314 = max(dot(toL_2, toL_2), 9.99999997475242708e-07f);
                float dist_4 = sqrt(_S314);
                float3 wi_5 = toL_2 / float3(dist_4) ;
                float cosi_2 = dot(n_7, wi_5);
                float cosl_1 = abs(dot(normalize(cross(b_3 - a_5, cTri_1 - a_5)), wi_5));
                uint _S315 = e_1 + 15U;

#line 1401
                float sp_1 = areaSpreadFactor_0(cosl_1, (&kernelContext_24)->emitters_0[_S315]);
                if(cosi_2 > 0.0f)
                {

#line 1402
                    needUv_0 = cosl_1 > 9.9999997473787516e-06f;

#line 1402
                }
                else
                {

#line 1402
                    needUv_0 = false;

#line 1402
                }

#line 1402
                if(needUv_0)
                {

#line 1402
                    useRestirDi_0 = sp_1 > 0.0f;

#line 1402
                }
                else
                {

#line 1402
                    useRestirDi_0 = false;

#line 1402
                }

#line 1402
                if(useRestirDi_0)
                {

#line 1402
                    float _S316 = shadowTransmittance_0(_S283, wi_5, dist_4 * 0.99900001287460327f, &kernelContext_24);


                    float3 wiL_3 = float3(dot(wi_5, T_0), dot(wi_5, B_0), cosi_2);

#line 1405
                    thread Surface_0 _S317 = surf_0;

#line 1405
                    Lobes_0 _S318 = evalLobes_0(&_S317, woL_1, wiL_3, &kernelContext_24);

#line 1405
                    float3 _S319 = float3((area_0 * cosl_1 * sp_1 / (_S314 * _S313) * _S311)) ;


                    float3 cd_2 = _S318.diffuse_0 * le_0 * _S319;
                    float3 cs_3 = _S318.specular_0 * le_0 * _S319;
                    if(_S316 > 0.0f)
                    {

#line 1410
                        float3 _S320 = float3(_S316) ;

                        float3 directDiffuse_4 = directDiffuse_1 + cd_2 * _S320;
                        float3 specular_5 = specular_2 + cs_3 * _S320;
                        if(writeLightingCompiled_0)
                        {

#line 1414
                            isVolWater_0 = writeLighting_0;

#line 1414
                        }
                        else
                        {

#line 1414
                            isVolWater_0 = false;

#line 1414
                        }

#line 1414
                        if(isVolWater_0)
                        {

#line 1415
                            lightGroups_1[emitterLightGroup_0((&kernelContext_24)->emitters_0[_S315])] = lightGroups_1[emitterLightGroup_0((&kernelContext_24)->emitters_0[_S315])] + (cd_2 + cs_3) * _S320;

#line 1414
                        }

#line 1414
                        indirectDiffuse_1 = directDiffuse_4;

#line 1414
                        wSunScatter_0 = specular_5;

#line 1410
                    }
                    else
                    {

#line 1410
                        indirectDiffuse_1 = directDiffuse_1;

#line 1410
                        wSunScatter_0 = specular_2;

#line 1410
                    }

#line 1417
                    if(writeLightingCompiled_0)
                    {

#line 1417
                        isVolWater_0 = writeLighting_0;

#line 1417
                    }
                    else
                    {

#line 1417
                        isVolWater_0 = false;

#line 1417
                    }

#line 1417
                    if(isVolWater_0)
                    {
                        float vv_1 = lum_0(cd_2 + cs_3);
                        float visTotal_4 = visTotal_1 + vv_1;
                        float visLit_4 = visLit_1 + _S316 * vv_1;

#line 1421
                        float3 _S321 = float3(cosi_2) ;
                        accumSlot_0(&slots_2, 3U, cd_2 / _S321, cs_3 / _S321, wi_5, _S316, _S316 * cosi_2);

#line 1422
                        giWeight_0 = visTotal_4;

#line 1422
                        packedRough_0 = visLit_4;

#line 1417
                    }
                    else
                    {

#line 1417
                        giWeight_0 = visTotal_1;

#line 1417
                        packedRough_0 = visLit_1;

#line 1417
                    }

#line 1402
                }
                else
                {

#line 1402
                    indirectDiffuse_1 = directDiffuse_1;

#line 1402
                    wSunScatter_0 = specular_2;

#line 1402
                    giWeight_0 = visTotal_1;

#line 1402
                    packedRough_0 = visLit_1;

#line 1402
                }

#line 1402
                directDiffuse_1 = indirectDiffuse_1;

#line 1402
                specular_2 = wSunScatter_0;

#line 1402
                visTotal_1 = giWeight_0;

#line 1402
                visLit_1 = packedRough_0;

#line 1375
                layer_1 = layer_1 + 1U;

#line 1375
            }

#line 1313
        }

#line 1310
    }

#line 1310
    float _S322 = pf_0(46U, &kernelContext_24);

#line 1431
    bool _S323 = _S322 > 0.0f;

#line 1431
    if(_S323)
    {

#line 1431
        if(hasEnv_0)
        {

#line 1431
            needUv_0 = true;

#line 1431
        }
        else
        {

#line 1431
            needUv_0 = any(sky_0 > (float3(0.0f) ));

#line 1431
        }

#line 1431
    }
    else
    {

#line 1431
        needUv_0 = false;

#line 1431
    }

#line 1431
    if(needUv_0)
    {

        if(hasEnv_0)
        {

#line 1434
            float3 _S324 = envRadiance_0(n_7, &kernelContext_24);

#line 1434
            float3 _S325 = float3(0.5f)  * _S324;

#line 1434
            float3 _S326 = envRadiance_0(normalize(n_7 + T_0), &kernelContext_24);

#line 1434
            float3 _S327 = float3(0.25f) ;

#line 1434
            float3 _S328 = _S325 + _S327 * _S326;

#line 1434
            float3 _S329 = envRadiance_0(normalize(n_7 + B_0), &kernelContext_24);

#line 1434
            indirectDiffuse_1 = _S328 + _S327 * _S329;

#line 1434
        }
        else
        {

#line 1434
            indirectDiffuse_1 = sky_0;

#line 1434
        }

        float3 reflDir_0 = reflect(- wo_0, n_7);
        if(hasEnv_0)
        {

#line 1437
            float3 _S330 = envRadiance_0(reflDir_0, &kernelContext_24);

#line 1437
            wSunScatter_0 = _S330;

#line 1437
        }
        else
        {

#line 1437
            wSunScatter_0 = sky_0;

#line 1437
        }

        float3 kS_0 = clamp(schlick_0(mix(float3(fSel_1) , albedo_2, float3(metallic_2) ), _S277) * float3((1.0f - rough_1 * 0.64999997615814209f))  + float3((&surf_0)->coatP_0) , _S220, _S233);
        float3 kD_1 = float3(((1.0f - metallic_2) * (1.0f - transmission_1) * (1.0f - fSel_1))) ;

#line 1440
        float3 _S331 = float3(_S322) ;
        float3 _S332 = _S331 * kD_1 * albedo_2 * indirectDiffuse_1;
        float3 specular_6 = specular_2 + _S331 * kS_0 * wSunScatter_0;
        if(writeLightingCompiled_0)
        {

#line 1443
            needUv_0 = writeLighting_0;

#line 1443
        }
        else
        {

#line 1443
            needUv_0 = false;

#line 1443
        }

#line 1443
        if(needUv_0)
        {

#line 1444
            lightGroups_1[0U] = lightGroups_1[0U] + _S331 * (kD_1 * albedo_2 * indirectDiffuse_1 + kS_0 * wSunScatter_0);

#line 1443
        }

#line 1443
        indirectDiffuse_1 = _S332;

#line 1443
        specular_2 = specular_6;

#line 1431
    }
    else
    {

#line 1431
        indirectDiffuse_1 = _S220;

#line 1431
    }

#line 1431
    float3 emission_3;

#line 1453
    if(primOp_2 < 0.99500000476837158f)
    {
        if(volDensity_0 > 0.0f)
        {

#line 1455
            isVolWater_0 = outside_0;

#line 1455
        }
        else
        {

#line 1455
            isVolWater_0 = false;

#line 1455
        }


        if(_S322 <= 0.0f)
        {

#line 1458
            needUv_0 = !isVolWater_0;

#line 1458
        }
        else
        {

#line 1458
            needUv_0 = false;

#line 1458
        }

#line 1458
        if(needUv_0)
        {

#line 1458
            if(hasEnv_0)
            {

#line 1458
                needUv_0 = true;

#line 1458
            }
            else
            {

#line 1458
                needUv_0 = any(sky_0 > (float3(0.0f) ));

#line 1458
            }

#line 1458
        }
        else
        {

#line 1458
            needUv_0 = false;

#line 1458
        }

#line 1458
        if(needUv_0)
        {

            if(hasEnv_0)
            {

#line 1461
                float3 _S333 = envRadiance_0(n_7, &kernelContext_24);

#line 1461
                float3 _S334 = float3(0.5f)  * _S333;

#line 1461
                float3 _S335 = envRadiance_0(normalize(n_7 + T_0), &kernelContext_24);

#line 1461
                float3 _S336 = float3(0.25f) ;

#line 1461
                float3 _S337 = _S334 + _S336 * _S335;

#line 1461
                float3 _S338 = envRadiance_0(normalize(n_7 + B_0), &kernelContext_24);

#line 1461
                wSunScatter_0 = _S337 + _S336 * _S338;

#line 1461
            }
            else
            {

#line 1461
                wSunScatter_0 = sky_0;

#line 1461
            }

#line 1461
            indirectDiffuse_1 = indirectDiffuse_1 + float3(((1.0f - metallic_2) * (1.0f - transmission_1) * (1.0f - fSel_1)))  * albedo_2 * wSunScatter_0 * float3(0.85000002384185791f) ;

#line 1458
        }

#line 1458
        float3 _S339 = float3(primOp_2) ;

#line 1466
        float3 directDiffuse_5 = directDiffuse_1 * _S339;
        float3 indirectDiffuse_2 = indirectDiffuse_1 * _S339;
        float3 specular_7 = specular_2 * _S339;
        float3 emission_4 = emission_2 * _S339;
        float3 _S340 = float3((1.0f - primOp_2)) ;
        float3 _S341 = p_5 + _S172 * float3(max(0.0010000000474974513f, hitT_0 * 9.9999997473787516e-05f)) ;
        float _S342 = hitT_0;



        if(isVolWater_0)
        {

#line 1476
            pixelAspect_0 = 1.0f;

#line 1476
        }
        else
        {

#line 1476
            pixelAspect_0 = 0.0f;

#line 1476
        }

#line 1476
        float3 _S343 = float3(0.34000000357627869f) ;

#line 1476
        float3 _S344 = float3(0.05000000074505806f) ;

        float3 _S345 = ((_S233 - volAbs_0) * _S343 + _S344) * float3(volDensity_0) ;

        if(isVolWater_0)
        {

#line 1480
            layer_1 = 0U;

            for(;;)
            {

#line 1482
                if(layer_1 < lightCount_0)
                {
                }
                else
                {

#line 1482
                    wSunScatter_0 = _S220;

#line 1482
                    break;
                }
                uint so_0 = layer_1 * 20U;
                if((&kernelContext_24)->lights_0[so_0] == 1U)
                {
                    float3 sWi_0 = - normalize(float3((as_type<float>(((&kernelContext_24)->lights_0[so_0 + 5U]))), (as_type<float>(((&kernelContext_24)->lights_0[so_0 + 6U]))), (as_type<float>(((&kernelContext_24)->lights_0[so_0 + 7U])))));
                    float _S346 = sWi_0.y;

#line 1488
                    if(_S346 > 0.0f)
                    {

#line 1488
                        float _S347 = shadowTransmittance_0(p_5 + bg_0 * float3(0.0020000000949949026f) , sWi_0, 1.00000001504746622e+30f, &kernelContext_24);

#line 1488
                        wSunScatter_0 = clamp(float3((as_type<float>(((&kernelContext_24)->lights_0[so_0 + 1U]))), (as_type<float>(((&kernelContext_24)->lights_0[so_0 + 2U]))), (as_type<float>(((&kernelContext_24)->lights_0[so_0 + 3U])))) * float3((as_type<float>(((&kernelContext_24)->lights_0[so_0 + 4U]))))  * float3((0.012000000104308128f * _S346 * _S347)) , _S220, float3(0.2800000011920929f) );

#line 1488
                    }
                    else
                    {

#line 1488
                        wSunScatter_0 = _S220;

#line 1488
                    }

#line 1494
                    break;
                }

#line 1482
                layer_1 = layer_1 + 1U;

#line 1482
            }

#line 1480
        }
        else
        {

#line 1480
            wSunScatter_0 = _S220;

#line 1480
        }

#line 1498
        if(hasEnv_0)
        {

#line 1498
            float3 _S348 = envRadiance_0(float3(0.0f, 1.0f, 0.0f), &kernelContext_24);

#line 1498
            bg_0 = _S348;

#line 1498
        }
        else
        {

#line 1498
            bg_0 = sky_0;

#line 1498
        }

#line 1498
        float3 _S349 = float3(0.045000001788139343f) ;

#line 1498
        float3 _S350 = volAbs_0 * (_S349 * bg_0 + wSunScatter_0);
        thread float3 lOrgX_0;

#line 1499
        thread float3 lCamDirX_0;

#line 1499
        float3 _S351 = pixelRay_0(pxNativeRay_0 + float2(1.0f, 0.0f), _S161, _S162, _S165, aspect_3, isOrtho_1, &lOrgX_0, &lCamDirX_0, &kernelContext_24);

#line 1499
        thread float3 lOrgY_0;

#line 1499
        thread float3 lCamDirY_0;

#line 1499
        float3 _S352 = pixelRay_0(pxNativeRay_0 + float2(0.0f, 1.0f), _S161, _S162, _S165, aspect_3, isOrtho_1, &lOrgY_0, &lCamDirY_0, &kernelContext_24);

#line 1499
        curOrg_0 = _S341;

#line 1499
        inWater_0 = isVolWater_0;

#line 1499
        waterBodyColor_0 = _S350;

#line 1499
        promotedGuide_0 = isVolWater_0;

#line 1499
        float3 waterSigmaA_0 = _S345;

#line 1499
        giWeight_0 = pixelAspect_0;

#line 1499
        packedRough_0 = rough_1;

#line 1499
        packedMetal_0 = metallic_2;

#line 1499
        hasTexturedRM_0 = _S237;

#line 1499
        layer_1 = 0U;

#line 1499
        float3 remain_0 = _S340;

#line 1499
        indirectDiffuse_1 = indirectDiffuse_2;

#line 1499
        emission_3 = emission_4;

#line 1499
        visRatio_0 = _S342;

#line 1499
        directDiffuse_1 = directDiffuse_5;

#line 1499
        specular_2 = specular_7;



        for(;;)
        {

#line 1503
            if(layer_1 < 4U)
            {

#line 1503
                needUv_0 = (max(remain_0.x, max(remain_0.y, remain_0.z))) > 0.019999999552965164f;

#line 1503
            }
            else
            {

#line 1503
                needUv_0 = false;

#line 1503
            }

#line 1503
            if(needUv_0)
            {
            }
            else
            {

#line 1503
                break;
            }
            thread RayDesc_0 cRay_0;
            (&cRay_0)->Origin_0 = curOrg_0;
            (&cRay_0)->Direction_0 = _S172;
            (&cRay_0)->TMin_0 = 0.0f;
            (&cRay_0)->TMax_0 = 1.00000001504746622e+30f;
            thread raytracing::intersection_query<raytracing::triangle_data, raytracing::instancing> cq_0;
            (&cq_0)->reset({ (cRay_0.Origin_0), (cRay_0.Direction_0), (cRay_0.TMin_0), (cRay_0.TMax_0) }, ((&kernelContext_24)->scene_0), (1U), _slang_ray_flags_to_intersection_params((1U)));
            for(;;)
            {

#line 1512
                bool _S353 = ((&cq_0)->next());

#line 1512
                if(_S353)
                {
                }
                else
                {

#line 1512
                    break;
                }

#line 1512
            }
            uint _S354 = (_slang_committed_intersection_type_to_uint((&cq_0)->get_committed_intersection_type()));

#line 1513
            if(_S354 != 1U)
            {
                if(inWater_0)
                {

#line 1515
                    indirectDiffuse_1 = indirectDiffuse_1 + remain_0 * waterBodyColor_0;

#line 1515
                }
                else
                {


                    if((&kernelContext_24)->params_0[11U] == 0U)
                    {
                        if(hasEnv_0)
                        {

#line 1522
                            float3 _S355 = envRadiance_0(_S172, &kernelContext_24);

#line 1522
                            bg_0 = _S355;

#line 1522
                        }
                        else
                        {

#line 1522
                            bg_0 = sky_0;

#line 1522
                        }

#line 1522
                        emission_3 = emission_3 + remain_0 * bg_0;

#line 1520
                    }

#line 1515
                }

#line 1524
                if(!promotedGuide_0)
                {
                    (&kernelContext_24)->texIdsOut_0.write(uint4(0U, 0U, int(0), int(0)),_S260);
                    (&kernelContext_24)->texGuideOut_0.write(float4(0.0f, 0.0f, 0.0f, 0.0f),_S260);

#line 1527
                    giWeight_0 = 0.0f;

#line 1524
                }

#line 1530
                break;
            }

            uint lInstIdx_0 = ((&cq_0)->get_committed_instance_id());
            uint lPrim_0 = ((&cq_0)->get_committed_primitive_id());
            float2 lBary_0 = ((&cq_0)->get_committed_triangle_barycentric_coord());
            float stepT_0 = ((&cq_0)->get_committed_distance());
            float curT_0 = visRatio_0 + stepT_0;

#line 1537
            float3 _S356 = float3(stepT_0) ;
            float3 lP_0 = curOrg_0 + _S172 * _S356;
            float3 _S357 = lP_0 + _S172 * float3(max(0.0010000000474974513f, stepT_0 * 9.9999997473787516e-05f)) ;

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

            uint _S358 = 8U * li0_0;

#line 1553
            float2 luv0_0 = float2((&kernelContext_24)->uvs_0[_S358], (&kernelContext_24)->uvs_0[_S358 + 1U]);
            uint _S359 = 8U * li1_0;
            uint _S360 = 8U * li2_0;
            float2 ld1_0 = float2((&kernelContext_24)->uvs_0[_S359], (&kernelContext_24)->uvs_0[_S359 + 1U]) - luv0_0;
            float2 ld2_0 = float2((&kernelContext_24)->uvs_0[_S360], (&kernelContext_24)->uvs_0[_S360 + 1U]) - luv0_0;
            float2 luv_0 = luv0_0 + float2(lb1_0)  * ld1_0 + float2(lb2_0)  * ld2_0;

            float opL_0 = (&kernelContext_24)->materials_0[lMi_0 + 22U];
            uint lTexOp_0 = uint((&kernelContext_24)->materials_0[lMi_0 + 23U]);
            if(lTexOp_0 > 0U)
            {

#line 1562
                useRestirDi_0 = opL_0 > 0.0f;

#line 1562
            }
            else
            {

#line 1562
                useRestirDi_0 = false;

#line 1562
            }

#line 1562
            float opL_1;

#line 1562
            if(useRestirDi_0)
            {

#line 1562
                opL_1 = opL_0 * (((&(&kernelContext_24)->texHeap_0->textures_0)->data_0[lTexOp_0 - 1U]).sample(((&kernelContext_24)->texHeap_0->linearSampler_0), (luv_0), level((0.0f)))).x;

#line 1562
            }
            else
            {

#line 1562
                opL_1 = opL_0;

#line 1562
            }

#line 1568
            float opL_2 = clamp(opL_1, 0.0f, 1.0f);
            if(opL_2 < 0.004999999888241291f)
            {

#line 1503
                uint _S361 = layer_1 + 1U;

#line 1503
                curOrg_0 = _S357;

#line 1503
                layer_1 = _S361;

#line 1503
                visRatio_0 = curT_0;

#line 1503
                continue;
            }

#line 1503
            float3 remain_1;

#line 1503
            float3 indirectDiffuse_3;

#line 1572
            if(inWater_0)
            {

                float3 wTrans_0 = exp(- waterSigmaA_0 * _S356);
                float3 indirectDiffuse_4 = indirectDiffuse_1 + remain_0 * (_S233 - wTrans_0) * waterBodyColor_0;
                float3 remain_2 = remain_0 * wTrans_0;

#line 1577
                inWater_1 = false;

#line 1577
                remain_1 = remain_2;

#line 1577
                indirectDiffuse_3 = indirectDiffuse_4;

#line 1572
            }
            else
            {

#line 1572
                inWater_1 = inWater_0;

#line 1572
                remain_1 = remain_0;

#line 1572
                indirectDiffuse_3 = indirectDiffuse_1;

#line 1572
            }

#line 1581
            uint _S362 = lInst_0 + 4U;

#line 1581
            float3 _S363 = vertexPos_0(li0_0, &kernelContext_24);

#line 1581
            float3 _S364 = transformPoint_0(_S362, _S363, &kernelContext_24);

#line 1581
            float3 _S365 = vertexPos_0(li1_0, &kernelContext_24);

#line 1581
            float3 _S366 = transformPoint_0(_S362, _S365, &kernelContext_24);

#line 1581
            float3 _S367 = vertexPos_0(li2_0, &kernelContext_24);

#line 1581
            float3 _S368 = transformPoint_0(_S362, _S367, &kernelContext_24);


            float3 le1_0 = _S366 - _S364;
            float3 le2_0 = _S368 - _S364;

            uint lTexBase_0 = uint((&kernelContext_24)->materials_0[lMi_0 + 10U]);
            uint lTexMR_0 = uint((&kernelContext_24)->materials_0[lMi_0 + 11U]);
            uint lTexEm_0 = uint((&kernelContext_24)->materials_0[lMi_0 + 12U]);
            uint lTexNm_0 = uint((&kernelContext_24)->materials_0[lMi_0 + 13U]);

#line 1590
            float2 ldUVdy_0;

#line 1590
            float2 lTexRM_0;


            if((((lTexBase_0 | lTexMR_0) | lTexEm_0) | lTexNm_0) != 0U)
            {
                thread float ltX_0;
                thread float2 lbX_0;
                bool lokX_0 = intersectTriPlane_0(lOrgX_0, _S351, _S364, le1_0, le2_0, &ltX_0, &lbX_0);

#line 1595
                thread float ltY_0;
                thread float2 lbY_0;

                bool lokY_0 = intersectTriPlane_0(lOrgY_0, _S352, _S364, le1_0, le2_0, &ltY_0, &lbY_0);
                if(lokX_0)
                {

#line 1599
                    ldUVdx_0 = luv0_0 + float2(lbX_0.x)  * ld1_0 + float2(lbX_0.y)  * ld2_0 - luv_0;

#line 1599
                }
                else
                {

#line 1599
                    ldUVdx_0 = _S209;

#line 1599
                }
                if(lokY_0)
                {

#line 1600
                    ldUVdy_0 = luv0_0 + float2(lbY_0.x)  * ld1_0 + float2(lbY_0.y)  * ld2_0 - luv_0;

#line 1600
                }
                else
                {

#line 1600
                    ldUVdy_0 = _S209;

#line 1600
                }
                float llx_0 = length(ldUVdx_0);
                if(llx_0 > 0.5f)
                {

#line 1602
                    lTexRM_0 = ldUVdx_0 * float2((0.5f / llx_0)) ;

#line 1602
                }
                else
                {

#line 1602
                    lTexRM_0 = ldUVdx_0;

#line 1602
                }
                float lly_0 = length(ldUVdy_0);

#line 1603
                float2 ldUVdy_1;
                if(lly_0 > 0.5f)
                {

#line 1604
                    ldUVdy_1 = ldUVdy_0 * float2((0.5f / lly_0)) ;

#line 1604
                }
                else
                {

#line 1604
                    ldUVdy_1 = ldUVdy_0;

#line 1604
                }

#line 1604
                ldUVdx_0 = lTexRM_0;

#line 1604
                ldUVdy_0 = ldUVdy_1;

#line 1593
            }
            else
            {

#line 1593
                ldUVdx_0 = _S209;

#line 1593
                ldUVdy_0 = _S209;

#line 1593
            }

#line 1607
            float3 lNg_0 = normalize(cross(le1_0, le2_0));
            bool lOut_0 = (dot(lNg_0, _S172)) <= 0.0f;

#line 1608
            float3 lNout_0;
            if(lOut_0)
            {

#line 1609
                lNout_0 = lNg_0;

#line 1609
            }
            else
            {

#line 1609
                lNout_0 = - lNg_0;

#line 1609
            }

#line 1609
            float3 _S369 = vertexNormal_0(li0_0, &kernelContext_24);

            float3 _S370 = float3(lb0_0)  * _S369;

#line 1611
            float3 _S371 = vertexNormal_0(li1_0, &kernelContext_24);

#line 1611
            float3 _S372 = _S370 + float3(lb1_0)  * _S371;

#line 1611
            float3 _S373 = vertexNormal_0(li2_0, &kernelContext_24);

#line 1611
            float3 lNsObj_0 = _S372 + float3(lb2_0)  * _S373;

#line 1611
            float3 lNs_0;
            if((dot(lNsObj_0, lNsObj_0)) > 9.999999960041972e-13f)
            {

#line 1612
                float3 _S374 = transformNormal_0(_S362, lNsObj_0, &kernelContext_24);

                float3 lNs_1 = normalize(_S374);
                if((dot(lNs_1, lNg_0)) < 0.0f)
                {

#line 1615
                    lNs_0 = - lNs_1;

#line 1615
                }
                else
                {

#line 1615
                    lNs_0 = lNs_1;

#line 1615
                }

#line 1612
            }
            else
            {

#line 1612
                lNs_0 = lNg_0;

#line 1612
            }

#line 1612
            float3 lN_0;

#line 1618
            if(lOut_0)
            {

#line 1618
                lN_0 = lNs_0;

#line 1618
            }
            else
            {

#line 1618
                lN_0 = - lNs_0;

#line 1618
            }


            float3 lAlb_0 = float3((&kernelContext_24)->materials_0[lMi_0], (&kernelContext_24)->materials_0[lMi_0 + 1U], (&kernelContext_24)->materials_0[lMi_0 + 2U]);

#line 1621
            float3 lAlb_1;


            if(lTexBase_0 > 0U)
            {

#line 1624
                lAlb_1 = lAlb_0 * (((&(&kernelContext_24)->texHeap_0->textures_0)->data_0[lTexBase_0 - 1U]).sample(((&kernelContext_24)->texHeap_0->linearSampler_0), (luv_0), gradient2d((ldUVdx_0), (ldUVdy_0)))).xyz;

#line 1624
            }
            else
            {

#line 1624
                lAlb_1 = lAlb_0;

#line 1624
            }

            if(lTexMR_0 > 0U)
            {

#line 1626
                lTexRM_0 = (((&(&kernelContext_24)->texHeap_0->textures_0)->data_0[lTexMR_0 - 1U]).sample(((&kernelContext_24)->texHeap_0->linearSampler_0), (luv_0), gradient2d((ldUVdx_0), (ldUVdy_0)))).yz;

#line 1626
            }
            else
            {

#line 1626
                lTexRM_0 = _S232;

#line 1626
            }

#line 1626
            float3 lTexEmCol_0;

            if(lTexEm_0 > 0U)
            {

#line 1628
                lTexEmCol_0 = (((&(&kernelContext_24)->texHeap_0->textures_0)->data_0[lTexEm_0 - 1U]).sample(((&kernelContext_24)->texHeap_0->linearSampler_0), (luv_0), gradient2d((ldUVdx_0), (ldUVdy_0)))).xyz;

#line 1628
            }
            else
            {

#line 1628
                lTexEmCol_0 = _S233;

#line 1628
            }

#line 1628
            float3 lN_1;

            if(lTexNm_0 > 0U)
            {
                float _S375 = ld1_0.x;

#line 1632
                float _S376 = ld2_0.y;

#line 1632
                float _S377 = ld2_0.x;

#line 1632
                float _S378 = ld1_0.y;

#line 1632
                float detL_0 = _S375 * _S376 - _S377 * _S378;

#line 1632
                float3 _S379 = float3(detL_0) ;
                float3 dPduL_0 = (le1_0 * float3(_S376)  - le2_0 * float3(_S378) ) / _S379;
                float3 dPdvL_0 = (le2_0 * float3(_S375)  - le1_0 * float3(_S377) ) / _S379;
                float3 tgL_0 = dPduL_0 - lNs_0 * float3(dot(lNs_0, dPduL_0)) ;
                if((abs(detL_0)) > 9.99999968265522539e-21f)
                {

#line 1636
                    isVolWater_0 = (dot(tgL_0, tgL_0)) > 9.99999968265522539e-21f;

#line 1636
                }
                else
                {

#line 1636
                    isVolWater_0 = false;

#line 1636
                }

#line 1636
                if(isVolWater_0)
                {
                    float3 tgL_1 = normalize(tgL_0);
                    float3 btL_0 = cross(lNs_0, tgL_1);
                    if((dot(btL_0, dPdvL_0)) > 0.0f)
                    {

#line 1640
                        lN_1 = - btL_0;

#line 1640
                    }
                    else
                    {

#line 1640
                        lN_1 = btL_0;

#line 1640
                    }

                    float3 ntL_0 = (((&(&kernelContext_24)->texHeap_0->textures_0)->data_0[lTexNm_0 - 1U]).sample(((&kernelContext_24)->texHeap_0->linearSampler_0), (luv_0), gradient2d((ldUVdx_0), (ldUVdy_0)))).xyz * float3(2.0f)  - float3(1.0f) ;
                    uint _S380 = lMi_0 + 14U;

#line 1643
                    float3 lNs_2 = normalize(float3((ntL_0.x * (&kernelContext_24)->materials_0[_S380]))  * tgL_1 + float3((ntL_0.y * (&kernelContext_24)->materials_0[_S380]))  * lN_1 + float3(ntL_0.z)  * lNs_0);
                    if(lOut_0)
                    {

#line 1644
                        bg_0 = lNs_2;

#line 1644
                    }
                    else
                    {

#line 1644
                        bg_0 = - lNs_2;

#line 1644
                    }

#line 1644
                    lN_1 = bg_0;

#line 1636
                }
                else
                {

#line 1636
                    lN_1 = lN_0;

#line 1636
                }

#line 1630
            }
            else
            {

#line 1630
                lN_1 = lN_0;

#line 1630
            }

#line 1647
            float lSss_0 = (&kernelContext_24)->materials_0[lMi_0 + 24U];

            float lSssAvgR_0 = ((&kernelContext_24)->materials_0[lMi_0 + 25U] + (&kernelContext_24)->materials_0[lMi_0 + 26U] + (&kernelContext_24)->materials_0[lMi_0 + 27U]) * 0.3333333432674408f;
            float lSssSoft_0 = clamp(lSss_0 * lSssAvgR_0 * 8.0f, 0.0f, 0.72000002861022949f);
            bool _S381 = lSss_0 > 0.0010000000474974513f;

#line 1651
            float3 lNsss_0;

#line 1651
            if(_S381)
            {

#line 1651
                lNsss_0 = normalize(mix(lN_1, lN_0, float3(lSssSoft_0) ));

#line 1651
            }
            else
            {

#line 1651
                lNsss_0 = lN_1;

#line 1651
            }
            float _S382 = clamp(lSss_0 * (0.2800000011920929f + 4.8000001907348633f * lSssAvgR_0), 0.0f, 0.72000002861022949f);
            float lVolDens_0 = (&kernelContext_24)->materials_0[lMi_0 + 31U];
            float3 lVolAbs_0 = float3((&kernelContext_24)->materials_0[lMi_0 + 28U], (&kernelContext_24)->materials_0[lMi_0 + 29U], (&kernelContext_24)->materials_0[lMi_0 + 30U]);

            float lWoN_0 = dot(lN_1, wo_0);

#line 1656
            float3 lN_2;
            if(lWoN_0 < 0.05000000074505806f)
            {

#line 1657
                lN_2 = normalize(lN_1 + wo_0 * float3((0.05000000074505806f - lWoN_0)) );

#line 1657
            }
            else
            {

#line 1657
                lN_2 = lN_1;

#line 1657
            }


            thread float3 lT_0;

#line 1660
            thread float3 lB_0;
            basis_0(lN_2, &lT_0, &lB_0);
            float _S383 = max(dot(wo_0, lN_2), 9.9999997473787516e-05f);

#line 1662
            float3 lWoL_0 = float3(dot(wo_0, lT_0), dot(wo_0, lB_0), _S383);
            float lMetal_0 = (&kernelContext_24)->materials_0[lMi_0 + 6U] * lTexRM_0.y;
            float lRough_0 = (&kernelContext_24)->materials_0[lMi_0 + 7U] * lTexRM_0.x;
            float lTrans_0 = (&kernelContext_24)->materials_0[lMi_0 + 8U];
            float lIor_0 = (&kernelContext_24)->materials_0[lMi_0 + 9U];

#line 1666
            float lEta_0;
            if(lOut_0)
            {

#line 1667
                lEta_0 = lIor_0;

#line 1667
            }
            else
            {

#line 1667
                lEta_0 = 1.0f / lIor_0;

#line 1667
            }
            float lFSel_0 = fresnelDielectric_0(_S383, lEta_0);

            thread Surface_0 lSurf_0;
            (&lSurf_0)->albedo_0 = lAlb_1;
            (&lSurf_0)->metallic_0 = lMetal_0;
            float _S384 = max(lRough_0 * lRough_0, 0.0010000000474974513f);

#line 1673
            (&lSurf_0)->alpha_1 = _S384;
            (&lSurf_0)->alphaX_0 = _S384;
            (&lSurf_0)->alphaY_0 = _S384;
            (&lSurf_0)->transmission_0 = lTrans_0;
            (&lSurf_0)->ior_0 = lIor_0;
            (&lSurf_0)->eta_1 = lEta_0;
            (&lSurf_0)->dispersion_0 = (&kernelContext_24)->materials_0[lMi_0 + 21U];
            (&lSurf_0)->fSel_0 = lFSel_0;
            if(lOut_0)
            {

#line 1681
                pixelAspect_0 = (&kernelContext_24)->materials_0[lMi_0 + 15U];

#line 1681
            }
            else
            {

#line 1681
                pixelAspect_0 = 0.0f;

#line 1681
            }

#line 1681
            (&lSurf_0)->coat_0 = pixelAspect_0;
            uint _S385 = lMi_0 + 16U;

#line 1682
            (&lSurf_0)->coatAlpha_0 = max((&kernelContext_24)->materials_0[_S385] * (&kernelContext_24)->materials_0[_S385], 0.0010000000474974513f);
            (&lSurf_0)->coatP_0 = pixelAspect_0 * fresnelDielectric_0(_S383, 1.5f);
            if(lOut_0)
            {

#line 1684
                bg_0 = float3((&kernelContext_24)->materials_0[lMi_0 + 18U], (&kernelContext_24)->materials_0[lMi_0 + 19U], (&kernelContext_24)->materials_0[lMi_0 + 20U]);

#line 1684
            }
            else
            {

#line 1684
                bg_0 = _S220;

#line 1684
            }

#line 1684
            (&lSurf_0)->sheenColor_0 = bg_0;
            float _S386 = max(bg_0.x, max(bg_0.y, bg_0.z));
            float _S387 = max((&kernelContext_24)->materials_0[lMi_0 + 17U], 0.070000000298023224f);
            (&lSurf_0)->sheenAlpha_0 = _S387 * _S387;
            if(_S386 > 0.0f)
            {

#line 1688
                float _S388 = sheenAlbedo_0(_S383, _S387, &kernelContext_24);

#line 1688
                sss_1 = _S386 * _S388;

#line 1688
            }
            else
            {

#line 1688
                sss_1 = 0.0f;

#line 1688
            }

#line 1688
            (&lSurf_0)->sheenP_0 = sss_1;

#line 1693
            float3 lEmit_0 = float3((&kernelContext_24)->materials_0[lMi_0 + 3U], (&kernelContext_24)->materials_0[lMi_0 + 4U], (&kernelContext_24)->materials_0[lMi_0 + 5U]) * lTexEmCol_0;
            float3 _S389 = lP_0 + lNout_0 * _S282;

#line 1694
            uint _S390 = recvMask_0(lInstIdx_0, &kernelContext_24);

#line 1694
            li_0 = 0U;

#line 1694
            float3 lDirect_0 = _S220;

#line 1694
            float3 lSpec_2 = _S220;


            for(;;)
            {

#line 1697
                if(li_0 < lightCount_0)
                {
                }
                else
                {

#line 1697
                    break;
                }
                uint o_10 = li_0 * 20U;
                uint kind_1 = (&kernelContext_24)->lights_0[o_10];
                if(kind_1 == 3U)
                {

#line 1701
                    isVolWater_0 = true;

#line 1701
                }
                else
                {

#line 1701
                    isVolWater_0 = ((&kernelContext_24)->lights_0[o_10 + 14U] & _S390) == 0U;

#line 1701
                }

#line 1701
                if(isVolWater_0)
                {

#line 1701
                    lSpec_0 = lSpec_2;
                    li_0 = li_0 + 1U;

#line 1702
                    lSpec_2 = lSpec_0;

#line 1697
                    continue;
                }

#line 1703
                float3 col_1 = float3((as_type<float>(((&kernelContext_24)->lights_0[o_10 + 1U]))), (as_type<float>(((&kernelContext_24)->lights_0[o_10 + 2U]))), (as_type<float>(((&kernelContext_24)->lights_0[o_10 + 3U])))) * float3((as_type<float>(((&kernelContext_24)->lights_0[o_10 + 4U])))) ;
                float3 vec_1 = float3((as_type<float>(((&kernelContext_24)->lights_0[o_10 + 5U]))), (as_type<float>(((&kernelContext_24)->lights_0[o_10 + 6U]))), (as_type<float>(((&kernelContext_24)->lights_0[o_10 + 7U]))));



                if(kind_1 == 1U)
                {

#line 1708
                    wi_1 = - normalize(vec_1);

#line 1708
                    dist_0 = 1.00000001504746622e+30f;

#line 1708
                    liRad_0 = col_1;

#line 1708
                }
                else
                {

#line 1716
                    float3 toL_3 = vec_1 - lP_0;
                    float _S391 = max(dot(toL_3, toL_3), 9.99999993922529029e-09f);
                    float dist_5 = sqrt(_S391);
                    float3 wi_6 = toL_3 / float3(dist_5) ;
                    float3 liRad_2 = col_1 / float3(_S391) ;
                    uint _S392 = o_10 + 15U;

#line 1721
                    if((&kernelContext_24)->lights_0[_S392] != 0U)
                    {

#line 1721
                        float _S393 = iesFactor_0((&kernelContext_24)->lights_0[_S392] - 1U, - wi_6, &kernelContext_24);

#line 1721
                        wi_1 = liRad_2 * float3(_S393) ;

#line 1721
                    }
                    else
                    {

#line 1721
                        wi_1 = liRad_2;

#line 1721
                    }

                    if(kind_1 == 2U)
                    {

                        float att_1 = saturate(dot(float3((as_type<float>(((&kernelContext_24)->lights_0[o_10 + 8U]))), (as_type<float>(((&kernelContext_24)->lights_0[o_10 + 9U]))), (as_type<float>(((&kernelContext_24)->lights_0[o_10 + 10U])))), - wi_6) * (as_type<float>(((&kernelContext_24)->lights_0[o_10 + 11U]))) + (as_type<float>(((&kernelContext_24)->lights_0[o_10 + 12U]))));

#line 1726
                        liRad_0 = wi_1 * float3((att_1 * att_1)) ;

#line 1723
                    }
                    else
                    {

#line 1723
                        liRad_0 = wi_1;

#line 1723
                    }

#line 1723
                    wi_1 = wi_6;

#line 1723
                    dist_0 = dist_5;

#line 1708
                }

#line 1730
                float c_3 = dot(lN_2, wi_1);
                if(_S381)
                {

#line 1731
                    float _S394 = 1.0f + _S382;

#line 1731
                    lcWrap_0 = max(0.0f, (dot(lNsss_0, wi_1) + _S382) / (_S394 * _S394));

#line 1731
                }
                else
                {

#line 1731
                    lcWrap_0 = max(c_3, 0.0f);

#line 1731
                }
                bool _S395 = c_3 > 0.0f;

#line 1732
                if(_S395)
                {

#line 1732
                    _S285 = true;

#line 1732
                }
                else
                {

#line 1732
                    if(_S381)
                    {

#line 1732
                        _S285 = lcWrap_0 > 0.0f;

#line 1732
                    }
                    else
                    {

#line 1732
                        _S285 = false;

#line 1732
                    }

#line 1732
                }

#line 1732
                if(_S285)
                {

#line 1732
                    float _S396 = shadowTransmittance_0(_S389, wi_1, dist_0 * 0.99900001287460327f, &kernelContext_24);


                    if(_S381)
                    {

#line 1735
                        lLift_0 = lSss_0 * clamp(lSssAvgR_0 * 2.5999999046325684f, 0.0f, 0.2199999988079071f);

#line 1735
                    }
                    else
                    {

#line 1735
                        lLift_0 = 0.0f;

#line 1735
                    }

#line 1735
                    float dTr_0;
                    if(_S381)
                    {

#line 1736
                        dTr_0 = mix(_S396, max(_S396, lLift_0), lSss_0 * 0.69999998807907104f);

#line 1736
                    }
                    else
                    {

#line 1736
                        dTr_0 = _S396;

#line 1736
                    }
                    thread Lobes_0 l_3;
                    (&l_3)->diffuse_0 = _S220;
                    (&l_3)->specular_0 = _S220;
                    if(_S395)
                    {
                        float3 wiL_4 = float3(dot(wi_1, lT_0), dot(wi_1, lB_0), c_3);

#line 1742
                        thread Surface_0 _S397 = lSurf_0;

#line 1742
                        Lobes_0 _S398 = evalLobes_0(&_S397, lWoL_0, wiL_4, &kernelContext_24);
                        l_3 = _S398;

#line 1740
                    }

#line 1745
                    if(_S381)
                    {

#line 1745
                        _S158 = lcWrap_0 > 0.0f;

#line 1745
                    }
                    else
                    {

#line 1745
                        _S158 = false;

#line 1745
                    }

#line 1745
                    if(_S158)
                    {

                        (&l_3)->diffuse_0 = mix((&l_3)->diffuse_0, lAlb_1 * float3(((1.0f - lMetal_0) * (1.0f - lTrans_0) * (1.0f - lFSel_0) * (1.0f - (&lSurf_0)->coatP_0) / 3.1415927410125732f))  * float3(lcWrap_0) , float3(lSss_0) );

#line 1745
                    }

#line 1751
                    float3 lSpec_3 = lSpec_2 + (&l_3)->specular_0 * liRad_0 * float3(_S396) ;

#line 1751
                    lSpec_0 = lDirect_0 + (&l_3)->diffuse_0 * liRad_0 * float3(dTr_0) ;

#line 1751
                    lSpec_1 = lSpec_3;

#line 1732
                }
                else
                {

#line 1732
                    lSpec_0 = lDirect_0;

#line 1732
                    lSpec_1 = lSpec_2;

#line 1732
                }

#line 1732
                lDirect_0 = lSpec_0;

#line 1732
                lSpec_0 = lSpec_1;

#line 1697
                li_0 = li_0 + 1U;

#line 1697
                lSpec_2 = lSpec_0;

#line 1697
            }

#line 1754
            if(_S323)
            {

#line 1754
                isVolWater_0 = true;

#line 1754
            }
            else
            {

#line 1754
                isVolWater_0 = promotedGuide_0;

#line 1754
            }

#line 1754
            if(isVolWater_0)
            {

#line 1754
                if(hasEnv_0)
                {

#line 1754
                    _S285 = true;

#line 1754
                }
                else
                {

#line 1754
                    _S285 = any(sky_0 > (float3(0.0f) ));

#line 1754
                }

#line 1754
            }
            else
            {

#line 1754
                _S285 = false;

#line 1754
            }

#line 1754
            if(_S285)
            {
                if(_S323)
                {

#line 1756
                    dist_0 = _S322;

#line 1756
                }
                else
                {

#line 1756
                    dist_0 = 0.75f;

#line 1756
                }

                if(hasEnv_0)
                {

#line 1758
                    float3 _S399 = envRadiance_0(lNsss_0, &kernelContext_24);

#line 1758
                    float3 _S400 = float3(0.5f)  * _S399;

#line 1758
                    float3 _S401 = envRadiance_0(normalize(lNsss_0 + lT_0), &kernelContext_24);

#line 1758
                    float3 _S402 = float3(0.25f) ;

#line 1758
                    float3 _S403 = _S400 + _S402 * _S401;

#line 1758
                    float3 _S404 = envRadiance_0(normalize(lNsss_0 + lB_0), &kernelContext_24);

#line 1758
                    wi_1 = _S403 + _S402 * _S404;

#line 1758
                }
                else
                {

#line 1758
                    wi_1 = sky_0;

#line 1758
                }

                if(hasEnv_0)
                {

#line 1760
                    float3 _S405 = envRadiance_0(reflect(- wo_0, lN_2), &kernelContext_24);

#line 1760
                    liRad_0 = _S405;

#line 1760
                }
                else
                {

#line 1760
                    liRad_0 = sky_0;

#line 1760
                }

                float3 lkS_0 = clamp(schlick_0(mix(float3(lFSel_0) , lAlb_1, float3(lMetal_0) ), _S383) * float3((1.0f - lRough_0 * 0.64999997615814209f))  + float3((&lSurf_0)->coatP_0) , _S220, _S233);

                float3 _S406 = float3(dist_0)  * float3(((1.0f - lMetal_0) * (1.0f - lTrans_0) * (1.0f - lFSel_0)))  * lAlb_1 * wi_1;
                if(_S323)
                {

#line 1765
                    lSpec_0 = lSpec_2 + float3(dist_0)  * lkS_0 * liRad_0;

#line 1765
                }
                else
                {

#line 1765
                    lSpec_0 = lSpec_2;

#line 1765
                }

#line 1765
                wi_1 = _S406;

#line 1754
            }
            else
            {

#line 1754
                wi_1 = _S220;

#line 1754
                lSpec_0 = lSpec_2;

#line 1754
            }

#line 1769
            float3 wL_0 = remain_1 * float3(opL_2) ;
            float3 directDiffuse_6 = directDiffuse_1 + wL_0 * lDirect_0;
            float3 indirectDiffuse_5 = indirectDiffuse_3 + wL_0 * wi_1;
            float3 specular_8 = specular_2 + wL_0 * lSpec_0;
            float3 emission_5 = emission_3 + wL_0 * lEmit_0;
            float3 remain_3 = remain_1 * float3((1.0f - opL_2)) ;

            if(!promotedGuide_0)
            {

#line 1776
                if(opL_2 >= 0.34999999403953552f)
                {

#line 1776
                    _S158 = true;

#line 1776
                }
                else
                {

#line 1776
                    _S158 = lVolDens_0 > 0.0f;

#line 1776
                }

#line 1776
            }
            else
            {

#line 1776
                _S158 = false;

#line 1776
            }

#line 1776
            bool promotedGuide_1;

#line 1776
            bool hasTexturedRM_1;

#line 1776
            if(_S158)
            {
                float lDepth_0 = max(curT_0, 0.0f) * - camDir_1.z;
                if(_S381)
                {

#line 1779
                    liRad_0 = normalize(mix(lN_2, lN_0, float3(clamp(lSss_0 * 0.64999997615814209f, 0.0f, 0.75f)) ));

#line 1779
                }
                else
                {

#line 1779
                    liRad_0 = lN_2;

#line 1779
                }
                float3 compAlb_0 = mix(lAlb_1, albedo_2, _S339);
                *((&kernelContext_24)->albedoDepth_0+_S255) = compAlb_0.x;
                *((&kernelContext_24)->albedoDepth_0+_S256) = compAlb_0.y;
                *((&kernelContext_24)->albedoDepth_0+_S257) = compAlb_0.z;
                *((&kernelContext_24)->albedoDepth_0+_S258) = lDepth_0;
                (&kernelContext_24)->texGuideOut_0.write(float4(liRad_0, lDepth_0),_S260);
                uint _S407 = lInstIdx_0 + 1U;

#line 1786
                uint _S408 = lMatIdx_0 + 1U;

#line 1786
                (&kernelContext_24)->texIdsOut_0.write(uint4(_S407, _S408, int(0), int(0)),_S260);
                if(fullGbuf_0)
                {
                    uint _S409 = 3U * pixel_2;

#line 1789
                    *((&kernelContext_24)->normalsOut_0+_S409) = liRad_0.x;
                    *((&kernelContext_24)->normalsOut_0+(_S409 + 1U)) = liRad_0.y;
                    *((&kernelContext_24)->normalsOut_0+(_S409 + 2U)) = liRad_0.z;
                    *((&kernelContext_24)->objectIds_0+pixel_2) = _S407;
                    *((&kernelContext_24)->materialIds_0+pixel_2) = _S408;

#line 1787
                }

#line 1796
                if(lVolDens_0 > 0.0f)
                {

#line 1796
                    sssWrap_0 = lum_0(wL_0 / float3(max(opL_2, 0.0010000000474974513f)) );

#line 1796
                }
                else
                {

#line 1796
                    sssWrap_0 = lum_0(wL_0);

#line 1796
                }

#line 1796
                promotedGuide_1 = true;

#line 1796
                dist_0 = sssWrap_0;

#line 1796
                lcWrap_0 = lRough_0;

#line 1796
                lLift_0 = lMetal_0;

#line 1796
                hasTexturedRM_1 = true;

#line 1776
            }
            else
            {

#line 1776
                promotedGuide_1 = promotedGuide_0;

#line 1776
                dist_0 = giWeight_0;

#line 1776
                lcWrap_0 = packedRough_0;

#line 1776
                lLift_0 = packedMetal_0;

#line 1776
                hasTexturedRM_1 = hasTexturedRM_0;

#line 1776
            }

#line 1776
            bool _S410;

#line 1802
            if(lVolDens_0 > 0.0f)
            {

#line 1802
                _S410 = lOut_0;

#line 1802
            }
            else
            {

#line 1802
                _S410 = false;

#line 1802
            }

#line 1802
            bool _S411;

#line 1802
            if(_S410)
            {

#line 1802
                _S411 = opL_2 < 0.99500000476837158f;

#line 1802
            }
            else
            {

#line 1802
                _S411 = false;

#line 1802
            }

#line 1802
            bool inWater_2;

#line 1802
            if(_S411)
            {

                float3 _S412 = ((_S233 - lVolAbs_0) * _S343 + _S344) * float3(lVolDens_0) ;

#line 1805
                uint sli_0 = 0U;

                for(;;)
                {

#line 1807
                    if(sli_0 < lightCount_0)
                    {
                    }
                    else
                    {

#line 1807
                        liRad_0 = _S220;

#line 1807
                        break;
                    }
                    uint so_1 = sli_0 * 20U;
                    if((&kernelContext_24)->lights_0[so_1] == 1U)
                    {
                        float3 sWi_1 = - normalize(float3((as_type<float>(((&kernelContext_24)->lights_0[so_1 + 5U]))), (as_type<float>(((&kernelContext_24)->lights_0[so_1 + 6U]))), (as_type<float>(((&kernelContext_24)->lights_0[so_1 + 7U])))));
                        float _S413 = sWi_1.y;

#line 1813
                        if(_S413 > 0.0f)
                        {

#line 1813
                            float _S414 = shadowTransmittance_0(lP_0 + lNout_0 * float3(0.0020000000949949026f) , sWi_1, 1.00000001504746622e+30f, &kernelContext_24);

#line 1813
                            liRad_0 = clamp(float3((as_type<float>(((&kernelContext_24)->lights_0[so_1 + 1U]))), (as_type<float>(((&kernelContext_24)->lights_0[so_1 + 2U]))), (as_type<float>(((&kernelContext_24)->lights_0[so_1 + 3U])))) * float3((as_type<float>(((&kernelContext_24)->lights_0[so_1 + 4U]))))  * float3((0.012000000104308128f * _S413 * _S414)) , _S220, float3(0.2800000011920929f) );

#line 1813
                        }
                        else
                        {

#line 1813
                            liRad_0 = _S220;

#line 1813
                        }

#line 1819
                        break;
                    }

#line 1807
                    sli_0 = sli_0 + 1U;

#line 1807
                }

#line 1822
                if(hasEnv_0)
                {

#line 1822
                    float3 _S415 = envRadiance_0(float3(0.0f, 1.0f, 0.0f), &kernelContext_24);

#line 1822
                    ns_0 = _S415;

#line 1822
                }
                else
                {

#line 1822
                    ns_0 = sky_0;

#line 1822
                }

#line 1822
                float3 _S416 = lVolAbs_0 * (_S349 * ns_0 + liRad_0);

#line 1822
                inWater_2 = true;

#line 1822
                liRad_0 = _S416;

#line 1822
                lSpec_1 = _S412;

#line 1802
            }
            else
            {

#line 1802
                inWater_2 = inWater_1;

#line 1802
                liRad_0 = waterBodyColor_0;

#line 1802
                lSpec_1 = waterSigmaA_0;

#line 1802
            }

#line 1824
            if(opL_2 >= 0.99500000476837158f)
            {

#line 1824
                giWeight_0 = dist_0;

#line 1824
                packedRough_0 = lcWrap_0;

#line 1824
                packedMetal_0 = lLift_0;

#line 1824
                hasTexturedRM_0 = hasTexturedRM_1;

#line 1824
                directDiffuse_1 = directDiffuse_6;

#line 1824
                indirectDiffuse_1 = indirectDiffuse_5;

#line 1824
                specular_2 = specular_8;

#line 1824
                emission_3 = emission_5;
                break;
            }

#line 1825
            inWater_0 = inWater_2;

#line 1825
            waterBodyColor_0 = liRad_0;

#line 1825
            promotedGuide_0 = promotedGuide_1;

#line 1825
            waterSigmaA_0 = lSpec_1;

#line 1825
            giWeight_0 = dist_0;

#line 1825
            packedRough_0 = lcWrap_0;

#line 1825
            packedMetal_0 = lLift_0;

#line 1825
            hasTexturedRM_0 = hasTexturedRM_1;

#line 1825
            remain_0 = remain_3;

#line 1825
            indirectDiffuse_1 = indirectDiffuse_5;

#line 1825
            emission_3 = emission_5;

#line 1825
            directDiffuse_1 = directDiffuse_6;

#line 1825
            specular_2 = specular_8;

#line 1503
            uint _S361 = layer_1 + 1U;

#line 1503
            curOrg_0 = _S357;

#line 1503
            layer_1 = _S361;

#line 1503
            visRatio_0 = curT_0;

#line 1503
        }

#line 1453
    }
    else
    {

#line 1453
        giWeight_0 = 1.0f;

#line 1453
        packedRough_0 = rough_1;

#line 1453
        packedMetal_0 = metallic_2;

#line 1453
        hasTexturedRM_0 = _S237;

#line 1453
        emission_3 = emission_2;

#line 1453
    }

#line 1829
    float3 total_0 = directDiffuse_1 + indirectDiffuse_1 + specular_2 + emission_3;
    uint _S417 = 3U * pixel_2;

#line 1830
    *((&kernelContext_24)->beautyOut_0+_S417) = total_0.x;
    *((&kernelContext_24)->beautyOut_0+(_S417 + 1U)) = total_0.y;
    *((&kernelContext_24)->beautyOut_0+(_S417 + 2U)) = total_0.z;
    if(visTotal_1 > 9.99999997475242708e-07f)
    {

#line 1833
        visRatio_0 = clamp(visLit_1 / visTotal_1, 0.0f, 1.0f);

#line 1833
    }
    else
    {

#line 1833
        visRatio_0 = 1.0f;

#line 1833
    }
    (&kernelContext_24)->texDirectOut_0.write(float4(directDiffuse_1, visRatio_0),_S260);
    (&kernelContext_24)->texIndirectOut_0.write(float4(indirectDiffuse_1, giWeight_0),_S260);
    (&kernelContext_24)->texSpecOut_0.write(float4(specular_2, packRoughMetal_0(packedRough_0, packedMetal_0, hasTexturedRM_0)),_S260);
    (&kernelContext_24)->texEmissiveOut_0.write(float4(emission_3, 0.0f),_S260);

    if(writeLightingCompiled_0)
    {
    }
    else
    {

#line 1839
        writeLighting_0 = false;

#line 1839
    }

#line 1839
    if(writeLighting_0)
    {
        uint slotMask_1 = ((&kernelContext_24)->params_0[47U] >> 8U) & 15U;

#line 1841
        thread array<SlotAccum_0, int(4)> _S418 = slots_2;

#line 1841
        thread array<float3, int(8)> _S419 = lightGroups_1;

#line 1841
        writeLightingFull_0(pixel_2, directDiffuse_1, indirectDiffuse_1, specular_2, emission_3, visLit_1, visTotal_1, &_S418, slotMask_1, &_S419, &kernelContext_24);

#line 1839
    }

#line 1844
    return;
}

