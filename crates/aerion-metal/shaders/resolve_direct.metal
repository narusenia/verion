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


#line 258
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

#line 271
    float fy_0 = clamp(acos(clamp(d_0.y, -1.0f, 1.0f)) / 3.1415927410125732f * float(h_2) - 0.5f, 0.0f, float(_S33));

    int _S34 = int(w_2);

#line 273
    int _S35 = int(floor(fx_0)) % _S34;

#line 273
    int _S36 = (_S35 + _S34) % _S34;

#line 273
    uint x0_0 = uint(_S36);
    uint x1_0 = (x0_0 + 1U) % w_2;
    uint _S37 = min(uint(floor(fy_0)), _S33);
    uint _S38 = min(_S37 + 1U, _S33);
    float tx_0 = fract(fx_0);
    float ty_0 = fy_0 - float(_S37);

#line 278
    float3 _S39 = envTexel_0(x0_0, _S37, kernelContext_4);

#line 278
    float3 _S40 = envTexel_0(x1_0, _S37, kernelContext_4);
    float3 _S41 = float3(tx_0) ;

#line 279
    float3 c0_0 = mix(_S39, _S40, _S41);

#line 279
    float3 _S42 = envTexel_0(x0_0, _S38, kernelContext_4);

#line 279
    float3 _S43 = envTexel_0(x1_0, _S38, kernelContext_4);

    return mix(c0_0, mix(_S42, _S43, _S41), float3(ty_0) );
}


#line 569
void writeLightingZero_0(uint pixel_0, float3 emission_0, KernelContext_0 thread* kernelContext_5)
{
    uint lo_0 = 65U * pixel_0;

#line 571
    uint i_2 = 0U;
    for(;;)
    {

#line 572
        if(i_2 < 12U)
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

    *(kernelContext_5->lightingOut_0+(lo_0 + 12U)) = emission_0.x;
    *(kernelContext_5->lightingOut_0+(lo_0 + 13U)) = emission_0.y;
    *(kernelContext_5->lightingOut_0+(lo_0 + 14U)) = emission_0.z;

#line 576
    i_2 = 15U;
    for(;;)
    {

#line 577
        if(i_2 < 65U)
        {
        }
        else
        {

#line 577
            break;
        }

#line 578
        *(kernelContext_5->lightingOut_0+(lo_0 + i_2)) = 0.0f;

#line 577
        i_2 = i_2 + 1U;

#line 577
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


#line 376
void basis_0(float3 n_1, float3 thread* t_2, float3 thread* b_1)
{
    float _S66 = n_1.z;

#line 378
    float s_2;

#line 378
    if(_S66 >= 0.0f)
    {

#line 378
        s_2 = 1.0f;

#line 378
    }
    else
    {

#line 378
        s_2 = -1.0f;

#line 378
    }
    float a_1 = -1.0f / (s_2 + _S66);
    float _S67 = n_1.x;

#line 380
    float _S68 = n_1.y;

#line 380
    float k_0 = _S67 * _S68 * a_1;
    *t_2 = float3(1.0f + s_2 * _S67 * _S67 * a_1, s_2 * k_0, - s_2 * _S67);
    *b_1 = float3(k_0, s_2 + _S68 * _S68 * a_1, - _S68);
    return;
}


#line 365
float fresnelDielectric_0(float cosi_0, float eta_0)
{
    float s2_0 = (1.0f - cosi_0 * cosi_0) / (eta_0 * eta_0);
    if(s2_0 >= 1.0f)
    {

#line 369
        return 1.0f;
    }

#line 370
    float cost_0 = sqrt(max(1.0f - s2_0, 0.0f));
    float _S69 = eta_0 * cost_0;

#line 371
    float rs_0 = (cosi_0 - _S69) / (cosi_0 + _S69);
    float _S70 = eta_0 * cosi_0;

#line 372
    float rp_0 = (_S70 - cost_0) / (_S70 + cost_0);
    return 0.5f * (rs_0 * rs_0 + rp_0 * rp_0);
}


#line 232
float albedoAt_0(uint i_3, KernelContext_0 thread* kernelContext_12)
{

#line 232
    return (as_type<float>((kernelContext_12->lights_0[kernelContext_12->params_0[5U] * 16U + i_3])));
}


#line 399
float sheenAlbedo_0(float cosO_0, float r_4, KernelContext_0 thread* kernelContext_13)
{
    float x_1 = clamp(cosO_0, 0.0f, 1.0f) * 15.0f;
    float y_0 = clamp(r_4, 0.0f, 1.0f) * 15.0f;
    uint _S71 = min(uint(x_1), 14U);
    uint _S72 = min(uint(y_0), 14U);
    float fx_1 = x_1 - float(_S71);
    float fy_1 = y_0 - float(_S72);
    uint o_5 = 1024U + _S72 * 16U + _S71;

#line 407
    float _S73 = albedoAt_0(o_5, kernelContext_13);

#line 407
    float _S74 = albedoAt_0(o_5 + 1U, kernelContext_13);
    float a_2 = mix(_S73, _S74, fx_1);
    uint _S75 = o_5 + 16U;

#line 409
    float _S76 = albedoAt_0(_S75, kernelContext_13);

#line 409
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
    return kernelContext_14->lights_0[kernelContext_14->params_0[5U] * 16U + 5888U + 2U * inst_0];
}



float iesFactor_0(uint po_0, float3 d_2, KernelContext_0 thread* kernelContext_15)
{

    float _S82 = dot(d_2, float3((as_type<float>((kernelContext_15->lights_0[po_0]))), (as_type<float>((kernelContext_15->lights_0[po_0 + 1U]))), (as_type<float>((kernelContext_15->lights_0[po_0 + 2U])))));
    float _S83 = dot(d_2, float3((as_type<float>((kernelContext_15->lights_0[po_0 + 3U]))), (as_type<float>((kernelContext_15->lights_0[po_0 + 4U]))), (as_type<float>((kernelContext_15->lights_0[po_0 + 5U])))));

    float th_0 = degrees_0(acos(clamp(- dot(d_2, float3((as_type<float>((kernelContext_15->lights_0[po_0 + 6U]))), (as_type<float>((kernelContext_15->lights_0[po_0 + 7U]))), (as_type<float>((kernelContext_15->lights_0[po_0 + 8U]))))), -1.0f, 1.0f)));

#line 244
    float ph_0;
    if((abs(_S82) + abs(_S83)) > 1.00000001168609742e-07f)
    {

#line 245
        ph_0 = degrees_0(atan2(_S83, _S82));

#line 245
    }
    else
    {

#line 245
        ph_0 = 0.0f;

#line 245
    }
    if(ph_0 < 0.0f)
    {

#line 246
        ph_0 = ph_0 + 360.0f;

#line 246
    }

    uint _S84 = min(uint(th_0), 179U);
    uint _S85 = min(uint(ph_0), 359U);
    float ft_0 = th_0 - float(_S84);

    uint t_3 = po_0 + 9U;
    uint _S86 = t_3 + _S85 * 181U + _S84;
    uint _S87 = t_3 + (_S85 + 1U) * 181U + _S84;
    return mix(mix((as_type<float>((kernelContext_15->lights_0[_S86]))), (as_type<float>((kernelContext_15->lights_0[_S86 + 1U]))), ft_0), mix((as_type<float>((kernelContext_15->lights_0[_S87]))), (as_type<float>((kernelContext_15->lights_0[_S87 + 1U]))), ft_0), ph_0 - float(_S85));
}


#line 480
float opacityAt_0(uint instIdx_1, uint prim_0, float2 bary_1, KernelContext_0 thread* kernelContext_16)
{
    uint _S88 = instIdx_1 * 16U;

#line 482
    uint mi_0 = kernelContext_16->instances_0[_S88 + 2U] * 36U;
    float op_0 = kernelContext_16->materials_0[mi_0 + 22U];
    uint tex_0 = uint(kernelContext_16->materials_0[mi_0 + 23U]);

#line 484
    bool _S89;
    if(tex_0 > 0U)
    {

#line 485
        _S89 = op_0 > 0.0f;

#line 485
    }
    else
    {

#line 485
        _S89 = false;

#line 485
    }

#line 485
    float op_1;

#line 485
    if(_S89)
    {
        uint tri_0 = kernelContext_16->instances_0[_S88 + 1U] + 3U * prim_0;
        uint vo_0 = kernelContext_16->instances_0[_S88];



        uint _S90 = 2U * (kernelContext_16->indices_0[tri_0] + vo_0);

#line 492
        float2 uv0_0 = float2(kernelContext_16->uvs_0[_S90], kernelContext_16->uvs_0[_S90 + 1U]);
        uint _S91 = 2U * (kernelContext_16->indices_0[tri_0 + 1U] + vo_0);
        uint _S92 = 2U * (kernelContext_16->indices_0[tri_0 + 2U] + vo_0);
        float2 uv_0 = uv0_0 + float2(bary_1.x)  * (float2(kernelContext_16->uvs_0[_S91], kernelContext_16->uvs_0[_S91 + 1U]) - uv0_0) + float2(bary_1.y)  * (float2(kernelContext_16->uvs_0[_S92], kernelContext_16->uvs_0[_S92 + 1U]) - uv0_0);

#line 495
        op_1 = op_0 * (((&kernelContext_16->texHeap_0->textures_0)->data_0[tex_0 - 1U]).sample((kernelContext_16->texHeap_0->linearSampler_0), (uv_0), level((0.0f)))).x;

#line 485
    }
    else
    {

#line 485
        op_1 = op_0;

#line 485
    }

#line 500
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


#line 503 "shaders/aerion/resolve_direct.slang"
float shadowTransmittance_0(float3 o_6, float3 d_3, float tmax_0, KernelContext_0 thread* kernelContext_17)
{

#line 503
    float _S93;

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

#line 515
            bool _S94 = ((&q_1)->next());

#line 515
            if(_S94)
            {
            }
            else
            {

#line 515
                break;
            }

#line 515
        }
        uint _S95 = (_slang_committed_intersection_type_to_uint((&q_1)->get_committed_intersection_type()));

#line 516
        if(_S95 == 1U)
        {

#line 516
            _S93 = 0.0f;

#line 516
        }
        else
        {

#line 516
            _S93 = 1.0f;

#line 516
        }

#line 516
        return _S93;
    }

#line 516
    uint layer_0 = 0U;

#line 516
    float3 _S96 = o_6;

#line 516
    _S93 = tmax_0;

#line 516
    float trans_0 = 1.0f;


    for(;;)
    {

#line 519
        if(layer_0 < 8U)
        {
        }
        else
        {

#line 519
            break;
        }
        thread RayDesc_0 ray_1;
        (&ray_1)->Origin_0 = _S96;
        (&ray_1)->Direction_0 = d_3;
        (&ray_1)->TMin_0 = 0.0f;
        (&ray_1)->TMax_0 = _S93;
        thread raytracing::intersection_query<raytracing::triangle_data, raytracing::instancing> q_2;
        (&q_2)->reset({ (ray_1.Origin_0), (ray_1.Direction_0), (ray_1.TMin_0), (ray_1.TMax_0) }, (kernelContext_17->scene_0), (16U), _slang_ray_flags_to_intersection_params((5U)));
        for(;;)
        {

#line 528
            bool _S97 = ((&q_2)->next());

#line 528
            if(_S97)
            {
            }
            else
            {

#line 528
                break;
            }

#line 528
        }
        uint _S98 = (_slang_committed_intersection_type_to_uint((&q_2)->get_committed_intersection_type()));

#line 529
        if(_S98 != 1U)
        {

#line 530
            return trans_0;
        }

#line 531
        uint _S99 = ((&q_2)->get_committed_instance_id());

#line 531
        uint _S100 = ((&q_2)->get_committed_primitive_id());

#line 531
        float2 _S101 = ((&q_2)->get_committed_triangle_barycentric_coord());

#line 531
        float _S102 = opacityAt_0(_S99, _S100, _S101, kernelContext_17);
        float trans_1 = trans_0 * (1.0f - clamp(_S102, 0.0f, 1.0f));
        if(trans_1 < 0.004999999888241291f)
        {

#line 534
            return 0.0f;
        }

#line 535
        float _S103 = ((&q_2)->get_committed_distance());

#line 535
        float adv_0 = _S103 + 9.9999997473787516e-05f;
        float3 _S104 = _S96 + d_3 * float3(adv_0) ;
        float _S105 = _S93 - adv_0;
        if(_S105 <= 0.0f)
        {

#line 539
            return trans_1;
        }

#line 519
        layer_0 = layer_0 + 1U;

#line 519
        _S96 = _S104;

#line 519
        _S93 = _S105;

#line 519
        trans_0 = trans_1;

#line 519
    }

#line 541
    return 0.0f;
}


#line 350
float DAniso_0(float3 h_5, float ax_0, float ay_0)
{
    float hx_0 = h_5.x / ax_0;
    float hy_0 = h_5.y / ay_0;
    float _S106 = h_5.z;

#line 354
    float d_4 = hx_0 * hx_0 + hy_0 * hy_0 + _S106 * _S106;
    return 1.0f / (3.1415927410125732f * ax_0 * ay_0 * d_4 * d_4);
}


#line 337
float G1Aniso_0(float3 v_7, float ax_1, float ay_1)
{
    float _S107 = max(abs(v_7.z), 9.9999997473787516e-06f);
    float _S108 = v_7.x;

#line 340
    float _S109 = v_7.y;

#line 340
    return 2.0f * _S107 / (_S107 + sqrt(ax_1 * ax_1 * _S108 * _S108 + ay_1 * ay_1 * _S109 * _S109 + _S107 * _S107));
}


#line 358
float3 schlick_0(float3 f0_0, float c_0)
{
    float m_0 = 1.0f - c_0;
    float m2_0 = m_0 * m_0;
    return f0_0 + (float3(1.0f)  - f0_0) * float3((m2_0 * m2_0 * m_0)) ;
}


#line 385
float ggxAlbedo_0(float cosO_1, float alpha_0, KernelContext_0 thread* kernelContext_18)
{
    float x_2 = clamp(cosO_1, 0.0f, 1.0f) * 31.0f;
    float y_1 = clamp(sqrt(alpha_0), 0.0f, 1.0f) * 31.0f;
    uint _S110 = min(uint(x_2), 30U);
    uint _S111 = min(uint(y_1), 30U);
    float fx_2 = x_2 - float(_S110);
    float fy_2 = y_1 - float(_S111);
    uint o_7 = _S111 * 32U + _S110;

#line 393
    float _S112 = albedoAt_0(o_7, kernelContext_18);

#line 393
    float _S113 = albedoAt_0(o_7 + 1U, kernelContext_18);
    float a_3 = mix(_S112, _S113, fx_2);
    uint _S114 = o_7 + 32U;

#line 395
    float _S115 = albedoAt_0(_S114, kernelContext_18);

#line 395
    float _S116 = albedoAt_0(_S114 + 1U, kernelContext_18);
    return mix(a_3, mix(_S115, _S116, fx_2), fy_2);
}


#line 422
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


#line 447
float3 multiscatterFactor_0(const Surface_0 thread* s_4, float cosO_2, KernelContext_0 thread* kernelContext_19)
{
    if(kernelContext_19->params_0[10U] == 0U)
    {

#line 450
        return float3(1.0f) ;
    }

#line 450
    float _S117 = ggxAlbedo_0(cosO_2, sqrt(0.5f * (s_4->alphaX_0 * s_4->alphaX_0 + s_4->alphaY_0 * s_4->alphaY_0)), kernelContext_19);

    float _S118 = max(_S117, 0.10000000149011612f);
    return float3(1.0f)  + s_4->albedo_0 * float3(((1.0f - _S118) / _S118)) ;
}


#line 413
float sheenCore_0(float woz_0, float wiz_0, float hz_0, float alpha_2)
{
    float invA_0 = 1.0f / alpha_2;



    return (2.0f + invA_0) * pow(max(1.0f - hz_0 * hz_0, 1.00000001168609742e-07f), 0.5f * invA_0) / 6.2831854820251465f * (1.0f / (4.0f * max(woz_0 + wiz_0 - woz_0 * wiz_0, 9.9999997473787516e-05f))) * wiz_0;
}


#line 343
float D_0(float hz_1, float alpha_3)
{
    float a2_0 = alpha_3 * alpha_3;
    float d_5 = hz_1 * hz_1 * (a2_0 - 1.0f) + 1.0f;
    return a2_0 / (3.1415927410125732f * d_5 * d_5);
}


#line 330
float G1_0(float cosT_0, float alpha_4)
{
    float a2_1 = alpha_4 * alpha_4;

    return 2.0f * cosT_0 / (cosT_0 + sqrt(a2_1 + (1.0f - a2_1) * (cosT_0 * cosT_0)));
}


#line 441
struct Lobes_0
{
    float3 diffuse_0;
    float3 specular_0;
};


#line 456
Lobes_0 evalLobes_0(const Surface_0 thread* s_5, float3 woL_0, float3 wiL_0, KernelContext_0 thread* kernelContext_20)
{
    float3 hh_0 = normalize(woL_0 + wiL_0);
    float _S119 = max(dot(woL_0, hh_0), 0.0f);
    float _S120 = woL_0.z;

#line 460
    float _S121 = 4.0f * _S120;

#line 460
    float core_0 = DAniso_0(hh_0, s_5->alphaX_0, s_5->alphaY_0) * G1Aniso_0(woL_0, s_5->alphaX_0, s_5->alphaY_0) * G1Aniso_0(wiL_0, s_5->alphaX_0, s_5->alphaY_0) / _S121;

#line 460
    float _S122 = s_5->transmission_0;

    thread Lobes_0 l_1;

#line 462
    float _S123 = s_5->metallic_0;

#line 462
    float3 _S124 = s_5->albedo_0;
    float3 _S125 = float3(s_5->metallic_0)  * schlick_0(s_5->albedo_0, _S119);

#line 463
    float3 _S126 = multiscatterFactor_0(s_5, _S120, kernelContext_20);
    float _S127 = 1.0f - _S123;

#line 464
    float _S128 = 1.0f - _S122;

#line 463
    (&l_1)->specular_0 = _S125 * _S126 * float3(core_0)  + float3((_S127 * (_S122 * fresnelDielectric_0(_S119, s_5->eta_1) + _S128 * fresnelDielectric_0(_S119, s_5->ior_0)) * core_0)) ;

    float _S129 = wiL_0.z;

#line 465
    (&l_1)->diffuse_0 = float3((_S127 * _S128 * (1.0f - s_5->fSel_0)))  * _S124 * float3((_S129 / 3.1415927410125732f)) ;

#line 465
    float _S130 = s_5->sheenP_0;
    if((s_5->sheenP_0) > 0.0f)
    {

#line 466
        float3 _S131 = float3((1.0f - _S130)) ;

        (&l_1)->specular_0 = _S131 * (&l_1)->specular_0 + s_5->sheenColor_0 * float3(sheenCore_0(_S120, _S129, hh_0.z, s_5->sheenAlpha_0)) ;
        (&l_1)->diffuse_0 = (&l_1)->diffuse_0 * _S131;

#line 466
    }

#line 466
    float _S132 = s_5->coat_0;

#line 471
    if((s_5->coat_0) > 0.0f)
    {

#line 471
        float3 _S133 = float3((1.0f - s_5->coatP_0)) ;


        (&l_1)->specular_0 = _S133 * (&l_1)->specular_0 + float3((_S132 * fresnelDielectric_0(_S119, 1.5f) * (D_0(hh_0.z, s_5->coatAlpha_0) * G1_0(_S120, s_5->coatAlpha_0) * G1_0(_S129, s_5->coatAlpha_0) / _S121))) ;
        (&l_1)->diffuse_0 = (&l_1)->diffuse_0 * _S133;

#line 471
    }

#line 477
    return l_1;
}


#line 64
float lum_0(float3 c_1)
{

#line 64
    return dot(c_1, float3(0.2125999927520752f, 0.71520000696182251f, 0.072200000286102295f));
}


#line 544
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

#line 554
    bool _S134;

    if(any(isnan(u_4)))
    {

#line 556
        _S134 = true;

#line 556
    }
    else
    {

#line 556
        _S134 = any(isinf(u_4));

#line 556
    }

#line 556
    if(_S134)
    {

#line 556
        _S134 = true;

#line 556
    }
    else
    {

#line 556
        _S134 = any(isnan(s_7));

#line 556
    }

#line 556
    if(_S134)
    {

#line 556
        _S134 = true;

#line 556
    }
    else
    {

#line 556
        _S134 = any(isinf(s_7));

#line 556
    }

#line 556
    if(_S134)
    {

#line 557
        return;
    }

#line 558
    uint _S135 = min(slot_0, 3U);
    float w_5 = lum_0(u_4);
    float wd_0 = w_5 + lum_0(s_7);
    (&(*slots_0)[_S135])->u_3 = (&(*slots_0)[_S135])->u_3 + u_4;
    (&(*slots_0)[_S135])->w_4 = (&(*slots_0)[_S135])->w_4 + w_5;
    (&(*slots_0)[_S135])->wr_0 = (&(*slots_0)[_S135])->wr_0 + w_5 * r_5;
    (&(*slots_0)[_S135])->s_6 = (&(*slots_0)[_S135])->s_6 + s_7;
    (&(*slots_0)[_S135])->wdWi_0 = (&(*slots_0)[_S135])->wdWi_0 + float3(wd_0)  * wi_0;
    (&(*slots_0)[_S135])->wdLit_0 = (&(*slots_0)[_S135])->wdLit_0 + wd_0 * lit_0;
    return;
}


#line 284
float ignNoise_0(float2 p_3)
{
    return fract(52.982917785644531f * fract(dot(p_3, float2(0.067110560834407806f, 0.0058371499180793762f))));
}

float2 stBlueNoise2_0(uint2 px_1, uint frame_0, uint dim_0)
{
    float f_1 = float(frame_0 & 63U);
    float2 fp_0 = float2(px_1) + float2(f_1 * 5.5882377624511719f, f_1 * 1.6180340051651001f);
    float _S136 = float(dim_0);

    float n_3 = float((frame_0 + dim_0 * 13U) & 4095U);
    return float2(fract(ignNoise_0(fp_0 + float2(_S136 * 17.0f, _S136 * 31.0f)) + n_3 * 0.75487768650054932f), fract(ignNoise_0(fp_0 + float2(_S136 * 43.0f + 11.0f, _S136 * 23.0f + 7.0f)) + n_3 * 0.56984031200408936f));
}


#line 310
uint sampleAlias_0(float device* table_0, uint base_1, uint n_4, float u_5)
{
    float x_3 = u_5 * float(n_4);
    uint _S137 = min(uint(x_3), n_4 - 1U);

    uint _S138 = base_1 + 2U * _S137;

#line 315
    uint _S139;

#line 315
    if((x_3 - float(_S137)) < table_0[_S138])
    {

#line 315
        _S139 = _S137;

#line 315
    }
    else
    {

#line 315
        _S139 = (as_type<uint>((table_0[_S138 + 1U])));

#line 315
    }

#line 315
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


#line 301
float packRoughMetal_0(float rough_0, float metallic_1, bool active_0)
{
    if(!active_0)
    {

#line 304
        return -1.0f;
    }

    return float(uint(clamp(saturate(metallic_1) * 31.0f + 0.5f, 0.0f, 31.0f)) * 64U + uint(clamp(sqrt(saturate(rough_0)) * 63.0f + 0.5f, 0.0f, 63.0f)));
}


#line 581
void writeLightingFull_0(uint pixel_1, float3 directDiffuse_0, float3 indirectDiffuse_0, float3 specular_1, float3 emission_1, float visLit_0, float visTotal_0, const array<SlotAccum_0, int(4)> thread* slots_1, uint slotMask_0, KernelContext_0 thread* kernelContext_23)
{

#line 592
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

#line 609
    uint slot_1 = 0U;
    for(;;)
    {

#line 610
        if(slot_1 < 4U)
        {
        }
        else
        {

#line 610
            break;
        }
        if((slotMask_0 & (1U << slot_1)) == 0U)
        {

#line 613
            slot_1 = slot_1 + 1U;

#line 610
            continue;
        }


        uint o_8 = lo_1 + 17U + 12U * slot_1;

#line 614
        uint _S148 = slot_1;

#line 614
        float3 _S149 = (&(*slots_1)[_S148])->u_3;
        *(kernelContext_23->lightingOut_0+o_8) = (&(*slots_1)[_S148])->u_3.x;
        *(kernelContext_23->lightingOut_0+(o_8 + 1U)) = _S149.y;
        *(kernelContext_23->lightingOut_0+(o_8 + 2U)) = _S149.z;
        *(kernelContext_23->lightingOut_0+(o_8 + 3U)) = (&(*slots_1)[_S148])->w_4;
        *(kernelContext_23->lightingOut_0+(o_8 + 4U)) = (&(*slots_1)[_S148])->wr_0;

#line 619
        float3 _S150 = (&(*slots_1)[_S148])->s_6;
        *(kernelContext_23->lightingOut_0+(o_8 + 5U)) = (&(*slots_1)[_S148])->s_6.x;
        *(kernelContext_23->lightingOut_0+(o_8 + 6U)) = _S150.y;
        *(kernelContext_23->lightingOut_0+(o_8 + 7U)) = _S150.z;

#line 622
        float3 _S151 = (&(*slots_1)[_S148])->wdWi_0;
        *(kernelContext_23->lightingOut_0+(o_8 + 8U)) = (&(*slots_1)[_S148])->wdWi_0.x;
        *(kernelContext_23->lightingOut_0+(o_8 + 9U)) = _S151.y;
        *(kernelContext_23->lightingOut_0+(o_8 + 10U)) = _S151.z;
        *(kernelContext_23->lightingOut_0+(o_8 + 11U)) = (&(*slots_1)[_S148])->wdLit_0;

#line 610
        slot_1 = slot_1 + 1U;

#line 610
    }

#line 628
    return;
}


[[kernel]] void resolve_direct(uint3 tid_0 [[thread_position_in_grid]], uint device* params_1 [[buffer(15)]], texture2d<uint, access::sample> vbuffer_1 [[texture(0)]], float device* envPixels_1 [[buffer(11)]], float device* beautyOut_1 [[buffer(16)]], texture2d<float, access::read_write> texDirectOut_1 [[texture(1)]], texture2d<float, access::read_write> texIndirectOut_1 [[texture(2)]], texture2d<float, access::read_write> texSpecOut_1 [[texture(3)]], texture2d<float, access::read_write> texEmissiveOut_1 [[texture(4)]], float device* lightingOut_1 [[buffer(17)]], texture2d<float, access::read_write> texGuideOut_1 [[texture(5)]], texture2d<uint, access::read_write> texIdsOut_1 [[texture(6)]], float device* normalsOut_1 [[buffer(18)]], float device* albedoDepth_1 [[buffer(19)]], uint device* objectIds_1 [[buffer(20)]], uint device* materialIds_1 [[buffer(21)]], float device* coverage_1 [[buffer(22)]], float device* motionOut_1 [[buffer(23)]], float device* uvSdfOut_1 [[buffer(24)]], float device* tangentOut_1 [[buffer(25)]], uint device* instances_1 [[buffer(5)]], uint device* indices_1 [[buffer(4)]], float device* positions_1 [[buffer(2)]], float device* materials_1 [[buffer(7)]], float device* uvs_1 [[buffer(12)]], float device* vnormals_1 [[buffer(13)]], TexHeap_default_0 constant* texHeap_1 [[buffer(0)]], float device* prevPositions_1 [[buffer(3)]], float device* prevInstances_1 [[buffer(6)]], float device* vfaceSdf_1 [[buffer(14)]], uint device* lights_1 [[buffer(8)]], metal::raytracing::acceleration_structure<metal::raytracing::instancing> scene_1 [[buffer(1)]], float device* emitters_1 [[buffer(9)]], float device* emitCdf_1 [[buffer(10)]])
{

#line 632
    bool isVolWater_0;

#line 632
    bool inWater_0;

#line 632
    bool hasSssVol_0;

#line 632
    bool hasTexturedRM_0;

#line 632
    bool inWater_1;

#line 632
    bool _S152;

#line 632
    bool _S153;

#line 632
    float cWrap_0;

#line 632
    float visLit_1;

#line 632
    float visTotal_1;

#line 632
    float dist_0;

#line 632
    float3 directDiffuse_1;

#line 632
    float3 specular_2;

#line 632
    float3 wi_1;

#line 632
    float3 liRad_0;

#line 632
    bool _S154;

#line 632
    float lcWrap_0;

#line 632
    float lLift_0;

#line 632
    float3 lSpec_0;

#line 632
    float3 lSpec_1;

#line 632
    thread KernelContext_0 kernelContext_24;

#line 632
    (&kernelContext_24)->params_0 = params_1;

#line 632
    (&kernelContext_24)->vbuffer_0 = vbuffer_1;

#line 632
    (&kernelContext_24)->envPixels_0 = envPixels_1;

#line 632
    (&kernelContext_24)->beautyOut_0 = beautyOut_1;

#line 632
    (&kernelContext_24)->texDirectOut_0 = texDirectOut_1;

#line 632
    (&kernelContext_24)->texIndirectOut_0 = texIndirectOut_1;

#line 632
    (&kernelContext_24)->texSpecOut_0 = texSpecOut_1;

#line 632
    (&kernelContext_24)->texEmissiveOut_0 = texEmissiveOut_1;

#line 632
    (&kernelContext_24)->lightingOut_0 = lightingOut_1;

#line 632
    (&kernelContext_24)->texGuideOut_0 = texGuideOut_1;

#line 632
    (&kernelContext_24)->texIdsOut_0 = texIdsOut_1;

#line 632
    (&kernelContext_24)->normalsOut_0 = normalsOut_1;

#line 632
    (&kernelContext_24)->albedoDepth_0 = albedoDepth_1;

#line 632
    (&kernelContext_24)->objectIds_0 = objectIds_1;

#line 632
    (&kernelContext_24)->materialIds_0 = materialIds_1;

#line 632
    (&kernelContext_24)->coverage_0 = coverage_1;

#line 632
    (&kernelContext_24)->motionOut_0 = motionOut_1;

#line 632
    (&kernelContext_24)->uvSdfOut_0 = uvSdfOut_1;

#line 632
    (&kernelContext_24)->tangentOut_0 = tangentOut_1;

#line 632
    (&kernelContext_24)->instances_0 = instances_1;

#line 632
    (&kernelContext_24)->indices_0 = indices_1;

#line 632
    (&kernelContext_24)->positions_0 = positions_1;

#line 632
    (&kernelContext_24)->materials_0 = materials_1;

#line 632
    (&kernelContext_24)->uvs_0 = uvs_1;

#line 632
    (&kernelContext_24)->vnormals_0 = vnormals_1;

#line 632
    (&kernelContext_24)->texHeap_0 = texHeap_1;

#line 632
    (&kernelContext_24)->prevPositions_0 = prevPositions_1;

#line 632
    (&kernelContext_24)->prevInstances_0 = prevInstances_1;

#line 632
    (&kernelContext_24)->vfaceSdf_0 = vfaceSdf_1;

#line 632
    (&kernelContext_24)->lights_0 = lights_1;

#line 632
    (&kernelContext_24)->scene_0 = scene_1;

#line 632
    (&kernelContext_24)->emitters_0 = emitters_1;

#line 632
    (&kernelContext_24)->emitCdf_0 = emitCdf_1;

    uint w_6 = params_1[0U];
    uint h_6 = params_1[1U];
    uint _S155 = tid_0.x;

#line 636
    bool writeLighting_0;

#line 636
    if(_S155 >= w_6)
    {

#line 636
        writeLighting_0 = true;

#line 636
    }
    else
    {

#line 636
        writeLighting_0 = (tid_0.y) >= h_6;

#line 636
    }

#line 636
    if(writeLighting_0)
    {

#line 637
        return;
    }
    uint _S156 = tid_0.y;

#line 639
    uint pixel_2 = _S156 * w_6 + _S155;
    bool skipLighting_0 = ((&kernelContext_24)->params_0[47U] & 1U) != 0U;
    bool needExtra_0 = ((&kernelContext_24)->params_0[47U] & 2U) != 0U;
    if(writeLightingCompiled_0)
    {

#line 642
        writeLighting_0 = !skipLighting_0;

#line 642
    }
    else
    {

#line 642
        writeLighting_0 = false;

#line 642
    }

#line 642
    if(writeLighting_0)
    {

#line 642
        writeLighting_0 = (&kernelContext_24)->params_0[12U] != 0U;

#line 642
    }
    else
    {

#line 642
        writeLighting_0 = false;

#line 642
    }
    uint _S157 = max((&kernelContext_24)->params_0[48U], 1U);
    uint _S158 = max((&kernelContext_24)->params_0[49U], 1U);

#line 644
    float _S159 = pf_0(50U, &kernelContext_24);

#line 644
    float _S160 = pf_0(51U, &kernelContext_24);

#line 644
    float _S161 = pf_0(2U, &kernelContext_24);



    bool isOrtho_1 = ((&kernelContext_24)->params_0[58U] & 1U) != 0U;

#line 648
    float _S162 = pf_0(59U, &kernelContext_24);

#line 648
    float pixelAspect_0;
    if(_S162 > 0.0f)
    {

#line 649
        float _S163 = pf_0(59U, &kernelContext_24);

#line 649
        pixelAspect_0 = _S163;

#line 649
    }
    else
    {

#line 649
        pixelAspect_0 = 1.0f;

#line 649
    }
    float aspect_3 = float(_S157) / float(_S158) * pixelAspect_0;
    bool _S164 = _S157 == w_6;

#line 651
    bool hasEnv_0;

#line 651
    if(_S164)
    {

#line 651
        hasEnv_0 = _S158 == h_6;

#line 651
    }
    else
    {

#line 651
        hasEnv_0 = false;

#line 651
    }

#line 651
    uint2 vbufCoord_0;
    if(hasEnv_0)
    {

#line 652
        vbufCoord_0 = tid_0.xy;

#line 652
    }
    else
    {

#line 654
        uint _S165 = (_S155 * 2U + 1U) * _S157 / (2U * w_6);

#line 654
        uint _S166 = min(_S165, _S157 - 1U);
        uint _S167 = (_S156 * 2U + 1U) * _S158 / (2U * h_6);

#line 655
        vbufCoord_0 = uint2(_S166, min(_S167, _S158 - 1U));

#line 652
    }



    float2 pxNativeRay_0 = float2(float(vbufCoord_0.x) + 0.5f - _S159, float(vbufCoord_0.y) + 0.5f - _S160);
    float2 pxUnjittered_0 = float2(float(_S155) + 0.5f, float(_S156) + 0.5f);
    thread float3 org_2;

#line 658
    thread float3 camDir_1;

#line 658
    float3 _S168 = pixelRay_0(pxNativeRay_0, _S157, _S158, _S161, aspect_3, isOrtho_1, &org_2, &camDir_1, &kernelContext_24);

    bool hasPrev_0 = (&kernelContext_24)->params_0[3U] != 0U;
    if((&kernelContext_24)->params_0[7U] > 0U)
    {

#line 661
        hasEnv_0 = (&kernelContext_24)->params_0[8U] > 0U;

#line 661
    }
    else
    {

#line 661
        hasEnv_0 = false;

#line 661
    }

#line 661
    float _S169 = pf_0(14U, &kernelContext_24);

#line 661
    float _S170 = pf_0(15U, &kernelContext_24);

#line 661
    float _S171 = pf_0(16U, &kernelContext_24);
    float3 sky_0 = float3(_S169, _S170, _S171);

    int3 _S172 = int3(int2(vbufCoord_0), int(0));

#line 664
    uint2 vis_0 = (((&kernelContext_24)->vbuffer_0).read(vec<uint,2>(((_S172)).xy), uint(((_S172)).z)).xy);


    uint _S173 = vis_0.x;

#line 667
    float2 motion_0;

#line 667
    float3 bg_0;

#line 667
    if(_S173 == 4294967295U)
    {
        if(hasPrev_0)
        {

#line 669
            float2 _S174 = projectPrevDir_0(_S168, float(w_6), float(h_6), aspect_3, pxUnjittered_0, &kernelContext_24);

#line 669
            motion_0 = _S174;

#line 669
        }
        else
        {

#line 669
            motion_0 = float2(0.0f) ;

#line 669
        }
        if(!skipLighting_0)
        {
            float3 _S175 = float3(0.0f) ;
            if((&kernelContext_24)->params_0[11U] == 0U)
            {

#line 674
                if(hasEnv_0)
                {

#line 674
                    float3 _S176 = envRadiance_0(_S168, &kernelContext_24);

#line 674
                    bg_0 = _S176;

#line 674
                }
                else
                {

#line 674
                    bg_0 = sky_0;

#line 674
                }

#line 673
            }
            else
            {

#line 673
                bg_0 = _S175;

#line 673
            }

            uint _S177 = 3U * pixel_2;

#line 675
            *((&kernelContext_24)->beautyOut_0+_S177) = bg_0.x;
            *((&kernelContext_24)->beautyOut_0+(_S177 + 1U)) = bg_0.y;
            *((&kernelContext_24)->beautyOut_0+(_S177 + 2U)) = bg_0.z;
            uint2 _S178 = tid_0.xy;

#line 678
            (&kernelContext_24)->texDirectOut_0.write(float4(0.0f, 0.0f, 0.0f, 1.0f),_S178);
            float4 _S179 = float4(0.0f, 0.0f, 0.0f, 0.0f);

#line 679
            (&kernelContext_24)->texIndirectOut_0.write(_S179,_S178);
            (&kernelContext_24)->texSpecOut_0.write(_S179,_S178);
            (&kernelContext_24)->texEmissiveOut_0.write(float4(bg_0, 0.0f),_S178);
            if(writeLightingCompiled_0)
            {
            }
            else
            {

#line 682
                writeLighting_0 = false;

#line 682
            }

#line 682
            if(writeLighting_0)
            {

#line 682
                writeLightingZero_0(pixel_2, bg_0, &kernelContext_24);

#line 682
            }

#line 670
        }

#line 685
        uint2 _S180 = tid_0.xy;

#line 685
        (&kernelContext_24)->texGuideOut_0.write(float4(0.0f, 0.0f, 0.0f, 0.0f),_S180);
        (&kernelContext_24)->texIdsOut_0.write(uint4(0U, 0U, int(0), int(0)),_S180);
        uint _S181 = 3U * pixel_2;

#line 687
        *((&kernelContext_24)->normalsOut_0+_S181) = 0.0f;
        uint _S182 = _S181 + 1U;

#line 688
        *((&kernelContext_24)->normalsOut_0+_S182) = 0.0f;
        uint _S183 = _S181 + 2U;

#line 689
        *((&kernelContext_24)->normalsOut_0+_S183) = 0.0f;
        uint _S184 = 4U * pixel_2;

#line 690
        *((&kernelContext_24)->albedoDepth_0+_S184) = 0.0f;
        *((&kernelContext_24)->albedoDepth_0+(_S184 + 1U)) = 0.0f;
        *((&kernelContext_24)->albedoDepth_0+(_S184 + 2U)) = 0.0f;
        *((&kernelContext_24)->albedoDepth_0+(_S184 + 3U)) = 0.0f;
        *((&kernelContext_24)->objectIds_0+pixel_2) = 0U;
        *((&kernelContext_24)->materialIds_0+pixel_2) = 0U;
        *((&kernelContext_24)->coverage_0+pixel_2) = 0.0f;
        uint _S185 = 2U * pixel_2;

#line 697
        *((&kernelContext_24)->motionOut_0+_S185) = motion_0.x;
        *((&kernelContext_24)->motionOut_0+(_S185 + 1U)) = motion_0.y;
        if(needExtra_0)
        {
            *((&kernelContext_24)->uvSdfOut_0+_S181) = 0.0f;
            *((&kernelContext_24)->uvSdfOut_0+_S182) = 0.0f;
            *((&kernelContext_24)->uvSdfOut_0+_S183) = -1.0f;
            *((&kernelContext_24)->tangentOut_0+_S181) = 0.0f;
            *((&kernelContext_24)->tangentOut_0+_S182) = 0.0f;
            *((&kernelContext_24)->tangentOut_0+_S183) = 0.0f;

#line 699
        }

#line 708
        return;
    }



    uint prim_1 = vis_0.y;
    uint inst_1 = _S173 * 16U;
    if((((&kernelContext_24)->instances_0[inst_1 + 3U] >> 24U) & 32U) != 0U)
    {
        uint _S186 = 3U * pixel_2;

#line 717
        *((&kernelContext_24)->beautyOut_0+_S186) = 0.0f;
        *((&kernelContext_24)->beautyOut_0+(_S186 + 1U)) = 0.0f;
        *((&kernelContext_24)->beautyOut_0+(_S186 + 2U)) = 0.0f;
        *((&kernelContext_24)->coverage_0+pixel_2) = 0.0f;
        *((&kernelContext_24)->objectIds_0+pixel_2) = 0U;
        *((&kernelContext_24)->materialIds_0+pixel_2) = 0U;
        uint2 _S187 = tid_0.xy;

#line 723
        float4 _S188 = float4(0.0f) ;

#line 723
        (&kernelContext_24)->texDirectOut_0.write(_S188,_S187);
        (&kernelContext_24)->texIndirectOut_0.write(_S188,_S187);
        (&kernelContext_24)->texSpecOut_0.write(float4(0.0f, 0.0f, 0.0f, -1.0f),_S187);
        (&kernelContext_24)->texEmissiveOut_0.write(_S188,_S187);
        (&kernelContext_24)->texGuideOut_0.write(_S188,_S187);
        (&kernelContext_24)->texIdsOut_0.write(uint4(0U, 0U, int(0), int(0)),_S187);
        return;
    }
    uint vo_1 = (&kernelContext_24)->instances_0[inst_1];
    uint tri_1 = (&kernelContext_24)->instances_0[inst_1 + 1U] + 3U * prim_1;
    uint matIdx_0 = (&kernelContext_24)->instances_0[inst_1 + 2U];
    uint mi_1 = matIdx_0 * 36U;

    uint i0_0 = (&kernelContext_24)->indices_0[tri_1] + vo_1;
    uint i1_0 = (&kernelContext_24)->indices_0[tri_1 + 1U] + vo_1;
    uint i2_0 = (&kernelContext_24)->indices_0[tri_1 + 2U] + vo_1;

#line 738
    InstXform_0 _S189 = loadInstXform_0(inst_1 + 4U, &kernelContext_24);

#line 738
    float3 _S190 = vertexPos_0(i0_0, &kernelContext_24);

#line 738
    thread InstXform_0 _S191 = _S189;

#line 738
    float3 _S192 = xformPoint_0(&_S191, _S190);

#line 738
    float3 _S193 = vertexPos_0(i1_0, &kernelContext_24);

#line 738
    thread InstXform_0 _S194 = _S189;

#line 738
    float3 _S195 = xformPoint_0(&_S194, _S193);

#line 738
    float3 _S196 = vertexPos_0(i2_0, &kernelContext_24);

#line 738
    thread InstXform_0 _S197 = _S189;

#line 738
    float3 _S198 = xformPoint_0(&_S197, _S196);

#line 744
    float3 e1_1 = _S195 - _S192;
    float3 e2_1 = _S198 - _S192;

    thread float hitT_0;
    thread float2 rawBary_0;
    bool _S199 = intersectTriPlane_0(org_2, _S168, _S192, e1_1, e2_1, &hitT_0, &rawBary_0);
    float2 bary_2 = clampBary_0(rawBary_0);
    float b1_2 = bary_2.x;
    float b2_3 = bary_2.y;
    float b0_0 = 1.0f - b1_2 - b2_3;

#line 753
    float3 _S200 = float3(b0_0) ;

#line 753
    float3 _S201 = float3(b1_2) ;

#line 753
    float3 _S202 = float3(b2_3) ;

    float3 p_5 = _S200 * _S192 + _S201 * _S195 + _S202 * _S198;
    float depth_0 = max(hitT_0, 0.0f) * - camDir_1.z;

    uint texBase_0 = uint((&kernelContext_24)->materials_0[mi_1 + 10U]);
    uint texMR_0 = uint((&kernelContext_24)->materials_0[mi_1 + 11U]);
    uint texEm_0 = uint((&kernelContext_24)->materials_0[mi_1 + 12U]);
    uint texNm_0 = uint((&kernelContext_24)->materials_0[mi_1 + 13U]);
    uint _S203 = mi_1 + 23U;
    uint _S204 = mi_1 + 34U;
    bool hasAnyTex_0 = (((((texBase_0 | texMR_0) | texEm_0) | texNm_0) | uint((&kernelContext_24)->materials_0[_S203])) | uint((&kernelContext_24)->materials_0[_S204])) != 0U;

#line 764
    bool needUv_0;
    if(hasAnyTex_0)
    {

#line 765
        needUv_0 = true;

#line 765
    }
    else
    {

#line 765
        needUv_0 = needExtra_0;

#line 765
    }

#line 765
    if(needUv_0)
    {

#line 765
        needUv_0 = true;

#line 765
    }
    else
    {

#line 765
        needUv_0 = (&kernelContext_24)->materials_0[mi_1 + 32U] > 9.9999997473787516e-05f;

#line 765
    }

    float2 _S205 = float2(0.0f) ;

#line 767
    float2 uv_1;

#line 767
    float2 d1_0;

#line 767
    float2 d2_0;

#line 767
    float2 dUVdx_0;

#line 767
    float2 dUVdy_0;

#line 773
    if(needUv_0)
    {
        uint _S206 = 2U * i0_0;

#line 775
        float2 uv0_1 = float2((&kernelContext_24)->uvs_0[_S206], (&kernelContext_24)->uvs_0[_S206 + 1U]);
        uint _S207 = 2U * i1_0;
        uint _S208 = 2U * i2_0;
        float2 d1_1 = float2((&kernelContext_24)->uvs_0[_S207], (&kernelContext_24)->uvs_0[_S207 + 1U]) - uv0_1;
        float2 d2_1 = float2((&kernelContext_24)->uvs_0[_S208], (&kernelContext_24)->uvs_0[_S208 + 1U]) - uv0_1;
        float2 uv_2 = uv0_1 + float2(b1_2)  * d1_1 + float2(b2_3)  * d2_1;
        if(hasAnyTex_0)
        {

            thread float3 orgX_0;

#line 784
            thread float3 camDirX_0;

#line 784
            float3 _S209 = pixelRay_0(pxNativeRay_0 + float2(1.0f, 0.0f), _S157, _S158, _S161, aspect_3, isOrtho_1, &orgX_0, &camDirX_0, &kernelContext_24);

#line 784
            thread float3 orgY_0;

#line 784
            thread float3 camDirY_0;

#line 784
            float3 _S210 = pixelRay_0(pxNativeRay_0 + float2(0.0f, 1.0f), _S157, _S158, _S161, aspect_3, isOrtho_1, &orgY_0, &camDirY_0, &kernelContext_24);


            thread float tX_0;
            thread float2 baryX_0;
            bool okX_0 = intersectTriPlane_0(orgX_0, _S209, _S192, e1_1, e2_1, &tX_0, &baryX_0);

#line 787
            thread float tY_0;
            thread float2 baryY_0;

            bool okY_0 = intersectTriPlane_0(orgY_0, _S210, _S192, e1_1, e2_1, &tY_0, &baryY_0);
            if(okX_0)
            {

#line 791
                uv_1 = uv0_1 + float2(baryX_0.x)  * d1_1 + float2(baryX_0.y)  * d2_1 - uv_2;

#line 791
            }
            else
            {

#line 791
                uv_1 = _S205;

#line 791
            }
            if(okY_0)
            {

#line 792
                d1_0 = uv0_1 + float2(baryY_0.x)  * d1_1 + float2(baryY_0.y)  * d2_1 - uv_2;

#line 792
            }
            else
            {

#line 792
                d1_0 = _S205;

#line 792
            }

            float lx_0 = length(uv_1);
            if(lx_0 > 0.5f)
            {

#line 795
                uv_1 = uv_1 * float2((0.5f / lx_0)) ;

#line 795
            }
            float ly_0 = length(d1_0);
            if(ly_0 > 0.5f)
            {

#line 797
                d1_0 = d1_0 * float2((0.5f / ly_0)) ;

#line 797
            }

#line 781
        }
        else
        {

#line 781
            uv_1 = _S205;

#line 781
            d1_0 = _S205;

#line 781
        }

#line 770
        float2 _S211 = uv_1;
        float2 _S212 = d1_0;

#line 771
        uv_1 = uv_2;

#line 771
        d1_0 = d1_1;

#line 771
        d2_0 = d2_1;

#line 771
        dUVdx_0 = _S211;

#line 771
        dUVdy_0 = _S212;

    }
    else
    {

#line 773
        uv_1 = _S205;

#line 773
        d1_0 = _S205;

#line 773
        d2_0 = _S205;

#line 773
        dUVdx_0 = _S205;

#line 773
        dUVdy_0 = _S205;

#line 773
    }

#line 803
    float3 ng_1 = normalize(cross(e1_1, e2_1));
    bool outside_0 = (dot(ng_1, _S168)) <= 0.0f;
    if(outside_0)
    {

#line 805
        bg_0 = ng_1;

#line 805
    }
    else
    {

#line 805
        bg_0 = - ng_1;

#line 805
    }

#line 805
    float3 _S213 = vertexNormal_0(i0_0, &kernelContext_24);

#line 805
    float3 _S214 = vertexNormal_0(i1_0, &kernelContext_24);

#line 805
    float3 _S215 = vertexNormal_0(i2_0, &kernelContext_24);

#line 810
    float3 nsObj_0 = _S200 * _S213 + _S201 * _S214 + _S202 * _S215;
    float3 _S216 = float3(0.0f) ;


    bool hasSmoothNormals_0 = (dot(nsObj_0, nsObj_0)) > 9.999999960041972e-13f;

#line 814
    float3 ns_0;

#line 814
    float3 wn0_0;

#line 814
    float3 wn1_0;

#line 814
    float3 wn2_0;
    if(hasSmoothNormals_0)
    {

#line 815
        thread InstXform_0 _S217 = _S189;

#line 815
        NormalXform_0 _S218 = makeNormalXform_0(&_S217);

#line 815
        thread NormalXform_0 _S219 = _S218;

#line 815
        float3 _S220 = xformNormal_0(&_S219, _S213);

#line 815
        thread NormalXform_0 _S221 = _S218;

#line 815
        float3 _S222 = xformNormal_0(&_S221, _S214);

#line 815
        thread NormalXform_0 _S223 = _S218;

#line 815
        float3 _S224 = xformNormal_0(&_S223, _S215);

#line 821
        float3 ns_1 = normalize(_S200 * _S220 + _S201 * _S222 + _S202 * _S224);
        if((dot(ns_1, ng_1)) < 0.0f)
        {

#line 822
            ns_0 = - ns_1;

#line 822
        }
        else
        {

#line 822
            ns_0 = ns_1;

#line 822
        }

#line 822
        wn0_0 = _S220;

#line 822
        wn1_0 = _S222;

#line 822
        wn2_0 = _S224;

#line 815
    }
    else
    {

#line 815
        ns_0 = ng_1;

#line 815
        wn0_0 = _S216;

#line 815
        wn1_0 = _S216;

#line 815
        wn2_0 = _S216;

#line 815
    }

#line 815
    float3 n_6;

#line 825
    if(outside_0)
    {

#line 825
        n_6 = ns_0;

#line 825
    }
    else
    {

#line 825
        n_6 = - ns_0;

#line 825
    }

#line 830
    float3 albedo_1 = float3((&kernelContext_24)->materials_0[mi_1], (&kernelContext_24)->materials_0[mi_1 + 1U], (&kernelContext_24)->materials_0[mi_1 + 2U]);
    float2 _S225 = float2(1.0f) ;
    float3 _S226 = float3(1.0f) ;

#line 832
    float3 albedo_2;
    if(texBase_0 > 0U)
    {

#line 833
        albedo_2 = albedo_1 * (((&(&kernelContext_24)->texHeap_0->textures_0)->data_0[texBase_0 - 1U]).sample(((&kernelContext_24)->texHeap_0->linearSampler_0), (uv_1), gradient2d((dUVdx_0), (dUVdy_0)))).xyz;

#line 833
    }
    else
    {

#line 833
        albedo_2 = albedo_1;

#line 833
    }

#line 839
    bool _S227 = texMR_0 > 0U;

#line 839
    float2 texRM_0;

#line 839
    if(_S227)
    {

#line 839
        texRM_0 = (((&(&kernelContext_24)->texHeap_0->textures_0)->data_0[texMR_0 - 1U]).sample(((&kernelContext_24)->texHeap_0->linearSampler_0), (uv_1), gradient2d((dUVdx_0), (dUVdy_0)))).yz;

#line 839
    }
    else
    {

#line 839
        texRM_0 = _S225;

#line 839
    }

#line 839
    float3 texEmission_0;

#line 845
    if(texEm_0 > 0U)
    {

#line 845
        texEmission_0 = (((&(&kernelContext_24)->texHeap_0->textures_0)->data_0[texEm_0 - 1U]).sample(((&kernelContext_24)->texHeap_0->linearSampler_0), (uv_1), gradient2d((dUVdx_0), (dUVdy_0)))).xyz;

#line 845
    }
    else
    {

#line 845
        texEmission_0 = _S226;

#line 845
    }

#line 845
    float3 gbufNormal_0;

#line 845
    float3 n_7;

#line 851
    if(texNm_0 > 0U)
    {
        float _S228 = d1_0.x;

#line 853
        float _S229 = d2_0.y;

#line 853
        float _S230 = d2_0.x;

#line 853
        float _S231 = d1_0.y;

#line 853
        float det_0 = _S228 * _S229 - _S230 * _S231;

#line 853
        float3 _S232 = float3(det_0) ;
        float3 dPdu_0 = (e1_1 * float3(_S229)  - e2_1 * float3(_S231) ) / _S232;
        float3 dPdv_0 = (e2_1 * float3(_S228)  - e1_1 * float3(_S230) ) / _S232;
        float3 tg_0 = dPdu_0 - ns_0 * float3(dot(ns_0, dPdu_0)) ;
        if((abs(det_0)) > 9.99999968265522539e-21f)
        {

#line 857
            needUv_0 = (dot(tg_0, tg_0)) > 9.99999968265522539e-21f;

#line 857
        }
        else
        {

#line 857
            needUv_0 = false;

#line 857
        }

#line 857
        if(needUv_0)
        {
            float3 tg_1 = normalize(tg_0);
            float3 bt_0 = cross(ns_0, tg_1);
            if((dot(bt_0, dPdv_0)) > 0.0f)
            {

#line 861
                gbufNormal_0 = - bt_0;

#line 861
            }
            else
            {

#line 861
                gbufNormal_0 = bt_0;

#line 861
            }



            float3 nt_0 = (((&(&kernelContext_24)->texHeap_0->textures_0)->data_0[texNm_0 - 1U]).sample(((&kernelContext_24)->texHeap_0->linearSampler_0), (uv_1), gradient2d((dUVdx_0), (dUVdy_0)))).xyz * float3(2.0f)  - float3(1.0f) ;
            uint _S233 = mi_1 + 14U;

#line 866
            float3 ns_2 = normalize(float3((nt_0.x * (&kernelContext_24)->materials_0[_S233]))  * tg_1 + float3((nt_0.y * (&kernelContext_24)->materials_0[_S233]))  * gbufNormal_0 + float3(nt_0.z)  * ns_0);
            if(outside_0)
            {

#line 867
                n_7 = ns_2;

#line 867
            }
            else
            {

#line 867
                n_7 = - ns_2;

#line 867
            }

#line 857
        }
        else
        {

#line 857
            n_7 = n_6;

#line 857
        }

#line 851
    }
    else
    {

#line 851
        n_7 = n_6;

#line 851
    }

#line 872
    float sss_0 = (&kernelContext_24)->materials_0[mi_1 + 24U];

#line 878
    bool _S234 = sss_0 > 0.0010000000474974513f;

#line 878
    float sssWrap_0;

#line 878
    float sssDiffMax_0;

#line 878
    float3 nSss_0;

#line 878
    float3 sssRadNorm_0;

#line 878
    if(_S234)
    {

        float3 aSss_0 = clamp(albedo_2, float3(0.0010000000474974513f) , float3(0.99900001287460327f) );


        float3 sssDiffLen_0 = float3((&kernelContext_24)->materials_0[mi_1 + 25U], (&kernelContext_24)->materials_0[mi_1 + 26U], (&kernelContext_24)->materials_0[mi_1 + 27U]) * rsqrt(max(_S226 - (float3(1.0f)  - exp(aSss_0 * (float3(-5.094059944152832f)  + aSss_0 * (float3(2.6118800640106201f)  - aSss_0 * float3(4.3180499076843262f) )))), float3(0.014999999664723873f) )) * float3(1.1499999761581421f) ;
        float _S235 = max(sssDiffLen_0.x, max(sssDiffLen_0.y, sssDiffLen_0.z));
        float sssSoft_0 = clamp(sss_0 * (0.18000000715255737f + _S235 * 0.64999997615814209f), 0.0f, 0.5f);
        float3 _S236 = normalize(mix(n_7, n_6, float3(sssSoft_0) ));
        if(sssSoft_0 > 0.0099999997764825821f)
        {

#line 888
            gbufNormal_0 = normalize(mix(n_7, n_6, float3((sssSoft_0 * 0.55000001192092896f)) ));

#line 888
        }
        else
        {

#line 888
            gbufNormal_0 = n_7;

#line 888
        }



        float _S237 = clamp(sss_0 * (0.2199999988079071f + 0.55000001192092896f * _S235), 0.0f, 0.55000001192092896f);
        if(_S235 > 9.9999997473787516e-06f)
        {

#line 893
            ns_0 = sssDiffLen_0 / float3(_S235) ;

#line 893
        }
        else
        {

#line 893
            ns_0 = _S226;

#line 893
        }

#line 893
        nSss_0 = _S236;

#line 893
        sssWrap_0 = _S237;

#line 893
        sssDiffMax_0 = _S235;

#line 893
        sssRadNorm_0 = ns_0;

#line 878
    }
    else
    {

#line 878
        gbufNormal_0 = n_7;

#line 878
        nSss_0 = n_7;

#line 878
        sssWrap_0 = 0.0f;

#line 878
        sssDiffMax_0 = 0.0f;

#line 878
        sssRadNorm_0 = _S226;

#line 878
    }

#line 895
    float3 volAbs_0 = float3((&kernelContext_24)->materials_0[mi_1 + 28U], (&kernelContext_24)->materials_0[mi_1 + 29U], (&kernelContext_24)->materials_0[mi_1 + 30U]);
    float volDensity_0 = (&kernelContext_24)->materials_0[mi_1 + 31U];

    float primOp_0 = (&kernelContext_24)->materials_0[mi_1 + 22U];
    uint texOp_0 = uint((&kernelContext_24)->materials_0[_S203]);
    if(texOp_0 > 0U)
    {

#line 900
        needUv_0 = primOp_0 > 0.0f;

#line 900
    }
    else
    {

#line 900
        needUv_0 = false;

#line 900
    }

#line 900
    float primOp_1;

#line 900
    if(needUv_0)
    {

#line 900
        primOp_1 = primOp_0 * (((&(&kernelContext_24)->texHeap_0->textures_0)->data_0[texOp_0 - 1U]).sample(((&kernelContext_24)->texHeap_0->linearSampler_0), (uv_1), gradient2d((dUVdx_0), (dUVdy_0)))).x;

#line 900
    }
    else
    {

#line 900
        primOp_1 = primOp_0;

#line 900
    }

#line 906
    float primOp_2 = clamp(primOp_1, 0.0f, 1.0f);

    float3 wo_0 = - _S168;
    float woN_0 = dot(n_7, wo_0);
    if(woN_0 < 0.05000000074505806f)
    {

#line 910
        n_7 = normalize(n_7 + wo_0 * float3((0.05000000074505806f - woN_0)) );

#line 910
    }

#line 915
    if(hasPrev_0)
    {

#line 915
        float3 _S238 = prevVertexPos_0(i0_0, &kernelContext_24);

        float3 _S239 = _S200 * _S238;

#line 917
        float3 _S240 = prevVertexPos_0(i1_0, &kernelContext_24);

#line 917
        float3 _S241 = _S239 + _S201 * _S240;

#line 917
        float3 _S242 = prevVertexPos_0(i2_0, &kernelContext_24);

#line 917
        float3 _S243 = prevTransformPoint_0(_S173, _S241 + _S202 * _S242, &kernelContext_24);

#line 917
        float2 _S244 = projectPrevPoint_0(_S243, float(w_6), float(h_6), aspect_3, pxUnjittered_0, &kernelContext_24);

#line 917
        motion_0 = _S244;

#line 915
    }
    else
    {

#line 915
        motion_0 = _S205;

#line 915
    }

#line 915
    bool fullGbuf_0;

#line 925
    if(_S164)
    {

#line 925
        fullGbuf_0 = _S158 == h_6;

#line 925
    }
    else
    {

#line 925
        fullGbuf_0 = false;

#line 925
    }
    uint _S245 = 4U * pixel_2;

#line 926
    *((&kernelContext_24)->albedoDepth_0+_S245) = albedo_2.x;
    uint _S246 = _S245 + 1U;

#line 927
    *((&kernelContext_24)->albedoDepth_0+_S246) = albedo_2.y;
    uint _S247 = _S245 + 2U;

#line 928
    *((&kernelContext_24)->albedoDepth_0+_S247) = albedo_2.z;
    uint _S248 = _S245 + 3U;

#line 929
    *((&kernelContext_24)->albedoDepth_0+_S248) = depth_0;
    uint _S249 = 2U * pixel_2;

#line 930
    *((&kernelContext_24)->motionOut_0+_S249) = motion_0.x;
    *((&kernelContext_24)->motionOut_0+(_S249 + 1U)) = motion_0.y;
    uint2 _S250 = tid_0.xy;

#line 932
    (&kernelContext_24)->texGuideOut_0.write(float4(gbufNormal_0, depth_0),_S250);
    uint _S251 = _S173 + 1U;

#line 933
    uint _S252 = matIdx_0 + 1U;

#line 933
    (&kernelContext_24)->texIdsOut_0.write(uint4(_S251, _S252, int(0), int(0)),_S250);

#line 933
    float eta_2;

#line 933
    float3 directDiffuse_2;

#line 933
    float3 specular_3;
    if(fullGbuf_0)
    {
        uint _S253 = 3U * pixel_2;

#line 936
        *((&kernelContext_24)->normalsOut_0+_S253) = gbufNormal_0.x;
        uint _S254 = _S253 + 1U;

#line 937
        float _S255 = gbufNormal_0.y;

#line 937
        *((&kernelContext_24)->normalsOut_0+_S254) = _S255;
        uint _S256 = _S253 + 2U;

#line 938
        *((&kernelContext_24)->normalsOut_0+_S256) = gbufNormal_0.z;
        *((&kernelContext_24)->objectIds_0+pixel_2) = _S251;
        *((&kernelContext_24)->materialIds_0+pixel_2) = _S252;
        *((&kernelContext_24)->coverage_0+pixel_2) = 1.0f;
        if(needExtra_0)
        {

            float s0_0 = (&kernelContext_24)->vfaceSdf_0[i0_0];
            float s1_0 = (&kernelContext_24)->vfaceSdf_0[i1_0];
            float s2_1 = (&kernelContext_24)->vfaceSdf_0[i2_0];
            if(s0_0 >= 0.0f)
            {

#line 948
                needUv_0 = s1_0 >= 0.0f;

#line 948
            }
            else
            {

#line 948
                needUv_0 = false;

#line 948
            }

#line 948
            if(needUv_0)
            {

#line 948
                needUv_0 = s2_1 >= 0.0f;

#line 948
            }
            else
            {

#line 948
                needUv_0 = false;

#line 948
            }

#line 948
            if(needUv_0)
            {

#line 948
                eta_2 = b0_0 * s0_0 + b1_2 * s1_0 + b2_3 * s2_1;

#line 948
            }
            else
            {

#line 948
                eta_2 = -1.0f;

#line 948
            }


            float _S257 = d1_0.x;

#line 951
            float _S258 = d2_0.x;

#line 951
            float detT_0 = _S257 * d2_0.y - d1_0.y * _S258;

            if((abs(detT_0)) > 9.999999960041972e-13f)
            {

#line 953
                directDiffuse_2 = (float3(_S257)  * e2_1 - float3(_S258)  * e1_1) / float3(detT_0) ;

#line 953
            }
            else
            {

#line 953
                directDiffuse_2 = _S216;

#line 953
            }

            float3 tCand_0 = directDiffuse_2 - gbufNormal_0 * float3(dot(directDiffuse_2, gbufNormal_0)) ;
            if((dot(tCand_0, tCand_0)) <= 9.999999960041972e-13f)
            {
                if((abs(_S255)) < 0.89999997615814209f)
                {

#line 958
                    specular_3 = float3(0.0f, 1.0f, 0.0f);

#line 958
                }
                else
                {

#line 958
                    specular_3 = float3(1.0f, 0.0f, 0.0f);

#line 958
                }

#line 958
                directDiffuse_2 = specular_3 - gbufNormal_0 * float3(dot(specular_3, gbufNormal_0)) ;

#line 956
            }
            else
            {

#line 956
                directDiffuse_2 = tCand_0;

#line 956
            }

#line 961
            float3 strandTangent_0 = normalize(directDiffuse_2);

            *((&kernelContext_24)->uvSdfOut_0+_S253) = uv_1.x;
            *((&kernelContext_24)->uvSdfOut_0+_S254) = uv_1.y;
            *((&kernelContext_24)->uvSdfOut_0+_S256) = eta_2;
            *((&kernelContext_24)->tangentOut_0+_S253) = strandTangent_0.x;
            *((&kernelContext_24)->tangentOut_0+_S254) = strandTangent_0.y;
            *((&kernelContext_24)->tangentOut_0+_S256) = strandTangent_0.z;

#line 942
        }

#line 934
    }

#line 972
    if(skipLighting_0)
    {

#line 973
        return;
    }

    float3 emission_2 = float3((&kernelContext_24)->materials_0[mi_1 + 3U], (&kernelContext_24)->materials_0[mi_1 + 4U], (&kernelContext_24)->materials_0[mi_1 + 5U]) * texEmission_0;
    float metallic_2 = (&kernelContext_24)->materials_0[mi_1 + 6U] * texRM_0.y;
    float rough_1 = (&kernelContext_24)->materials_0[mi_1 + 7U] * texRM_0.x;
    float transmission_1 = (&kernelContext_24)->materials_0[mi_1 + 8U];
    float ior_1 = (&kernelContext_24)->materials_0[mi_1 + 9U];
    float _S259 = max(rough_1 * rough_1, 0.0010000000474974513f);
    if(outside_0)
    {

#line 982
        eta_2 = ior_1;

#line 982
    }
    else
    {

#line 982
        eta_2 = 1.0f / ior_1;

#line 982
    }

    thread float3 T_0;

#line 984
    thread float3 B_0;
    float aniso_0 = clamp((&kernelContext_24)->materials_0[mi_1 + 32U], 0.0f, 1.0f);

#line 985
    float alphaX_1;

#line 985
    float2 ldUVdx_0;


    if(aniso_0 > 9.9999997473787516e-05f)
    {
        float _S260 = d2_0.y;

#line 990
        float _S261 = d1_0.y;

#line 990
        float detA_0 = d1_0.x * _S260 - d2_0.x * _S261;
        if((abs(detA_0)) > 9.99999968265522539e-21f)
        {

#line 991
            directDiffuse_2 = (e1_1 * float3(_S260)  - e2_1 * float3(_S261) ) / float3(detA_0) ;

#line 991
        }
        else
        {

#line 991
            directDiffuse_2 = _S216;

#line 991
        }
        float3 tgA_0 = directDiffuse_2 - n_7 * float3(dot(n_7, directDiffuse_2)) ;
        if((dot(tgA_0, tgA_0)) > 9.999999960041972e-13f)
        {
            float3 _S262 = normalize(tgA_0);

#line 995
            T_0 = _S262;
            B_0 = cross(n_7, _S262);

#line 993
        }
        else
        {

#line 1000
            basis_0(n_7, &T_0, &B_0);

#line 993
        }

#line 1002
        float anisoRot_0 = (&kernelContext_24)->materials_0[mi_1 + 33U];
        float cs_0 = cos(anisoRot_0);
        float sn_0 = sin(anisoRot_0);
        float2 _S263 = float2(cs_0, sn_0);
        uint texAniso_0 = uint((&kernelContext_24)->materials_0[_S204]);
        if(texAniso_0 > 0U)
        {


            float3 aTex_0 = (((&(&kernelContext_24)->texHeap_0->textures_0)->data_0[texAniso_0 - 1U]).sample(((&kernelContext_24)->texHeap_0->linearSampler_0), (uv_1), gradient2d((dUVdx_0), (dUVdy_0)))).xyz;
            float2 mapDir_0 = aTex_0.xy * float2(2.0f)  - float2(1.0f) ;
            float mLen_0 = length(mapDir_0);
            if(mLen_0 > 9.9999997473787516e-05f)
            {
                float2 mapDir_1 = mapDir_0 / float2(mLen_0) ;
                float _S264 = mapDir_1.x;

#line 1017
                float _S265 = mapDir_1.y;

#line 1017
                ldUVdx_0 = float2(cs_0 * _S264 - sn_0 * _S265, sn_0 * _S264 + cs_0 * _S265);

#line 1014
            }
            else
            {

#line 1014
                ldUVdx_0 = _S263;

#line 1014
            }

#line 1014
            alphaX_1 = clamp(aniso_0 * aTex_0.z, 0.0f, 1.0f);

#line 1007
        }
        else
        {

#line 1007
            ldUVdx_0 = _S263;

#line 1007
            alphaX_1 = aniso_0;

#line 1007
        }

#line 1021
        float3 _S266 = normalize(float3(ldUVdx_0.x)  * T_0 + float3(ldUVdx_0.y)  * B_0);

#line 1021
        T_0 = _S266;
        B_0 = cross(n_7, _S266);

#line 1022
        alphaX_1 = max(mix(_S259, 1.0f, alphaX_1 * alphaX_1), 0.0010000000474974513f);

#line 988
    }
    else
    {

#line 1028
        basis_0(n_7, &T_0, &B_0);

#line 1028
        alphaX_1 = _S259;

#line 988
    }

#line 1030
    float _S267 = max(dot(wo_0, n_7), 9.9999997473787516e-05f);

#line 1030
    float3 woL_1 = float3(dot(wo_0, T_0), dot(wo_0, B_0), _S267);
    float fSel_1 = fresnelDielectric_0(_S267, ior_1);

    thread Surface_0 surf_0;
    (&surf_0)->albedo_0 = albedo_2;
    (&surf_0)->metallic_0 = metallic_2;
    (&surf_0)->alpha_1 = _S259;
    (&surf_0)->alphaX_0 = alphaX_1;
    (&surf_0)->alphaY_0 = _S259;
    (&surf_0)->transmission_0 = transmission_1;
    (&surf_0)->ior_0 = ior_1;
    (&surf_0)->eta_1 = eta_2;
    (&surf_0)->fSel_0 = fSel_1;
    if(outside_0)
    {

#line 1043
        pixelAspect_0 = (&kernelContext_24)->materials_0[mi_1 + 15U];

#line 1043
    }
    else
    {

#line 1043
        pixelAspect_0 = 0.0f;

#line 1043
    }

#line 1043
    (&surf_0)->coat_0 = pixelAspect_0;
    uint _S268 = mi_1 + 16U;

#line 1044
    (&surf_0)->coatAlpha_0 = max((&kernelContext_24)->materials_0[_S268] * (&kernelContext_24)->materials_0[_S268], 0.0010000000474974513f);
    (&surf_0)->coatP_0 = pixelAspect_0 * fresnelDielectric_0(_S267, 1.5f);
    if(outside_0)
    {

#line 1046
        ns_0 = float3((&kernelContext_24)->materials_0[mi_1 + 18U], (&kernelContext_24)->materials_0[mi_1 + 19U], (&kernelContext_24)->materials_0[mi_1 + 20U]);

#line 1046
    }
    else
    {

#line 1046
        ns_0 = _S216;

#line 1046
    }

#line 1046
    (&surf_0)->sheenColor_0 = ns_0;
    float _S269 = max(ns_0.x, max(ns_0.y, ns_0.z));
    float _S270 = max((&kernelContext_24)->materials_0[mi_1 + 17U], 0.070000000298023224f);
    (&surf_0)->sheenAlpha_0 = _S270 * _S270;
    if(_S269 > 0.0f)
    {

#line 1050
        float _S271 = sheenAlbedo_0(_S267, _S270, &kernelContext_24);

#line 1050
        pixelAspect_0 = _S269 * _S271;

#line 1050
    }
    else
    {

#line 1050
        pixelAspect_0 = 0.0f;

#line 1050
    }

#line 1050
    (&surf_0)->sheenP_0 = pixelAspect_0;

#line 1057
    thread array<SlotAccum_0, int(4)> slots_2;

#line 1057
    uint li_0;
    if(writeLightingCompiled_0)
    {

#line 1058
        li_0 = 0U;

        for(;;)
        {

#line 1060
            if(li_0 < 4U)
            {
            }
            else
            {

#line 1060
                break;
            }

#line 1060
            uint _S272 = li_0;

            (&slots_2[_S272])->u_3 = _S216;
            (&slots_2[_S272])->w_4 = 0.0f;
            (&slots_2[_S272])->wr_0 = 0.0f;
            (&slots_2[_S272])->s_6 = _S216;
            (&slots_2[_S272])->wdWi_0 = _S216;
            (&slots_2[_S272])->wdLit_0 = 0.0f;

#line 1060
            li_0 = li_0 + 1U;

#line 1060
        }

#line 1058
    }

#line 1072
    if(hasSmoothNormals_0)
    {

#line 1072
        ns_0 = shadingPointOffset_0(p_5, _S192, _S195, _S198, wn0_0, wn1_0, wn2_0, b1_2, b2_3, bg_0);

#line 1072
    }
    else
    {

#line 1072
        ns_0 = p_5;

#line 1072
    }

#line 1072
    float3 _S273 = float3(9.9999997473787516e-05f) ;
    float3 _S274 = ns_0 + bg_0 * _S273;

#line 1073
    uint _S275 = recvMask_0(_S173, &kernelContext_24);



    uint _S276 = (&kernelContext_24)->params_0[5U];

#line 1077
    li_0 = 0U;

#line 1077
    directDiffuse_2 = _S216;

#line 1077
    specular_3 = _S216;

#line 1077
    float visTotal_2 = 0.0f;

#line 1077
    float visLit_2 = 0.0f;
    for(;;)
    {

#line 1078
        if(li_0 < _S276)
        {
        }
        else
        {

#line 1078
            break;
        }
        uint o_9 = li_0 * 16U;
        uint kind_0 = (&kernelContext_24)->lights_0[o_9];
        bool virt_0 = kind_0 == 3U;
        if(virt_0)
        {

#line 1083
            needUv_0 = !writeLighting_0;

#line 1083
        }
        else
        {

#line 1083
            needUv_0 = false;

#line 1083
        }

#line 1083
        if(needUv_0)
        {

#line 1084
            li_0 = li_0 + 1U;

#line 1078
            continue;
        }

#line 1085
        if(((&kernelContext_24)->lights_0[o_9 + 14U] & _S275) == 0U)
        {

#line 1086
            li_0 = li_0 + 1U;

#line 1078
            continue;
        }

#line 1088
        float3 col_0 = float3((as_type<float>(((&kernelContext_24)->lights_0[o_9 + 1U]))), (as_type<float>(((&kernelContext_24)->lights_0[o_9 + 2U]))), (as_type<float>(((&kernelContext_24)->lights_0[o_9 + 3U])))) * float3((as_type<float>(((&kernelContext_24)->lights_0[o_9 + 4U])))) ;
        float3 vec_0 = float3((as_type<float>(((&kernelContext_24)->lights_0[o_9 + 5U]))), (as_type<float>(((&kernelContext_24)->lights_0[o_9 + 6U]))), (as_type<float>(((&kernelContext_24)->lights_0[o_9 + 7U]))));



        if(kind_0 == 1U)
        {

#line 1093
            isVolWater_0 = true;

#line 1093
        }
        else
        {

#line 1093
            isVolWater_0 = virt_0;

#line 1093
        }

#line 1093
        if(isVolWater_0)
        {

#line 1093
            wi_1 = - normalize(vec_0);

#line 1093
            dist_0 = 1.00000001504746622e+30f;

#line 1093
            liRad_0 = col_0;

#line 1093
        }
        else
        {

#line 1101
            float3 toL_0 = vec_0 - p_5;
            float _S277 = max(dot(toL_0, toL_0), 9.99999993922529029e-09f);
            float dist_1 = sqrt(_S277);
            float3 wi_2 = toL_0 / float3(dist_1) ;
            float3 liRad_1 = col_0 / float3(_S277) ;
            uint _S278 = o_9 + 15U;

#line 1106
            if((&kernelContext_24)->lights_0[_S278] != 0U)
            {

#line 1106
                float _S279 = iesFactor_0((&kernelContext_24)->lights_0[_S278] - 1U, - wi_2, &kernelContext_24);

#line 1106
                liRad_0 = liRad_1 * float3(_S279) ;

#line 1106
            }
            else
            {

#line 1106
                liRad_0 = liRad_1;

#line 1106
            }

            if(kind_0 == 2U)
            {

                float att_0 = saturate(dot(float3((as_type<float>(((&kernelContext_24)->lights_0[o_9 + 8U]))), (as_type<float>(((&kernelContext_24)->lights_0[o_9 + 9U]))), (as_type<float>(((&kernelContext_24)->lights_0[o_9 + 10U])))), - wi_2) * (as_type<float>(((&kernelContext_24)->lights_0[o_9 + 11U]))) + (as_type<float>(((&kernelContext_24)->lights_0[o_9 + 12U]))));

#line 1111
                wi_1 = liRad_0 * float3((att_0 * att_0)) ;

#line 1108
            }
            else
            {

#line 1108
                wi_1 = liRad_0;

#line 1108
            }

#line 1092
            float3 _S280 = wi_1;

#line 1092
            wi_1 = wi_2;

#line 1092
            dist_0 = dist_1;

#line 1092
            liRad_0 = _S280;
        }

#line 1115
        float c_2 = dot(n_7, wi_1);
        float cSssRaw_0 = dot(nSss_0, wi_1);
        if(_S234)
        {

#line 1117
            cWrap_0 = max(0.0f, (cSssRaw_0 + sssWrap_0) / ((1.0f + sssWrap_0) * (1.0f + 0.5f * sssWrap_0)));

#line 1117
        }
        else
        {

#line 1117
            cWrap_0 = max(c_2, 0.0f);

#line 1117
        }
        if(_S234)
        {

#line 1118
            inWater_0 = sssDiffMax_0 > 9.9999997473787516e-05f;

#line 1118
        }
        else
        {

#line 1118
            inWater_0 = false;

#line 1118
        }

#line 1118
        if(inWater_0)
        {

#line 1118
            hasSssVol_0 = outside_0;

#line 1118
        }
        else
        {

#line 1118
            hasSssVol_0 = false;

#line 1118
        }
        float3 kD_0 = (&surf_0)->albedo_0 * float3(((1.0f - (&surf_0)->metallic_0) * (1.0f - (&surf_0)->transmission_0) * (1.0f - (&surf_0)->fSel_0) * (1.0f - (&surf_0)->coatP_0) / 3.1415927410125732f)) ;
        bool _S281 = c_2 > 0.0f;

#line 1120
        if(_S281)
        {

#line 1120
            hasTexturedRM_0 = true;

#line 1120
        }
        else
        {

#line 1120
            if(hasSssVol_0)
            {

#line 1120
                hasTexturedRM_0 = cWrap_0 > 0.0f;

#line 1120
            }
            else
            {

#line 1120
                hasTexturedRM_0 = false;

#line 1120
            }

#line 1120
        }

#line 1120
        if(hasTexturedRM_0)
        {

#line 1120
            float _S282 = shadowTransmittance_0(_S274, wi_1, dist_0 * 0.99900001287460327f, &kernelContext_24);


            thread Lobes_0 l_2;
            (&l_2)->diffuse_0 = _S216;
            (&l_2)->specular_0 = _S216;
            if(_S281)
            {
                float3 wiL_1 = float3(dot(wi_1, T_0), dot(wi_1, B_0), c_2);

#line 1128
                thread Surface_0 _S283 = surf_0;

#line 1128
                Lobes_0 _S284 = evalLobes_0(&_S283, woL_1, wiL_1, &kernelContext_24);
                l_2 = _S284;

#line 1126
            }

#line 1131
            if(hasSssVol_0)
            {

#line 1131
                inWater_1 = cWrap_0 > 0.0f;

#line 1131
            }
            else
            {

#line 1131
                inWater_1 = false;

#line 1131
            }

#line 1131
            if(inWater_1)
            {

                (&l_2)->diffuse_0 = mix((&l_2)->diffuse_0, kD_0 * float3(cWrap_0)  * mix(_S226, float3(0.72000002861022949f)  + float3(0.2800000011920929f)  * sssRadNorm_0, float3((sss_0 * (1.0f - saturate(cSssRaw_0)))) ), float3(sss_0) );

#line 1131
            }

#line 1136
            float3 cd_0 = (&l_2)->diffuse_0 * liRad_0;
            float3 cs_1 = (&l_2)->specular_0 * liRad_0;
            if(!virt_0)
            {

#line 1138
                float3 _S285 = float3(_S282) ;


                float3 specular_4 = specular_3 + cs_1 * _S285;

#line 1141
                directDiffuse_1 = directDiffuse_2 + cd_0 * _S285;

#line 1141
                specular_2 = specular_4;

#line 1138
            }
            else
            {

#line 1138
                directDiffuse_1 = directDiffuse_2;

#line 1138
                specular_2 = specular_3;

#line 1138
            }

#line 1143
            if(writeLightingCompiled_0)
            {

#line 1143
                _S152 = writeLighting_0;

#line 1143
            }
            else
            {

#line 1143
                _S152 = false;

#line 1143
            }

#line 1143
            if(_S152)
            {

#line 1143
                _S153 = _S281;

#line 1143
            }
            else
            {

#line 1143
                _S153 = false;

#line 1143
            }

#line 1143
            if(_S153)
            {
                if(virt_0)
                {

#line 1145
                    visLit_1 = 0.0f;

#line 1145
                }
                else
                {

#line 1145
                    visLit_1 = lum_0(cd_0 + cs_1);

#line 1145
                }
                float visTotal_3 = visTotal_2 + visLit_1;
                float visLit_3 = visLit_2 + _S282 * visLit_1;

#line 1147
                float3 _S286 = float3(c_2) ;
                accumSlot_0(&slots_2, (&kernelContext_24)->lights_0[o_9 + 13U], cd_0 / _S286, cs_1 / _S286, wi_1, _S282, _S282 * c_2);

#line 1148
                visTotal_1 = visTotal_3;

#line 1148
                visLit_1 = visLit_3;

#line 1143
            }
            else
            {

#line 1143
                visTotal_1 = visTotal_2;

#line 1143
                visLit_1 = visLit_2;

#line 1143
            }

#line 1120
        }
        else
        {

#line 1120
            directDiffuse_1 = directDiffuse_2;

#line 1120
            specular_2 = specular_3;

#line 1120
            visTotal_1 = visTotal_2;

#line 1120
            visLit_1 = visLit_2;

#line 1120
        }

#line 1120
        directDiffuse_2 = directDiffuse_1;

#line 1120
        specular_3 = specular_2;

#line 1120
        visTotal_2 = visTotal_1;

#line 1120
        visLit_2 = visLit_1;

#line 1078
        li_0 = li_0 + 1U;

#line 1078
    }

#line 1154
    uint emitterCount_0 = (&kernelContext_24)->params_0[6U];

#line 1154
    float visRatio_0;

#line 1154
    float3 curOrg_0;

#line 1154
    float3 waterBodyColor_0;

#line 1154
    uint layer_1;

#line 1154
    uint sli_0;
    if(emitterCount_0 > 0U)
    {

        if(emitterCount_0 <= 8U)
        {

#line 1158
            needUv_0 = emitterCount_0 <= (max((&kernelContext_24)->params_0[45U], 1U));

#line 1158
        }
        else
        {

#line 1158
            needUv_0 = false;

#line 1158
        }

#line 1158
        if(needUv_0)
        {

            uint _S287 = (&kernelContext_24)->params_0[45U] / emitterCount_0;

#line 1161
            uint _S288 = max(_S287, 1U);
            float _S289 = 1.0f / float(_S288);

#line 1162
            layer_1 = 0U;
            for(;;)
            {

#line 1163
                if(layer_1 < emitterCount_0)
                {
                }
                else
                {

#line 1163
                    break;
                }
                uint e_0 = layer_1 * 16U;
                if(((as_type<uint>(((&kernelContext_24)->emitters_0[e_0 + 14U]))) & _S275) == 0U)
                {

#line 1167
                    layer_1 = layer_1 + 1U;

#line 1163
                    continue;
                }



                float3 a_4 = float3((&kernelContext_24)->emitters_0[e_0], (&kernelContext_24)->emitters_0[e_0 + 1U], (&kernelContext_24)->emitters_0[e_0 + 2U]);
                float3 b_2 = float3((&kernelContext_24)->emitters_0[e_0 + 3U], (&kernelContext_24)->emitters_0[e_0 + 4U], (&kernelContext_24)->emitters_0[e_0 + 5U]);
                float3 cTri_0 = float3((&kernelContext_24)->emitters_0[e_0 + 6U], (&kernelContext_24)->emitters_0[e_0 + 7U], (&kernelContext_24)->emitters_0[e_0 + 8U]);
                float3 _S290 = float3((&kernelContext_24)->emitters_0[e_0 + 9U], (&kernelContext_24)->emitters_0[e_0 + 10U], (&kernelContext_24)->emitters_0[e_0 + 11U]);
                float _S291 = (&kernelContext_24)->emitters_0[e_0 + 12U];
                float3 _S292 = normalize(cross(b_2 - a_4, cTri_0 - a_4));

#line 1173
                sli_0 = 0U;

#line 1173
                directDiffuse_1 = directDiffuse_2;

#line 1173
                specular_2 = specular_3;

#line 1173
                cWrap_0 = visTotal_2;

#line 1173
                visLit_1 = visLit_2;

                for(;;)
                {

#line 1175
                    if(sli_0 < _S288)
                    {
                    }
                    else
                    {

#line 1175
                        break;
                    }
                    float2 bn_0 = stBlueNoise2_0(_S250, (&kernelContext_24)->params_0[4U], layer_1 * 8U + sli_0);

                    float u2_0 = bn_0.y;
                    float su_0 = sqrt(bn_0.x);

                    float3 toL_1 = a_4 * float3((1.0f - su_0))  + b_2 * float3((su_0 * (1.0f - u2_0)))  + cTri_0 * float3((su_0 * u2_0))  - p_5;
                    float _S293 = max(dot(toL_1, toL_1), 9.99999997475242708e-07f);
                    float dist_2 = sqrt(_S293);
                    float3 wi_3 = toL_1 / float3(dist_2) ;
                    float cosi_1 = dot(n_7, wi_3);
                    float cosl_0 = abs(dot(_S292, wi_3));
                    if(cosi_1 > 0.0f)
                    {

#line 1188
                        needUv_0 = cosl_0 > 9.9999997473787516e-06f;

#line 1188
                    }
                    else
                    {

#line 1188
                        needUv_0 = false;

#line 1188
                    }

#line 1188
                    if(needUv_0)
                    {

#line 1188
                        float _S294 = shadowTransmittance_0(_S274, wi_3, dist_2 * 0.99900001287460327f, &kernelContext_24);


                        float3 wiL_2 = float3(dot(wi_3, T_0), dot(wi_3, B_0), cosi_1);

#line 1191
                        thread Surface_0 _S295 = surf_0;

#line 1191
                        Lobes_0 _S296 = evalLobes_0(&_S295, woL_1, wiL_2, &kernelContext_24);

#line 1191
                        float3 _S297 = float3((_S291 * cosl_0 / _S293 * _S289)) ;


                        float3 cd_1 = _S296.diffuse_0 * _S290 * _S297;
                        float3 cs_2 = _S296.specular_0 * _S290 * _S297;
                        if(_S294 > 0.0f)
                        {

#line 1196
                            float3 _S298 = float3(_S294) ;


                            float3 specular_5 = specular_2 + cs_2 * _S298;

#line 1199
                            curOrg_0 = directDiffuse_1 + cd_1 * _S298;

#line 1199
                            waterBodyColor_0 = specular_5;

#line 1196
                        }
                        else
                        {

#line 1196
                            curOrg_0 = directDiffuse_1;

#line 1196
                            waterBodyColor_0 = specular_2;

#line 1196
                        }

#line 1201
                        if(writeLightingCompiled_0)
                        {

#line 1201
                            isVolWater_0 = writeLighting_0;

#line 1201
                        }
                        else
                        {

#line 1201
                            isVolWater_0 = false;

#line 1201
                        }

#line 1201
                        if(isVolWater_0)
                        {
                            float vv_0 = lum_0(cd_1 + cs_2);
                            float visTotal_4 = cWrap_0 + vv_0;
                            float visLit_4 = visLit_1 + _S294 * vv_0;

#line 1205
                            float3 _S299 = float3(cosi_1) ;
                            accumSlot_0(&slots_2, 3U, cd_1 / _S299, cs_2 / _S299, wi_3, _S294, _S294 * cosi_1);

#line 1206
                            visTotal_1 = visTotal_4;

#line 1206
                            visRatio_0 = visLit_4;

#line 1201
                        }
                        else
                        {

#line 1201
                            visTotal_1 = cWrap_0;

#line 1201
                            visRatio_0 = visLit_1;

#line 1201
                        }

#line 1201
                        directDiffuse_1 = curOrg_0;

#line 1201
                        specular_2 = waterBodyColor_0;

#line 1201
                        cWrap_0 = visTotal_1;

#line 1201
                        visLit_1 = visRatio_0;

#line 1188
                    }

#line 1175
                    sli_0 = sli_0 + 1U;

#line 1175
                }

#line 1175
                directDiffuse_2 = directDiffuse_1;

#line 1175
                specular_3 = specular_2;

#line 1175
                visTotal_2 = cWrap_0;

#line 1175
                visLit_2 = visLit_1;

#line 1163
                layer_1 = layer_1 + 1U;

#line 1163
            }

#line 1158
        }
        else
        {

#line 1215
            uint _S300 = max((&kernelContext_24)->params_0[45U], 1U);
            float _S301 = 1.0f / float(_S300);

#line 1216
            layer_1 = 0U;
            for(;;)
            {

#line 1217
                if(layer_1 < _S300)
                {
                }
                else
                {

#line 1217
                    break;
                }
                uint _S302 = layer_1 * 2U;
                float2 bn1_0 = stBlueNoise2_0(_S250, (&kernelContext_24)->params_0[4U], _S302 + 1U);

                float u1_0 = bn1_0.x;
                float u2_1 = bn1_0.y;

                uint e_1 = sampleAlias_0((&kernelContext_24)->emitCdf_0, 0U, emitterCount_0, stBlueNoise2_0(_S250, (&kernelContext_24)->params_0[4U], _S302).x) * 16U;
                if(((as_type<uint>(((&kernelContext_24)->emitters_0[e_1 + 14U]))) & _S275) == 0U)
                {

#line 1227
                    layer_1 = layer_1 + 1U;

#line 1217
                    continue;
                }

#line 1228
                float3 a_5 = float3((&kernelContext_24)->emitters_0[e_1], (&kernelContext_24)->emitters_0[e_1 + 1U], (&kernelContext_24)->emitters_0[e_1 + 2U]);
                float3 b_3 = float3((&kernelContext_24)->emitters_0[e_1 + 3U], (&kernelContext_24)->emitters_0[e_1 + 4U], (&kernelContext_24)->emitters_0[e_1 + 5U]);
                float3 cTri_1 = float3((&kernelContext_24)->emitters_0[e_1 + 6U], (&kernelContext_24)->emitters_0[e_1 + 7U], (&kernelContext_24)->emitters_0[e_1 + 8U]);
                float3 le_0 = float3((&kernelContext_24)->emitters_0[e_1 + 9U], (&kernelContext_24)->emitters_0[e_1 + 10U], (&kernelContext_24)->emitters_0[e_1 + 11U]);
                float area_0 = (&kernelContext_24)->emitters_0[e_1 + 12U];
                float _S303 = max((&kernelContext_24)->emitters_0[e_1 + 13U], 9.99999993922529029e-09f);

                float su_1 = sqrt(u1_0);

                float3 toL_2 = a_5 * float3((1.0f - su_1))  + b_3 * float3((su_1 * (1.0f - u2_1)))  + cTri_1 * float3((su_1 * u2_1))  - p_5;
                float _S304 = max(dot(toL_2, toL_2), 9.99999997475242708e-07f);
                float dist_3 = sqrt(_S304);
                float3 wi_4 = toL_2 / float3(dist_3) ;
                float cosi_2 = dot(n_7, wi_4);
                float cosl_1 = abs(dot(normalize(cross(b_3 - a_5, cTri_1 - a_5)), wi_4));
                if(cosi_2 > 0.0f)
                {

#line 1243
                    needUv_0 = cosl_1 > 9.9999997473787516e-06f;

#line 1243
                }
                else
                {

#line 1243
                    needUv_0 = false;

#line 1243
                }

#line 1243
                if(needUv_0)
                {

#line 1243
                    float _S305 = shadowTransmittance_0(_S274, wi_4, dist_3 * 0.99900001287460327f, &kernelContext_24);


                    float3 wiL_3 = float3(dot(wi_4, T_0), dot(wi_4, B_0), cosi_2);

#line 1246
                    thread Surface_0 _S306 = surf_0;

#line 1246
                    Lobes_0 _S307 = evalLobes_0(&_S306, woL_1, wiL_3, &kernelContext_24);

#line 1246
                    float3 _S308 = float3((area_0 * cosl_1 / (_S304 * _S303) * _S301)) ;


                    float3 cd_2 = _S307.diffuse_0 * le_0 * _S308;
                    float3 cs_3 = _S307.specular_0 * le_0 * _S308;
                    if(_S305 > 0.0f)
                    {

#line 1251
                        float3 _S309 = float3(_S305) ;


                        float3 specular_6 = specular_3 + cs_3 * _S309;

#line 1254
                        directDiffuse_1 = directDiffuse_2 + cd_2 * _S309;

#line 1254
                        specular_2 = specular_6;

#line 1251
                    }
                    else
                    {

#line 1251
                        directDiffuse_1 = directDiffuse_2;

#line 1251
                        specular_2 = specular_3;

#line 1251
                    }

#line 1256
                    if(writeLightingCompiled_0)
                    {

#line 1256
                        isVolWater_0 = writeLighting_0;

#line 1256
                    }
                    else
                    {

#line 1256
                        isVolWater_0 = false;

#line 1256
                    }

#line 1256
                    if(isVolWater_0)
                    {
                        float vv_1 = lum_0(cd_2 + cs_3);
                        float visTotal_5 = visTotal_2 + vv_1;
                        float visLit_5 = visLit_2 + _S305 * vv_1;

#line 1260
                        float3 _S310 = float3(cosi_2) ;
                        accumSlot_0(&slots_2, 3U, cd_2 / _S310, cs_3 / _S310, wi_4, _S305, _S305 * cosi_2);

#line 1261
                        cWrap_0 = visTotal_5;

#line 1261
                        visLit_1 = visLit_5;

#line 1256
                    }
                    else
                    {

#line 1256
                        cWrap_0 = visTotal_2;

#line 1256
                        visLit_1 = visLit_2;

#line 1256
                    }

#line 1243
                }
                else
                {

#line 1243
                    directDiffuse_1 = directDiffuse_2;

#line 1243
                    specular_2 = specular_3;

#line 1243
                    cWrap_0 = visTotal_2;

#line 1243
                    visLit_1 = visLit_2;

#line 1243
                }

#line 1243
                directDiffuse_2 = directDiffuse_1;

#line 1243
                specular_3 = specular_2;

#line 1243
                visTotal_2 = cWrap_0;

#line 1243
                visLit_2 = visLit_1;

#line 1217
                layer_1 = layer_1 + 1U;

#line 1217
            }

#line 1158
        }

#line 1155
    }

#line 1155
    float _S311 = pf_0(46U, &kernelContext_24);

#line 1270
    bool _S312 = _S311 > 0.0f;

#line 1270
    if(_S312)
    {

#line 1270
        if(hasEnv_0)
        {

#line 1270
            needUv_0 = true;

#line 1270
        }
        else
        {

#line 1270
            needUv_0 = any(sky_0 > (float3(0.0f) ));

#line 1270
        }

#line 1270
    }
    else
    {

#line 1270
        needUv_0 = false;

#line 1270
    }

#line 1270
    if(needUv_0)
    {

        if(hasEnv_0)
        {

#line 1273
            float3 _S313 = envRadiance_0(n_7, &kernelContext_24);

#line 1273
            float3 _S314 = float3(0.5f)  * _S313;

#line 1273
            float3 _S315 = envRadiance_0(normalize(n_7 + T_0), &kernelContext_24);

#line 1273
            float3 _S316 = float3(0.25f) ;

#line 1273
            float3 _S317 = _S314 + _S316 * _S315;

#line 1273
            float3 _S318 = envRadiance_0(normalize(n_7 + B_0), &kernelContext_24);

#line 1273
            directDiffuse_1 = _S317 + _S316 * _S318;

#line 1273
        }
        else
        {

#line 1273
            directDiffuse_1 = sky_0;

#line 1273
        }

        float3 reflDir_0 = reflect(- wo_0, n_7);
        if(hasEnv_0)
        {

#line 1276
            float3 _S319 = envRadiance_0(reflDir_0, &kernelContext_24);

#line 1276
            specular_2 = _S319;

#line 1276
        }
        else
        {

#line 1276
            specular_2 = sky_0;

#line 1276
        }

#line 1276
        float3 _S320 = float3(_S311) ;

#line 1281
        float3 specular_7 = specular_3 + _S320 * clamp(schlick_0(mix(float3(fSel_1) , albedo_2, float3(metallic_2) ), _S267) * float3((1.0f - rough_1 * 0.64999997615814209f))  + float3((&surf_0)->coatP_0) , _S216, _S226) * specular_2;

#line 1281
        directDiffuse_1 = _S320 * float3(((1.0f - metallic_2) * (1.0f - transmission_1) * (1.0f - fSel_1)))  * albedo_2 * directDiffuse_1;

#line 1281
        specular_3 = specular_7;

#line 1270
    }
    else
    {

#line 1270
        directDiffuse_1 = _S216;

#line 1270
    }

#line 1270
    float3 emission_3;

#line 1290
    if(primOp_2 < 0.99500000476837158f)
    {
        if(volDensity_0 > 0.0f)
        {

#line 1292
            isVolWater_0 = outside_0;

#line 1292
        }
        else
        {

#line 1292
            isVolWater_0 = false;

#line 1292
        }


        if(_S311 <= 0.0f)
        {

#line 1295
            needUv_0 = !isVolWater_0;

#line 1295
        }
        else
        {

#line 1295
            needUv_0 = false;

#line 1295
        }

#line 1295
        if(needUv_0)
        {

#line 1295
            if(hasEnv_0)
            {

#line 1295
                needUv_0 = true;

#line 1295
            }
            else
            {

#line 1295
                needUv_0 = any(sky_0 > (float3(0.0f) ));

#line 1295
            }

#line 1295
        }
        else
        {

#line 1295
            needUv_0 = false;

#line 1295
        }

#line 1295
        if(needUv_0)
        {

            if(hasEnv_0)
            {

#line 1298
                float3 _S321 = envRadiance_0(n_7, &kernelContext_24);

#line 1298
                float3 _S322 = float3(0.5f)  * _S321;

#line 1298
                float3 _S323 = envRadiance_0(normalize(n_7 + T_0), &kernelContext_24);

#line 1298
                float3 _S324 = float3(0.25f) ;

#line 1298
                float3 _S325 = _S322 + _S324 * _S323;

#line 1298
                float3 _S326 = envRadiance_0(normalize(n_7 + B_0), &kernelContext_24);

#line 1298
                specular_2 = _S325 + _S324 * _S326;

#line 1298
            }
            else
            {

#line 1298
                specular_2 = sky_0;

#line 1298
            }

#line 1298
            directDiffuse_1 = directDiffuse_1 + float3(((1.0f - metallic_2) * (1.0f - transmission_1) * (1.0f - fSel_1)))  * albedo_2 * specular_2 * float3(0.85000002384185791f) ;

#line 1295
        }

#line 1295
        float3 _S327 = float3(primOp_2) ;

#line 1303
        float3 directDiffuse_3 = directDiffuse_2 * _S327;
        float3 indirectDiffuse_1 = directDiffuse_1 * _S327;
        float3 specular_8 = specular_3 * _S327;
        float3 emission_4 = emission_2 * _S327;
        float3 _S328 = float3((1.0f - primOp_2)) ;
        float3 _S329 = p_5 + _S168 * float3(max(0.0010000000474974513f, hitT_0 * 9.9999997473787516e-05f)) ;
        float _S330 = hitT_0;



        if(isVolWater_0)
        {

#line 1313
            pixelAspect_0 = 1.0f;

#line 1313
        }
        else
        {

#line 1313
            pixelAspect_0 = 0.0f;

#line 1313
        }

#line 1313
        float3 _S331 = float3(0.34000000357627869f) ;

#line 1313
        float3 _S332 = float3(0.05000000074505806f) ;

        float3 _S333 = ((_S226 - volAbs_0) * _S331 + _S332) * float3(volDensity_0) ;

        if(isVolWater_0)
        {

#line 1317
            layer_1 = 0U;

            for(;;)
            {

#line 1319
                if(layer_1 < _S276)
                {
                }
                else
                {

#line 1319
                    specular_2 = _S216;

#line 1319
                    break;
                }
                uint so_0 = layer_1 * 16U;
                if((&kernelContext_24)->lights_0[so_0] == 1U)
                {
                    float3 sWi_0 = - normalize(float3((as_type<float>(((&kernelContext_24)->lights_0[so_0 + 5U]))), (as_type<float>(((&kernelContext_24)->lights_0[so_0 + 6U]))), (as_type<float>(((&kernelContext_24)->lights_0[so_0 + 7U])))));
                    float _S334 = sWi_0.y;

#line 1325
                    if(_S334 > 0.0f)
                    {

#line 1325
                        float _S335 = shadowTransmittance_0(p_5 + bg_0 * float3(0.0020000000949949026f) , sWi_0, 1.00000001504746622e+30f, &kernelContext_24);

#line 1325
                        specular_2 = clamp(float3((as_type<float>(((&kernelContext_24)->lights_0[so_0 + 1U]))), (as_type<float>(((&kernelContext_24)->lights_0[so_0 + 2U]))), (as_type<float>(((&kernelContext_24)->lights_0[so_0 + 3U])))) * float3((as_type<float>(((&kernelContext_24)->lights_0[so_0 + 4U]))))  * float3((0.012000000104308128f * _S334 * _S335)) , _S216, float3(0.2800000011920929f) );

#line 1325
                    }
                    else
                    {

#line 1325
                        specular_2 = _S216;

#line 1325
                    }

#line 1331
                    break;
                }

#line 1319
                layer_1 = layer_1 + 1U;

#line 1319
            }

#line 1317
        }
        else
        {

#line 1317
            specular_2 = _S216;

#line 1317
        }

#line 1335
        if(hasEnv_0)
        {

#line 1335
            float3 _S336 = envRadiance_0(float3(0.0f, 1.0f, 0.0f), &kernelContext_24);

#line 1335
            bg_0 = _S336;

#line 1335
        }
        else
        {

#line 1335
            bg_0 = sky_0;

#line 1335
        }

#line 1335
        float3 _S337 = float3(0.045000001788139343f) ;

#line 1335
        float3 _S338 = volAbs_0 * (_S337 * bg_0 + specular_2);
        thread float3 lOrgX_0;

#line 1336
        thread float3 lCamDirX_0;

#line 1336
        float3 _S339 = pixelRay_0(pxNativeRay_0 + float2(1.0f, 0.0f), _S157, _S158, _S161, aspect_3, isOrtho_1, &lOrgX_0, &lCamDirX_0, &kernelContext_24);

#line 1336
        thread float3 lOrgY_0;

#line 1336
        thread float3 lCamDirY_0;

#line 1336
        float3 _S340 = pixelRay_0(pxNativeRay_0 + float2(0.0f, 1.0f), _S157, _S158, _S161, aspect_3, isOrtho_1, &lOrgY_0, &lCamDirY_0, &kernelContext_24);

#line 1336
        curOrg_0 = _S329;

#line 1336
        inWater_0 = isVolWater_0;

#line 1336
        waterBodyColor_0 = _S338;

#line 1336
        hasSssVol_0 = isVolWater_0;

#line 1336
        float3 waterSigmaA_0 = _S333;

#line 1336
        cWrap_0 = pixelAspect_0;

#line 1336
        visLit_1 = rough_1;

#line 1336
        visTotal_1 = metallic_2;

#line 1336
        hasTexturedRM_0 = _S227;

#line 1336
        layer_1 = 0U;

#line 1336
        float3 remain_0 = _S328;

#line 1336
        directDiffuse_1 = indirectDiffuse_1;

#line 1336
        emission_3 = emission_4;

#line 1336
        visRatio_0 = _S330;

#line 1336
        directDiffuse_2 = directDiffuse_3;

#line 1336
        specular_3 = specular_8;



        for(;;)
        {

#line 1340
            if(layer_1 < 4U)
            {

#line 1340
                needUv_0 = (max(remain_0.x, max(remain_0.y, remain_0.z))) > 0.019999999552965164f;

#line 1340
            }
            else
            {

#line 1340
                needUv_0 = false;

#line 1340
            }

#line 1340
            if(needUv_0)
            {
            }
            else
            {

#line 1340
                break;
            }
            thread RayDesc_0 cRay_0;
            (&cRay_0)->Origin_0 = curOrg_0;
            (&cRay_0)->Direction_0 = _S168;
            (&cRay_0)->TMin_0 = 0.0f;
            (&cRay_0)->TMax_0 = 1.00000001504746622e+30f;
            thread raytracing::intersection_query<raytracing::triangle_data, raytracing::instancing> cq_0;
            (&cq_0)->reset({ (cRay_0.Origin_0), (cRay_0.Direction_0), (cRay_0.TMin_0), (cRay_0.TMax_0) }, ((&kernelContext_24)->scene_0), (1U), _slang_ray_flags_to_intersection_params((1U)));
            for(;;)
            {

#line 1349
                bool _S341 = ((&cq_0)->next());

#line 1349
                if(_S341)
                {
                }
                else
                {

#line 1349
                    break;
                }

#line 1349
            }
            uint _S342 = (_slang_committed_intersection_type_to_uint((&cq_0)->get_committed_intersection_type()));

#line 1350
            if(_S342 != 1U)
            {
                if(inWater_0)
                {

#line 1352
                    directDiffuse_1 = directDiffuse_1 + remain_0 * waterBodyColor_0;

#line 1352
                }
                else
                {


                    if((&kernelContext_24)->params_0[11U] == 0U)
                    {
                        if(hasEnv_0)
                        {

#line 1359
                            float3 _S343 = envRadiance_0(_S168, &kernelContext_24);

#line 1359
                            bg_0 = _S343;

#line 1359
                        }
                        else
                        {

#line 1359
                            bg_0 = sky_0;

#line 1359
                        }

#line 1359
                        emission_3 = emission_3 + remain_0 * bg_0;

#line 1357
                    }

#line 1352
                }

#line 1361
                if(!hasSssVol_0)
                {
                    (&kernelContext_24)->texIdsOut_0.write(uint4(0U, 0U, int(0), int(0)),_S250);
                    (&kernelContext_24)->texGuideOut_0.write(float4(0.0f, 0.0f, 0.0f, 0.0f),_S250);

#line 1364
                    cWrap_0 = 0.0f;

#line 1361
                }

#line 1367
                break;
            }

            uint lInstIdx_0 = ((&cq_0)->get_committed_instance_id());
            uint lPrim_0 = ((&cq_0)->get_committed_primitive_id());
            float2 lBary_0 = ((&cq_0)->get_committed_triangle_barycentric_coord());
            float stepT_0 = ((&cq_0)->get_committed_distance());
            float curT_0 = visRatio_0 + stepT_0;

#line 1374
            float3 _S344 = float3(stepT_0) ;
            float3 lP_0 = curOrg_0 + _S168 * _S344;
            float3 _S345 = lP_0 + _S168 * float3(max(0.0010000000474974513f, stepT_0 * 9.9999997473787516e-05f)) ;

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

            uint _S346 = 2U * li0_0;

#line 1390
            float2 luv0_0 = float2((&kernelContext_24)->uvs_0[_S346], (&kernelContext_24)->uvs_0[_S346 + 1U]);
            uint _S347 = 2U * li1_0;
            uint _S348 = 2U * li2_0;
            float2 ld1_0 = float2((&kernelContext_24)->uvs_0[_S347], (&kernelContext_24)->uvs_0[_S347 + 1U]) - luv0_0;
            float2 ld2_0 = float2((&kernelContext_24)->uvs_0[_S348], (&kernelContext_24)->uvs_0[_S348 + 1U]) - luv0_0;
            float2 luv_0 = luv0_0 + float2(lb1_0)  * ld1_0 + float2(lb2_0)  * ld2_0;

            float opL_0 = (&kernelContext_24)->materials_0[lMi_0 + 22U];
            uint lTexOp_0 = uint((&kernelContext_24)->materials_0[lMi_0 + 23U]);
            if(lTexOp_0 > 0U)
            {

#line 1399
                isVolWater_0 = opL_0 > 0.0f;

#line 1399
            }
            else
            {

#line 1399
                isVolWater_0 = false;

#line 1399
            }

#line 1399
            float opL_1;

#line 1399
            if(isVolWater_0)
            {

#line 1399
                opL_1 = opL_0 * (((&(&kernelContext_24)->texHeap_0->textures_0)->data_0[lTexOp_0 - 1U]).sample(((&kernelContext_24)->texHeap_0->linearSampler_0), (luv_0), level((0.0f)))).x;

#line 1399
            }
            else
            {

#line 1399
                opL_1 = opL_0;

#line 1399
            }

#line 1405
            float opL_2 = clamp(opL_1, 0.0f, 1.0f);
            if(opL_2 < 0.004999999888241291f)
            {

#line 1340
                uint _S349 = layer_1 + 1U;

#line 1340
                curOrg_0 = _S345;

#line 1340
                layer_1 = _S349;

#line 1340
                visRatio_0 = curT_0;

#line 1340
                continue;
            }

#line 1340
            float3 remain_1;

#line 1340
            float3 indirectDiffuse_2;

#line 1409
            if(inWater_0)
            {

                float3 wTrans_0 = exp(- waterSigmaA_0 * _S344);
                float3 indirectDiffuse_3 = directDiffuse_1 + remain_0 * (_S226 - wTrans_0) * waterBodyColor_0;
                float3 remain_2 = remain_0 * wTrans_0;

#line 1414
                inWater_1 = false;

#line 1414
                remain_1 = remain_2;

#line 1414
                indirectDiffuse_2 = indirectDiffuse_3;

#line 1409
            }
            else
            {

#line 1409
                inWater_1 = inWater_0;

#line 1409
                remain_1 = remain_0;

#line 1409
                indirectDiffuse_2 = directDiffuse_1;

#line 1409
            }

#line 1418
            uint _S350 = lInst_0 + 4U;

#line 1418
            float3 _S351 = vertexPos_0(li0_0, &kernelContext_24);

#line 1418
            float3 _S352 = transformPoint_0(_S350, _S351, &kernelContext_24);

#line 1418
            float3 _S353 = vertexPos_0(li1_0, &kernelContext_24);

#line 1418
            float3 _S354 = transformPoint_0(_S350, _S353, &kernelContext_24);

#line 1418
            float3 _S355 = vertexPos_0(li2_0, &kernelContext_24);

#line 1418
            float3 _S356 = transformPoint_0(_S350, _S355, &kernelContext_24);


            float3 le1_0 = _S354 - _S352;
            float3 le2_0 = _S356 - _S352;

            uint lTexBase_0 = uint((&kernelContext_24)->materials_0[lMi_0 + 10U]);
            uint lTexMR_0 = uint((&kernelContext_24)->materials_0[lMi_0 + 11U]);
            uint lTexEm_0 = uint((&kernelContext_24)->materials_0[lMi_0 + 12U]);
            uint lTexNm_0 = uint((&kernelContext_24)->materials_0[lMi_0 + 13U]);

#line 1427
            float2 ldUVdy_0;

#line 1427
            float2 lTexRM_0;


            if((((lTexBase_0 | lTexMR_0) | lTexEm_0) | lTexNm_0) != 0U)
            {
                thread float ltX_0;
                thread float2 lbX_0;
                bool lokX_0 = intersectTriPlane_0(lOrgX_0, _S339, _S352, le1_0, le2_0, &ltX_0, &lbX_0);

#line 1432
                thread float ltY_0;
                thread float2 lbY_0;

                bool lokY_0 = intersectTriPlane_0(lOrgY_0, _S340, _S352, le1_0, le2_0, &ltY_0, &lbY_0);
                if(lokX_0)
                {

#line 1436
                    ldUVdx_0 = luv0_0 + float2(lbX_0.x)  * ld1_0 + float2(lbX_0.y)  * ld2_0 - luv_0;

#line 1436
                }
                else
                {

#line 1436
                    ldUVdx_0 = _S205;

#line 1436
                }
                if(lokY_0)
                {

#line 1437
                    ldUVdy_0 = luv0_0 + float2(lbY_0.x)  * ld1_0 + float2(lbY_0.y)  * ld2_0 - luv_0;

#line 1437
                }
                else
                {

#line 1437
                    ldUVdy_0 = _S205;

#line 1437
                }
                float llx_0 = length(ldUVdx_0);
                if(llx_0 > 0.5f)
                {

#line 1439
                    lTexRM_0 = ldUVdx_0 * float2((0.5f / llx_0)) ;

#line 1439
                }
                else
                {

#line 1439
                    lTexRM_0 = ldUVdx_0;

#line 1439
                }
                float lly_0 = length(ldUVdy_0);

#line 1440
                float2 ldUVdy_1;
                if(lly_0 > 0.5f)
                {

#line 1441
                    ldUVdy_1 = ldUVdy_0 * float2((0.5f / lly_0)) ;

#line 1441
                }
                else
                {

#line 1441
                    ldUVdy_1 = ldUVdy_0;

#line 1441
                }

#line 1441
                ldUVdx_0 = lTexRM_0;

#line 1441
                ldUVdy_0 = ldUVdy_1;

#line 1430
            }
            else
            {

#line 1430
                ldUVdx_0 = _S205;

#line 1430
                ldUVdy_0 = _S205;

#line 1430
            }

#line 1444
            float3 lNg_0 = normalize(cross(le1_0, le2_0));
            bool lOut_0 = (dot(lNg_0, _S168)) <= 0.0f;

#line 1445
            float3 lNout_0;
            if(lOut_0)
            {

#line 1446
                lNout_0 = lNg_0;

#line 1446
            }
            else
            {

#line 1446
                lNout_0 = - lNg_0;

#line 1446
            }

#line 1446
            float3 _S357 = vertexNormal_0(li0_0, &kernelContext_24);

            float3 _S358 = float3(lb0_0)  * _S357;

#line 1448
            float3 _S359 = vertexNormal_0(li1_0, &kernelContext_24);

#line 1448
            float3 _S360 = _S358 + float3(lb1_0)  * _S359;

#line 1448
            float3 _S361 = vertexNormal_0(li2_0, &kernelContext_24);

#line 1448
            float3 lNsObj_0 = _S360 + float3(lb2_0)  * _S361;

#line 1448
            float3 lNs_0;
            if((dot(lNsObj_0, lNsObj_0)) > 9.999999960041972e-13f)
            {

#line 1449
                float3 _S362 = transformNormal_0(_S350, lNsObj_0, &kernelContext_24);

                float3 lNs_1 = normalize(_S362);
                if((dot(lNs_1, lNg_0)) < 0.0f)
                {

#line 1452
                    lNs_0 = - lNs_1;

#line 1452
                }
                else
                {

#line 1452
                    lNs_0 = lNs_1;

#line 1452
                }

#line 1449
            }
            else
            {

#line 1449
                lNs_0 = lNg_0;

#line 1449
            }

#line 1449
            float3 lN_0;

#line 1455
            if(lOut_0)
            {

#line 1455
                lN_0 = lNs_0;

#line 1455
            }
            else
            {

#line 1455
                lN_0 = - lNs_0;

#line 1455
            }


            float3 lAlb_0 = float3((&kernelContext_24)->materials_0[lMi_0], (&kernelContext_24)->materials_0[lMi_0 + 1U], (&kernelContext_24)->materials_0[lMi_0 + 2U]);

#line 1458
            float3 lAlb_1;


            if(lTexBase_0 > 0U)
            {

#line 1461
                lAlb_1 = lAlb_0 * (((&(&kernelContext_24)->texHeap_0->textures_0)->data_0[lTexBase_0 - 1U]).sample(((&kernelContext_24)->texHeap_0->linearSampler_0), (luv_0), gradient2d((ldUVdx_0), (ldUVdy_0)))).xyz;

#line 1461
            }
            else
            {

#line 1461
                lAlb_1 = lAlb_0;

#line 1461
            }

            if(lTexMR_0 > 0U)
            {

#line 1463
                lTexRM_0 = (((&(&kernelContext_24)->texHeap_0->textures_0)->data_0[lTexMR_0 - 1U]).sample(((&kernelContext_24)->texHeap_0->linearSampler_0), (luv_0), gradient2d((ldUVdx_0), (ldUVdy_0)))).yz;

#line 1463
            }
            else
            {

#line 1463
                lTexRM_0 = _S225;

#line 1463
            }

#line 1463
            float3 lTexEmCol_0;

            if(lTexEm_0 > 0U)
            {

#line 1465
                lTexEmCol_0 = (((&(&kernelContext_24)->texHeap_0->textures_0)->data_0[lTexEm_0 - 1U]).sample(((&kernelContext_24)->texHeap_0->linearSampler_0), (luv_0), gradient2d((ldUVdx_0), (ldUVdy_0)))).xyz;

#line 1465
            }
            else
            {

#line 1465
                lTexEmCol_0 = _S226;

#line 1465
            }

#line 1465
            float3 lN_1;

            if(lTexNm_0 > 0U)
            {
                float _S363 = ld1_0.x;

#line 1469
                float _S364 = ld2_0.y;

#line 1469
                float _S365 = ld2_0.x;

#line 1469
                float _S366 = ld1_0.y;

#line 1469
                float detL_0 = _S363 * _S364 - _S365 * _S366;

#line 1469
                float3 _S367 = float3(detL_0) ;
                float3 dPduL_0 = (le1_0 * float3(_S364)  - le2_0 * float3(_S366) ) / _S367;
                float3 dPdvL_0 = (le2_0 * float3(_S363)  - le1_0 * float3(_S365) ) / _S367;
                float3 tgL_0 = dPduL_0 - lNs_0 * float3(dot(lNs_0, dPduL_0)) ;
                if((abs(detL_0)) > 9.99999968265522539e-21f)
                {

#line 1473
                    _S152 = (dot(tgL_0, tgL_0)) > 9.99999968265522539e-21f;

#line 1473
                }
                else
                {

#line 1473
                    _S152 = false;

#line 1473
                }

#line 1473
                if(_S152)
                {
                    float3 tgL_1 = normalize(tgL_0);
                    float3 btL_0 = cross(lNs_0, tgL_1);
                    if((dot(btL_0, dPdvL_0)) > 0.0f)
                    {

#line 1477
                        lN_1 = - btL_0;

#line 1477
                    }
                    else
                    {

#line 1477
                        lN_1 = btL_0;

#line 1477
                    }

                    float3 ntL_0 = (((&(&kernelContext_24)->texHeap_0->textures_0)->data_0[lTexNm_0 - 1U]).sample(((&kernelContext_24)->texHeap_0->linearSampler_0), (luv_0), gradient2d((ldUVdx_0), (ldUVdy_0)))).xyz * float3(2.0f)  - float3(1.0f) ;
                    uint _S368 = lMi_0 + 14U;

#line 1480
                    float3 lNs_2 = normalize(float3((ntL_0.x * (&kernelContext_24)->materials_0[_S368]))  * tgL_1 + float3((ntL_0.y * (&kernelContext_24)->materials_0[_S368]))  * lN_1 + float3(ntL_0.z)  * lNs_0);
                    if(lOut_0)
                    {

#line 1481
                        bg_0 = lNs_2;

#line 1481
                    }
                    else
                    {

#line 1481
                        bg_0 = - lNs_2;

#line 1481
                    }

#line 1481
                    lN_1 = bg_0;

#line 1473
                }
                else
                {

#line 1473
                    lN_1 = lN_0;

#line 1473
                }

#line 1467
            }
            else
            {

#line 1467
                lN_1 = lN_0;

#line 1467
            }

#line 1484
            float lSss_0 = (&kernelContext_24)->materials_0[lMi_0 + 24U];

            float lSssAvgR_0 = ((&kernelContext_24)->materials_0[lMi_0 + 25U] + (&kernelContext_24)->materials_0[lMi_0 + 26U] + (&kernelContext_24)->materials_0[lMi_0 + 27U]) * 0.3333333432674408f;
            float lSssSoft_0 = clamp(lSss_0 * lSssAvgR_0 * 8.0f, 0.0f, 0.72000002861022949f);
            bool _S369 = lSss_0 > 0.0010000000474974513f;

#line 1488
            float3 lNsss_0;

#line 1488
            if(_S369)
            {

#line 1488
                lNsss_0 = normalize(mix(lN_1, lN_0, float3(lSssSoft_0) ));

#line 1488
            }
            else
            {

#line 1488
                lNsss_0 = lN_1;

#line 1488
            }
            float _S370 = clamp(lSss_0 * (0.2800000011920929f + 4.8000001907348633f * lSssAvgR_0), 0.0f, 0.72000002861022949f);
            float lVolDens_0 = (&kernelContext_24)->materials_0[lMi_0 + 31U];
            float3 lVolAbs_0 = float3((&kernelContext_24)->materials_0[lMi_0 + 28U], (&kernelContext_24)->materials_0[lMi_0 + 29U], (&kernelContext_24)->materials_0[lMi_0 + 30U]);

            float lWoN_0 = dot(lN_1, wo_0);

#line 1493
            float3 lN_2;
            if(lWoN_0 < 0.05000000074505806f)
            {

#line 1494
                lN_2 = normalize(lN_1 + wo_0 * float3((0.05000000074505806f - lWoN_0)) );

#line 1494
            }
            else
            {

#line 1494
                lN_2 = lN_1;

#line 1494
            }


            thread float3 lT_0;

#line 1497
            thread float3 lB_0;
            basis_0(lN_2, &lT_0, &lB_0);
            float _S371 = max(dot(wo_0, lN_2), 9.9999997473787516e-05f);

#line 1499
            float3 lWoL_0 = float3(dot(wo_0, lT_0), dot(wo_0, lB_0), _S371);
            float lMetal_0 = (&kernelContext_24)->materials_0[lMi_0 + 6U] * lTexRM_0.y;
            float lRough_0 = (&kernelContext_24)->materials_0[lMi_0 + 7U] * lTexRM_0.x;
            float lTrans_0 = (&kernelContext_24)->materials_0[lMi_0 + 8U];
            float lIor_0 = (&kernelContext_24)->materials_0[lMi_0 + 9U];

#line 1503
            float lEta_0;
            if(lOut_0)
            {

#line 1504
                lEta_0 = lIor_0;

#line 1504
            }
            else
            {

#line 1504
                lEta_0 = 1.0f / lIor_0;

#line 1504
            }
            float lFSel_0 = fresnelDielectric_0(_S371, lEta_0);

            thread Surface_0 lSurf_0;
            (&lSurf_0)->albedo_0 = lAlb_1;
            (&lSurf_0)->metallic_0 = lMetal_0;
            float _S372 = max(lRough_0 * lRough_0, 0.0010000000474974513f);

#line 1510
            (&lSurf_0)->alpha_1 = _S372;
            (&lSurf_0)->alphaX_0 = _S372;
            (&lSurf_0)->alphaY_0 = _S372;
            (&lSurf_0)->transmission_0 = lTrans_0;
            (&lSurf_0)->ior_0 = lIor_0;
            (&lSurf_0)->eta_1 = lEta_0;
            (&lSurf_0)->fSel_0 = lFSel_0;
            if(lOut_0)
            {

#line 1517
                pixelAspect_0 = (&kernelContext_24)->materials_0[lMi_0 + 15U];

#line 1517
            }
            else
            {

#line 1517
                pixelAspect_0 = 0.0f;

#line 1517
            }

#line 1517
            (&lSurf_0)->coat_0 = pixelAspect_0;
            uint _S373 = lMi_0 + 16U;

#line 1518
            (&lSurf_0)->coatAlpha_0 = max((&kernelContext_24)->materials_0[_S373] * (&kernelContext_24)->materials_0[_S373], 0.0010000000474974513f);
            (&lSurf_0)->coatP_0 = pixelAspect_0 * fresnelDielectric_0(_S371, 1.5f);
            if(lOut_0)
            {

#line 1520
                bg_0 = float3((&kernelContext_24)->materials_0[lMi_0 + 18U], (&kernelContext_24)->materials_0[lMi_0 + 19U], (&kernelContext_24)->materials_0[lMi_0 + 20U]);

#line 1520
            }
            else
            {

#line 1520
                bg_0 = _S216;

#line 1520
            }

#line 1520
            (&lSurf_0)->sheenColor_0 = bg_0;
            float _S374 = max(bg_0.x, max(bg_0.y, bg_0.z));
            float _S375 = max((&kernelContext_24)->materials_0[lMi_0 + 17U], 0.070000000298023224f);
            (&lSurf_0)->sheenAlpha_0 = _S375 * _S375;
            if(_S374 > 0.0f)
            {

#line 1524
                float _S376 = sheenAlbedo_0(_S371, _S375, &kernelContext_24);

#line 1524
                sssWrap_0 = _S374 * _S376;

#line 1524
            }
            else
            {

#line 1524
                sssWrap_0 = 0.0f;

#line 1524
            }

#line 1524
            (&lSurf_0)->sheenP_0 = sssWrap_0;

#line 1529
            float3 lEmit_0 = float3((&kernelContext_24)->materials_0[lMi_0 + 3U], (&kernelContext_24)->materials_0[lMi_0 + 4U], (&kernelContext_24)->materials_0[lMi_0 + 5U]) * lTexEmCol_0;
            float3 _S377 = lP_0 + lNout_0 * _S273;

#line 1530
            uint _S378 = recvMask_0(lInstIdx_0, &kernelContext_24);

#line 1530
            li_0 = 0U;

#line 1530
            float3 lDirect_0 = _S216;

#line 1530
            float3 lSpec_2 = _S216;


            for(;;)
            {

#line 1533
                if(li_0 < _S276)
                {
                }
                else
                {

#line 1533
                    break;
                }
                uint o_10 = li_0 * 16U;
                uint kind_1 = (&kernelContext_24)->lights_0[o_10];
                if(kind_1 == 3U)
                {

#line 1537
                    _S152 = true;

#line 1537
                }
                else
                {

#line 1537
                    _S152 = ((&kernelContext_24)->lights_0[o_10 + 14U] & _S378) == 0U;

#line 1537
                }

#line 1537
                if(_S152)
                {

#line 1537
                    lSpec_0 = lSpec_2;
                    li_0 = li_0 + 1U;

#line 1538
                    lSpec_2 = lSpec_0;

#line 1533
                    continue;
                }

#line 1539
                float3 col_1 = float3((as_type<float>(((&kernelContext_24)->lights_0[o_10 + 1U]))), (as_type<float>(((&kernelContext_24)->lights_0[o_10 + 2U]))), (as_type<float>(((&kernelContext_24)->lights_0[o_10 + 3U])))) * float3((as_type<float>(((&kernelContext_24)->lights_0[o_10 + 4U])))) ;
                float3 vec_1 = float3((as_type<float>(((&kernelContext_24)->lights_0[o_10 + 5U]))), (as_type<float>(((&kernelContext_24)->lights_0[o_10 + 6U]))), (as_type<float>(((&kernelContext_24)->lights_0[o_10 + 7U]))));



                if(kind_1 == 1U)
                {

#line 1544
                    wi_1 = - normalize(vec_1);

#line 1544
                    dist_0 = 1.00000001504746622e+30f;

#line 1544
                    liRad_0 = col_1;

#line 1544
                }
                else
                {

#line 1552
                    float3 toL_3 = vec_1 - lP_0;
                    float _S379 = max(dot(toL_3, toL_3), 9.99999993922529029e-09f);
                    float dist_4 = sqrt(_S379);
                    float3 wi_5 = toL_3 / float3(dist_4) ;
                    float3 liRad_2 = col_1 / float3(_S379) ;
                    uint _S380 = o_10 + 15U;

#line 1557
                    if((&kernelContext_24)->lights_0[_S380] != 0U)
                    {

#line 1557
                        float _S381 = iesFactor_0((&kernelContext_24)->lights_0[_S380] - 1U, - wi_5, &kernelContext_24);

#line 1557
                        wi_1 = liRad_2 * float3(_S381) ;

#line 1557
                    }
                    else
                    {

#line 1557
                        wi_1 = liRad_2;

#line 1557
                    }

                    if(kind_1 == 2U)
                    {

                        float att_1 = saturate(dot(float3((as_type<float>(((&kernelContext_24)->lights_0[o_10 + 8U]))), (as_type<float>(((&kernelContext_24)->lights_0[o_10 + 9U]))), (as_type<float>(((&kernelContext_24)->lights_0[o_10 + 10U])))), - wi_5) * (as_type<float>(((&kernelContext_24)->lights_0[o_10 + 11U]))) + (as_type<float>(((&kernelContext_24)->lights_0[o_10 + 12U]))));

#line 1562
                        liRad_0 = wi_1 * float3((att_1 * att_1)) ;

#line 1559
                    }
                    else
                    {

#line 1559
                        liRad_0 = wi_1;

#line 1559
                    }

#line 1559
                    wi_1 = wi_5;

#line 1559
                    dist_0 = dist_4;

#line 1544
                }

#line 1566
                float c_3 = dot(lN_2, wi_1);
                if(_S369)
                {

#line 1567
                    float _S382 = 1.0f + _S370;

#line 1567
                    lcWrap_0 = max(0.0f, (dot(lNsss_0, wi_1) + _S370) / (_S382 * _S382));

#line 1567
                }
                else
                {

#line 1567
                    lcWrap_0 = max(c_3, 0.0f);

#line 1567
                }
                bool _S383 = c_3 > 0.0f;

#line 1568
                if(_S383)
                {

#line 1568
                    _S153 = true;

#line 1568
                }
                else
                {

#line 1568
                    if(_S369)
                    {

#line 1568
                        _S153 = lcWrap_0 > 0.0f;

#line 1568
                    }
                    else
                    {

#line 1568
                        _S153 = false;

#line 1568
                    }

#line 1568
                }

#line 1568
                if(_S153)
                {

#line 1568
                    float _S384 = shadowTransmittance_0(_S377, wi_1, dist_0 * 0.99900001287460327f, &kernelContext_24);


                    if(_S369)
                    {

#line 1571
                        lLift_0 = lSss_0 * clamp(lSssAvgR_0 * 2.5999999046325684f, 0.0f, 0.2199999988079071f);

#line 1571
                    }
                    else
                    {

#line 1571
                        lLift_0 = 0.0f;

#line 1571
                    }

#line 1571
                    float dTr_0;
                    if(_S369)
                    {

#line 1572
                        dTr_0 = mix(_S384, max(_S384, lLift_0), lSss_0 * 0.69999998807907104f);

#line 1572
                    }
                    else
                    {

#line 1572
                        dTr_0 = _S384;

#line 1572
                    }
                    thread Lobes_0 l_3;
                    (&l_3)->diffuse_0 = _S216;
                    (&l_3)->specular_0 = _S216;
                    if(_S383)
                    {
                        float3 wiL_4 = float3(dot(wi_1, lT_0), dot(wi_1, lB_0), c_3);

#line 1578
                        thread Surface_0 _S385 = lSurf_0;

#line 1578
                        Lobes_0 _S386 = evalLobes_0(&_S385, lWoL_0, wiL_4, &kernelContext_24);
                        l_3 = _S386;

#line 1576
                    }

#line 1581
                    if(_S369)
                    {

#line 1581
                        _S154 = lcWrap_0 > 0.0f;

#line 1581
                    }
                    else
                    {

#line 1581
                        _S154 = false;

#line 1581
                    }

#line 1581
                    if(_S154)
                    {

                        (&l_3)->diffuse_0 = mix((&l_3)->diffuse_0, lAlb_1 * float3(((1.0f - lMetal_0) * (1.0f - lTrans_0) * (1.0f - lFSel_0) * (1.0f - (&lSurf_0)->coatP_0) / 3.1415927410125732f))  * float3(lcWrap_0) , float3(lSss_0) );

#line 1581
                    }

#line 1587
                    float3 lSpec_3 = lSpec_2 + (&l_3)->specular_0 * liRad_0 * float3(_S384) ;

#line 1587
                    lSpec_0 = lDirect_0 + (&l_3)->diffuse_0 * liRad_0 * float3(dTr_0) ;

#line 1587
                    lSpec_1 = lSpec_3;

#line 1568
                }
                else
                {

#line 1568
                    lSpec_0 = lDirect_0;

#line 1568
                    lSpec_1 = lSpec_2;

#line 1568
                }

#line 1568
                lDirect_0 = lSpec_0;

#line 1568
                lSpec_0 = lSpec_1;

#line 1533
                li_0 = li_0 + 1U;

#line 1533
                lSpec_2 = lSpec_0;

#line 1533
            }

#line 1590
            if(_S312)
            {

#line 1590
                _S152 = true;

#line 1590
            }
            else
            {

#line 1590
                _S152 = hasSssVol_0;

#line 1590
            }

#line 1590
            if(_S152)
            {

#line 1590
                if(hasEnv_0)
                {

#line 1590
                    _S153 = true;

#line 1590
                }
                else
                {

#line 1590
                    _S153 = any(sky_0 > (float3(0.0f) ));

#line 1590
                }

#line 1590
            }
            else
            {

#line 1590
                _S153 = false;

#line 1590
            }

#line 1590
            if(_S153)
            {
                if(_S312)
                {

#line 1592
                    dist_0 = _S311;

#line 1592
                }
                else
                {

#line 1592
                    dist_0 = 0.75f;

#line 1592
                }

                if(hasEnv_0)
                {

#line 1594
                    float3 _S387 = envRadiance_0(lNsss_0, &kernelContext_24);

#line 1594
                    float3 _S388 = float3(0.5f)  * _S387;

#line 1594
                    float3 _S389 = envRadiance_0(normalize(lNsss_0 + lT_0), &kernelContext_24);

#line 1594
                    float3 _S390 = float3(0.25f) ;

#line 1594
                    float3 _S391 = _S388 + _S390 * _S389;

#line 1594
                    float3 _S392 = envRadiance_0(normalize(lNsss_0 + lB_0), &kernelContext_24);

#line 1594
                    wi_1 = _S391 + _S390 * _S392;

#line 1594
                }
                else
                {

#line 1594
                    wi_1 = sky_0;

#line 1594
                }

                if(hasEnv_0)
                {

#line 1596
                    float3 _S393 = envRadiance_0(reflect(- wo_0, lN_2), &kernelContext_24);

#line 1596
                    liRad_0 = _S393;

#line 1596
                }
                else
                {

#line 1596
                    liRad_0 = sky_0;

#line 1596
                }

                float3 lkS_0 = clamp(schlick_0(mix(float3(lFSel_0) , lAlb_1, float3(lMetal_0) ), _S371) * float3((1.0f - lRough_0 * 0.64999997615814209f))  + float3((&lSurf_0)->coatP_0) , _S216, _S226);

                float3 _S394 = float3(dist_0)  * float3(((1.0f - lMetal_0) * (1.0f - lTrans_0) * (1.0f - lFSel_0)))  * lAlb_1 * wi_1;
                if(_S312)
                {

#line 1601
                    lSpec_0 = lSpec_2 + float3(dist_0)  * lkS_0 * liRad_0;

#line 1601
                }
                else
                {

#line 1601
                    lSpec_0 = lSpec_2;

#line 1601
                }

#line 1601
                wi_1 = _S394;

#line 1590
            }
            else
            {

#line 1590
                wi_1 = _S216;

#line 1590
                lSpec_0 = lSpec_2;

#line 1590
            }

#line 1605
            float3 wL_0 = remain_1 * float3(opL_2) ;
            float3 directDiffuse_4 = directDiffuse_2 + wL_0 * lDirect_0;
            float3 indirectDiffuse_4 = indirectDiffuse_2 + wL_0 * wi_1;
            float3 specular_9 = specular_3 + wL_0 * lSpec_0;
            float3 emission_5 = emission_3 + wL_0 * lEmit_0;
            float3 remain_3 = remain_1 * float3((1.0f - opL_2)) ;

            if(!hasSssVol_0)
            {

#line 1612
                if(opL_2 >= 0.34999999403953552f)
                {

#line 1612
                    _S154 = true;

#line 1612
                }
                else
                {

#line 1612
                    _S154 = lVolDens_0 > 0.0f;

#line 1612
                }

#line 1612
            }
            else
            {

#line 1612
                _S154 = false;

#line 1612
            }

#line 1612
            bool promotedGuide_0;

#line 1612
            bool hasTexturedRM_1;

#line 1612
            if(_S154)
            {
                float lDepth_0 = max(curT_0, 0.0f) * - camDir_1.z;
                if(_S369)
                {

#line 1615
                    liRad_0 = normalize(mix(lN_2, lN_0, float3(clamp(lSss_0 * 0.64999997615814209f, 0.0f, 0.75f)) ));

#line 1615
                }
                else
                {

#line 1615
                    liRad_0 = lN_2;

#line 1615
                }
                float3 compAlb_0 = mix(lAlb_1, albedo_2, _S327);
                *((&kernelContext_24)->albedoDepth_0+_S245) = compAlb_0.x;
                *((&kernelContext_24)->albedoDepth_0+_S246) = compAlb_0.y;
                *((&kernelContext_24)->albedoDepth_0+_S247) = compAlb_0.z;
                *((&kernelContext_24)->albedoDepth_0+_S248) = lDepth_0;
                (&kernelContext_24)->texGuideOut_0.write(float4(liRad_0, lDepth_0),_S250);
                uint _S395 = lInstIdx_0 + 1U;

#line 1622
                uint _S396 = lMatIdx_0 + 1U;

#line 1622
                (&kernelContext_24)->texIdsOut_0.write(uint4(_S395, _S396, int(0), int(0)),_S250);
                if(fullGbuf_0)
                {
                    uint _S397 = 3U * pixel_2;

#line 1625
                    *((&kernelContext_24)->normalsOut_0+_S397) = liRad_0.x;
                    *((&kernelContext_24)->normalsOut_0+(_S397 + 1U)) = liRad_0.y;
                    *((&kernelContext_24)->normalsOut_0+(_S397 + 2U)) = liRad_0.z;
                    *((&kernelContext_24)->objectIds_0+pixel_2) = _S395;
                    *((&kernelContext_24)->materialIds_0+pixel_2) = _S396;

#line 1623
                }

#line 1632
                if(lVolDens_0 > 0.0f)
                {

#line 1632
                    sssDiffMax_0 = lum_0(wL_0 / float3(max(opL_2, 0.0010000000474974513f)) );

#line 1632
                }
                else
                {

#line 1632
                    sssDiffMax_0 = lum_0(wL_0);

#line 1632
                }

#line 1632
                promotedGuide_0 = true;

#line 1632
                dist_0 = sssDiffMax_0;

#line 1632
                lcWrap_0 = lRough_0;

#line 1632
                lLift_0 = lMetal_0;

#line 1632
                hasTexturedRM_1 = true;

#line 1612
            }
            else
            {

#line 1612
                promotedGuide_0 = hasSssVol_0;

#line 1612
                dist_0 = cWrap_0;

#line 1612
                lcWrap_0 = visLit_1;

#line 1612
                lLift_0 = visTotal_1;

#line 1612
                hasTexturedRM_1 = hasTexturedRM_0;

#line 1612
            }

#line 1612
            bool _S398;

#line 1638
            if(lVolDens_0 > 0.0f)
            {

#line 1638
                _S398 = lOut_0;

#line 1638
            }
            else
            {

#line 1638
                _S398 = false;

#line 1638
            }

#line 1638
            bool _S399;

#line 1638
            if(_S398)
            {

#line 1638
                _S399 = opL_2 < 0.99500000476837158f;

#line 1638
            }
            else
            {

#line 1638
                _S399 = false;

#line 1638
            }

#line 1638
            bool inWater_2;

#line 1638
            if(_S399)
            {

                float3 _S400 = ((_S226 - lVolAbs_0) * _S331 + _S332) * float3(lVolDens_0) ;

#line 1641
                sli_0 = 0U;

                for(;;)
                {

#line 1643
                    if(sli_0 < _S276)
                    {
                    }
                    else
                    {

#line 1643
                        liRad_0 = _S216;

#line 1643
                        break;
                    }
                    uint so_1 = sli_0 * 16U;
                    if((&kernelContext_24)->lights_0[so_1] == 1U)
                    {
                        float3 sWi_1 = - normalize(float3((as_type<float>(((&kernelContext_24)->lights_0[so_1 + 5U]))), (as_type<float>(((&kernelContext_24)->lights_0[so_1 + 6U]))), (as_type<float>(((&kernelContext_24)->lights_0[so_1 + 7U])))));
                        float _S401 = sWi_1.y;

#line 1649
                        if(_S401 > 0.0f)
                        {

#line 1649
                            float _S402 = shadowTransmittance_0(lP_0 + lNout_0 * float3(0.0020000000949949026f) , sWi_1, 1.00000001504746622e+30f, &kernelContext_24);

#line 1649
                            liRad_0 = clamp(float3((as_type<float>(((&kernelContext_24)->lights_0[so_1 + 1U]))), (as_type<float>(((&kernelContext_24)->lights_0[so_1 + 2U]))), (as_type<float>(((&kernelContext_24)->lights_0[so_1 + 3U])))) * float3((as_type<float>(((&kernelContext_24)->lights_0[so_1 + 4U]))))  * float3((0.012000000104308128f * _S401 * _S402)) , _S216, float3(0.2800000011920929f) );

#line 1649
                        }
                        else
                        {

#line 1649
                            liRad_0 = _S216;

#line 1649
                        }

#line 1655
                        break;
                    }

#line 1643
                    sli_0 = sli_0 + 1U;

#line 1643
                }

#line 1658
                if(hasEnv_0)
                {

#line 1658
                    float3 _S403 = envRadiance_0(float3(0.0f, 1.0f, 0.0f), &kernelContext_24);

#line 1658
                    ns_0 = _S403;

#line 1658
                }
                else
                {

#line 1658
                    ns_0 = sky_0;

#line 1658
                }

#line 1658
                float3 _S404 = lVolAbs_0 * (_S337 * ns_0 + liRad_0);

#line 1658
                inWater_2 = true;

#line 1658
                liRad_0 = _S404;

#line 1658
                lSpec_1 = _S400;

#line 1638
            }
            else
            {

#line 1638
                inWater_2 = inWater_1;

#line 1638
                liRad_0 = waterBodyColor_0;

#line 1638
                lSpec_1 = waterSigmaA_0;

#line 1638
            }

#line 1660
            if(opL_2 >= 0.99500000476837158f)
            {

#line 1660
                cWrap_0 = dist_0;

#line 1660
                visLit_1 = lcWrap_0;

#line 1660
                visTotal_1 = lLift_0;

#line 1660
                hasTexturedRM_0 = hasTexturedRM_1;

#line 1660
                directDiffuse_2 = directDiffuse_4;

#line 1660
                directDiffuse_1 = indirectDiffuse_4;

#line 1660
                specular_3 = specular_9;

#line 1660
                emission_3 = emission_5;
                break;
            }

#line 1661
            inWater_0 = inWater_2;

#line 1661
            waterBodyColor_0 = liRad_0;

#line 1661
            hasSssVol_0 = promotedGuide_0;

#line 1661
            waterSigmaA_0 = lSpec_1;

#line 1661
            cWrap_0 = dist_0;

#line 1661
            visLit_1 = lcWrap_0;

#line 1661
            visTotal_1 = lLift_0;

#line 1661
            hasTexturedRM_0 = hasTexturedRM_1;

#line 1661
            remain_0 = remain_3;

#line 1661
            directDiffuse_1 = indirectDiffuse_4;

#line 1661
            emission_3 = emission_5;

#line 1661
            directDiffuse_2 = directDiffuse_4;

#line 1661
            specular_3 = specular_9;

#line 1340
            uint _S349 = layer_1 + 1U;

#line 1340
            curOrg_0 = _S345;

#line 1340
            layer_1 = _S349;

#line 1340
            visRatio_0 = curT_0;

#line 1340
        }

#line 1290
    }
    else
    {

#line 1290
        cWrap_0 = 1.0f;

#line 1290
        visLit_1 = rough_1;

#line 1290
        visTotal_1 = metallic_2;

#line 1290
        hasTexturedRM_0 = _S227;

#line 1290
        emission_3 = emission_2;

#line 1290
    }

#line 1665
    float3 total_0 = directDiffuse_2 + directDiffuse_1 + specular_3 + emission_3;
    uint _S405 = 3U * pixel_2;

#line 1666
    *((&kernelContext_24)->beautyOut_0+_S405) = total_0.x;
    *((&kernelContext_24)->beautyOut_0+(_S405 + 1U)) = total_0.y;
    *((&kernelContext_24)->beautyOut_0+(_S405 + 2U)) = total_0.z;
    if(visTotal_2 > 9.99999997475242708e-07f)
    {

#line 1669
        visRatio_0 = clamp(visLit_2 / visTotal_2, 0.0f, 1.0f);

#line 1669
    }
    else
    {

#line 1669
        visRatio_0 = 1.0f;

#line 1669
    }
    (&kernelContext_24)->texDirectOut_0.write(float4(directDiffuse_2, visRatio_0),_S250);
    (&kernelContext_24)->texIndirectOut_0.write(float4(directDiffuse_1, cWrap_0),_S250);
    (&kernelContext_24)->texSpecOut_0.write(float4(specular_3, packRoughMetal_0(visLit_1, visTotal_1, hasTexturedRM_0)),_S250);
    (&kernelContext_24)->texEmissiveOut_0.write(float4(emission_3, 0.0f),_S250);

    if(writeLightingCompiled_0)
    {
    }
    else
    {

#line 1675
        writeLighting_0 = false;

#line 1675
    }

#line 1675
    if(writeLighting_0)
    {
        uint slotMask_1 = ((&kernelContext_24)->params_0[47U] >> 8U) & 15U;

#line 1677
        thread array<SlotAccum_0, int(4)> _S406 = slots_2;

#line 1677
        writeLightingFull_0(pixel_2, directDiffuse_2, directDiffuse_1, specular_3, emission_3, visLit_2, visTotal_2, &_S406, slotMask_1, &kernelContext_24);

#line 1675
    }

#line 1680
    return;
}

