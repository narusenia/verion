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
            

#line 20 "shaders/aerion/resolve_direct.slang"
constant bool fc_hasTranslucentCompiled_0 [[function_constant(1)]];
constant bool hasTranslucentCompiled_0 = is_function_constant_defined(fc_hasTranslucentCompiled_0) ? fc_hasTranslucentCompiled_0 : true;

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


#line 32 "shaders/aerion/resolve_direct.slang"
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
    packed_float4 device* albedoDepth_0;
    float device* motionOut_0;
    float device* normalsOut_0;
    uint device* objectIds_0;
    uint device* materialIds_0;
    float device* coverage_0;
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


#line 64
float pf_0(uint i_0, KernelContext_0 thread* kernelContext_0)
{

#line 64
    return (as_type<float>((kernelContext_0->params_0[i_0])));
}


#line 143
float3 pixelRay_0(float2 px_0, uint w_0, uint h_0, float t_0, float aspect_0, bool isOrtho_0, float3 thread* org_0, float3 thread* camDir_0, KernelContext_0 thread* kernelContext_1)
{
    float _S1 = 2.0f * px_0.x / float(w_0) - 1.0f;

#line 145
    float _S2 = pf_0(17U, kernelContext_1);

#line 145
    float u_0 = (_S1 + _S2) * aspect_0 * t_0;
    float _S3 = 1.0f - 2.0f * px_0.y / float(h_0);

#line 146
    float _S4 = pf_0(18U, kernelContext_1);

#line 146
    float v_0 = (_S3 + _S4) * t_0;

#line 146
    float3 _S5;
    if(isOrtho_0)
    {

#line 147
        _S5 = float3(0.0f, 0.0f, -1.0f);

#line 147
    }
    else
    {

#line 147
        _S5 = normalize(float3(u_0, v_0, -1.0f));

#line 147
    }

#line 147
    *camDir_0 = _S5;
    if(isOrtho_0)
    {

#line 148
        _S5 = float3(u_0, v_0, 0.0f);

#line 148
    }
    else
    {

#line 148
        _S5 = float3(0.0f) ;

#line 148
    }
    thread float3 worldDir_0;

#line 149
    uint r_0 = 0U;
    for(;;)
    {

#line 150
        if(r_0 < 3U)
        {
        }
        else
        {

#line 150
            break;
        }
        uint o_0 = 21U + 4U * r_0;

#line 152
        uint _S6 = r_0;

#line 152
        float _S7 = pf_0(o_0, kernelContext_1);
        float _S8 = _S7 * (*camDir_0).x;

#line 153
        uint _S9 = o_0 + 1U;

#line 153
        float _S10 = pf_0(_S9, kernelContext_1);

#line 153
        float _S11 = _S8 + _S10 * (*camDir_0).y;

#line 153
        uint _S12 = o_0 + 2U;

#line 153
        float _S13 = pf_0(_S12, kernelContext_1);

#line 153
        worldDir_0[_S6] = _S11 + _S13 * (*camDir_0).z;

#line 153
        uint _S14 = r_0;

#line 153
        float _S15 = pf_0(o_0, kernelContext_1);
        float _S16 = _S15 * _S5.x;

#line 154
        float _S17 = pf_0(_S9, kernelContext_1);

#line 154
        float _S18 = _S16 + _S17 * _S5.y;

#line 154
        float _S19 = pf_0(_S12, kernelContext_1);

#line 154
        float _S20 = _S18 + _S19 * _S5.z;

#line 154
        float _S21 = pf_0(o_0 + 3U, kernelContext_1);

#line 154
        (*org_0)[_S14] = _S20 + _S21;

#line 150
        r_0 = r_0 + 1U;

#line 150
    }

#line 156
    return normalize(worldDir_0);
}


#line 179
float2 projectPrevDir_0(float3 worldDir_1, float w_1, float h_1, float aspect_1, float2 curPx_0, KernelContext_0 thread* kernelContext_2)
{
    if((kernelContext_2->params_0[58U] & 2U) != 0U)
    {

#line 182
        return float2(0.0f, 0.0f);
    }

#line 183
    thread float3 pc_0;

#line 183
    uint r_1 = 0U;
    for(;;)
    {

#line 184
        if(r_1 < 3U)
        {
        }
        else
        {

#line 184
            break;
        }
        uint o_1 = 33U + 4U * r_1;

#line 186
        uint _S22 = r_1;

#line 186
        float _S23 = pf_0(o_1, kernelContext_2);
        float _S24 = _S23 * worldDir_1.x;

#line 187
        float _S25 = pf_0(o_1 + 1U, kernelContext_2);

#line 187
        float _S26 = _S24 + _S25 * worldDir_1.y;

#line 187
        float _S27 = pf_0(o_1 + 2U, kernelContext_2);

#line 187
        pc_0[_S22] = _S26 + _S27 * worldDir_1.z;

#line 184
        r_1 = r_1 + 1U;

#line 184
    }

#line 189
    if((pc_0.z) >= -9.99999997475242708e-07f)
    {

#line 190
        return float2(0.0f, 0.0f);
    }

#line 190
    float _S28 = pf_0(13U, kernelContext_2);


    float v_1 = pc_0.y / - pc_0.z;
    float _S29 = pc_0.x / - pc_0.z / (aspect_1 * _S28);

#line 194
    float _S30 = pf_0(19U, kernelContext_2);

#line 194
    float ndcX_0 = _S29 - _S30;
    float _S31 = v_1 / _S28;

#line 195
    float _S32 = pf_0(20U, kernelContext_2);

    return float2(0.5f * (ndcX_0 + 1.0f) * w_1, 0.5f * (1.0f - (_S31 - _S32)) * h_1) - curPx_0;
}


#line 274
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

#line 287
    float fy_0 = clamp(acos(clamp(d_0.y, -1.0f, 1.0f)) / 3.1415927410125732f * float(h_2) - 0.5f, 0.0f, float(_S33));

    int _S34 = int(w_2);

#line 289
    int _S35 = int(floor(fx_0)) % _S34;

#line 289
    int _S36 = (_S35 + _S34) % _S34;

#line 289
    uint x0_0 = uint(_S36);
    uint x1_0 = (x0_0 + 1U) % w_2;
    uint _S37 = min(uint(floor(fy_0)), _S33);
    uint _S38 = min(_S37 + 1U, _S33);
    float tx_0 = fract(fx_0);
    float ty_0 = fy_0 - float(_S37);

#line 294
    float3 _S39 = envTexel_0(x0_0, _S37, kernelContext_4);

#line 294
    float3 _S40 = envTexel_0(x1_0, _S37, kernelContext_4);
    float3 _S41 = float3(tx_0) ;

#line 295
    float3 c0_0 = mix(_S39, _S40, _S41);

#line 295
    float3 _S42 = envTexel_0(x0_0, _S38, kernelContext_4);

#line 295
    float3 _S43 = envTexel_0(x1_0, _S38, kernelContext_4);

    return mix(c0_0, mix(_S42, _S43, _S41), float3(ty_0) );
}


#line 607
void writeLightingZero_0(uint pixel_0, float3 emission_0, KernelContext_0 thread* kernelContext_5)
{
    uint lo_0 = 89U * pixel_0;

#line 609
    uint i_2 = 0U;
    for(;;)
    {

#line 610
        if(i_2 < 12U)
        {
        }
        else
        {

#line 610
            break;
        }

#line 611
        *(kernelContext_5->lightingOut_0+(lo_0 + i_2)) = 0.0f;

#line 610
        i_2 = i_2 + 1U;

#line 610
    }

    *(kernelContext_5->lightingOut_0+(lo_0 + 12U)) = emission_0.x;
    *(kernelContext_5->lightingOut_0+(lo_0 + 13U)) = emission_0.y;
    *(kernelContext_5->lightingOut_0+(lo_0 + 14U)) = emission_0.z;

#line 614
    i_2 = 15U;
    for(;;)
    {

#line 615
        if(i_2 < 89U)
        {
        }
        else
        {

#line 615
            break;
        }

#line 616
        *(kernelContext_5->lightingOut_0+(lo_0 + i_2)) = 0.0f;

#line 615
        i_2 = i_2 + 1U;

#line 615
    }

    return;
}


#line 71
struct InstXform_0
{
    float4 r0_0;
    float4 r1_0;
    float4 r2_0;
};


#line 85
InstXform_0 loadInstXform_0(uint base_0, KernelContext_0 thread* kernelContext_6)
{
    thread InstXform_0 xf_0;
    (&xf_0)->r0_0 = float4((as_type<float>((kernelContext_6->instances_0[base_0]))), (as_type<float>((kernelContext_6->instances_0[base_0 + 1U]))), (as_type<float>((kernelContext_6->instances_0[base_0 + 2U]))), (as_type<float>((kernelContext_6->instances_0[base_0 + 3U]))));
    (&xf_0)->r1_0 = float4((as_type<float>((kernelContext_6->instances_0[base_0 + 4U]))), (as_type<float>((kernelContext_6->instances_0[base_0 + 5U]))), (as_type<float>((kernelContext_6->instances_0[base_0 + 6U]))), (as_type<float>((kernelContext_6->instances_0[base_0 + 7U]))));
    (&xf_0)->r2_0 = float4((as_type<float>((kernelContext_6->instances_0[base_0 + 8U]))), (as_type<float>((kernelContext_6->instances_0[base_0 + 9U]))), (as_type<float>((kernelContext_6->instances_0[base_0 + 10U]))), (as_type<float>((kernelContext_6->instances_0[base_0 + 11U]))));
    return xf_0;
}


#line 67
float3 vertexPos_0(uint v_2, KernelContext_0 thread* kernelContext_7)
{

#line 67
    uint _S44 = 3U * v_2;

#line 67
    return float3(kernelContext_7->positions_0[_S44], kernelContext_7->positions_0[_S44 + 1U], kernelContext_7->positions_0[_S44 + 2U]);
}


#line 94
float3 xformPoint_0(const InstXform_0 thread* xf_1, float3 p_0)
{
    return float3(dot(xf_1->r0_0.xyz, p_0) + xf_1->r0_0.w, dot(xf_1->r1_0.xyz, p_0) + xf_1->r1_0.w, dot(xf_1->r2_0.xyz, p_0) + xf_1->r2_0.w);
}


#line 200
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

#line 224
    float b1_0;

#line 224
    float b2_0;
    if(sum_0 > 1.0f)
    {

        float b2_1 = _S46 / sum_0;

#line 228
        b1_0 = _S45 / sum_0;

#line 228
        b2_0 = b2_1;

#line 225
    }
    else
    {

#line 225
        b1_0 = _S45;

#line 225
        b2_0 = _S46;

#line 225
    }

#line 230
    return float2(b1_0, b2_0);
}


#line 69
float3 vertexNormal_0(uint v_4, KernelContext_0 thread* kernelContext_8)
{

#line 69
    uint _S47 = 3U * v_4;

#line 69
    return float3(kernelContext_8->vnormals_0[_S47], kernelContext_8->vnormals_0[_S47 + 1U], kernelContext_8->vnormals_0[_S47 + 2U]);
}


#line 78
struct NormalXform_0
{
    float3 c0_1;
    float3 c1_0;
    float3 c2_0;
};


#line 102
NormalXform_0 makeNormalXform_0(const InstXform_0 thread* xf_2)
{
    float3 _S48 = xf_2->r1_0.xyz;

#line 104
    float3 _S49 = xf_2->r2_0.xyz;

#line 104
    float3 c0_2 = cross(_S48, _S49);
    float3 _S50 = xf_2->r0_0.xyz;

#line 105
    float s_1;

#line 105
    if((dot(_S50, c0_2)) < 0.0f)
    {

#line 105
        s_1 = -1.0f;

#line 105
    }
    else
    {

#line 105
        s_1 = 1.0f;

#line 105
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


#line 68
float3 prevVertexPos_0(uint v_5, KernelContext_0 thread* kernelContext_9)
{

#line 68
    uint _S51 = 3U * v_5;

#line 68
    return float3(kernelContext_9->prevPositions_0[_S51], kernelContext_9->prevPositions_0[_S51 + 1U], kernelContext_9->prevPositions_0[_S51 + 2U]);
}


#line 123
float3 prevTransformPoint_0(uint instIdx_0, float3 p_1, KernelContext_0 thread* kernelContext_10)
{
    uint _S52 = instIdx_0 * 12U;
    thread float3 r_2;

#line 126
    uint row_0 = 0U;
    for(;;)
    {

#line 127
        if(row_0 < 3U)
        {
        }
        else
        {

#line 127
            break;
        }
        uint o_3 = _S52 + 4U * row_0;
        r_2[row_0] = kernelContext_10->prevInstances_0[o_3] * p_1.x + kernelContext_10->prevInstances_0[o_3 + 1U] * p_1.y + kernelContext_10->prevInstances_0[o_3 + 2U] * p_1.z + kernelContext_10->prevInstances_0[o_3 + 3U];

#line 127
        row_0 = row_0 + 1U;

#line 127
    }

#line 135
    return r_2;
}


#line 159
float2 projectPrevPoint_0(float3 pPrevWorld_0, float w_3, float h_4, float aspect_2, float2 curPx_1, KernelContext_0 thread* kernelContext_11)
{
    bool prevOrtho_0 = (kernelContext_11->params_0[58U] & 2U) != 0U;
    thread float3 pc_1;

#line 162
    uint r_3 = 0U;
    for(;;)
    {

#line 163
        if(r_3 < 3U)
        {
        }
        else
        {

#line 163
            break;
        }
        uint o_4 = 33U + 4U * r_3;

#line 165
        uint _S53 = r_3;

#line 165
        float _S54 = pf_0(o_4, kernelContext_11);
        float _S55 = _S54 * pPrevWorld_0.x;

#line 166
        float _S56 = pf_0(o_4 + 1U, kernelContext_11);

#line 166
        float _S57 = _S55 + _S56 * pPrevWorld_0.y;

#line 166
        float _S58 = pf_0(o_4 + 2U, kernelContext_11);

#line 166
        float _S59 = _S57 + _S58 * pPrevWorld_0.z;

#line 166
        float _S60 = pf_0(o_4 + 3U, kernelContext_11);

#line 166
        pc_1[_S53] = _S59 + _S60;

#line 163
        r_3 = r_3 + 1U;

#line 163
    }

#line 168
    if((pc_1.z) >= -9.99999997475242708e-07f)
    {

#line 169
        return float2(0.0f, 0.0f);
    }

#line 169
    float _S61 = pf_0(13U, kernelContext_11);

#line 169
    float u_2;

    if(prevOrtho_0)
    {

#line 171
        u_2 = pc_1.x;

#line 171
    }
    else
    {

#line 171
        u_2 = pc_1.x / - pc_1.z;

#line 171
    }

#line 171
    float v_6;
    if(prevOrtho_0)
    {

#line 172
        v_6 = pc_1.y;

#line 172
    }
    else
    {

#line 172
        v_6 = pc_1.y / - pc_1.z;

#line 172
    }
    float _S62 = u_2 / (aspect_2 * _S61);

#line 173
    float _S63 = pf_0(19U, kernelContext_11);

#line 173
    float ndcX_1 = _S62 - _S63;
    float _S64 = v_6 / _S61;

#line 174
    float _S65 = pf_0(20U, kernelContext_11);

    return float2(0.5f * (ndcX_1 + 1.0f) * w_3, 0.5f * (1.0f - (_S64 - _S65)) * h_4) - curPx_1;
}


#line 392
void basis_0(float3 n_1, float3 thread* t_2, float3 thread* b_1)
{
    float _S66 = n_1.z;

#line 394
    float s_2;

#line 394
    if(_S66 >= 0.0f)
    {

#line 394
        s_2 = 1.0f;

#line 394
    }
    else
    {

#line 394
        s_2 = -1.0f;

#line 394
    }
    float a_1 = -1.0f / (s_2 + _S66);
    float _S67 = n_1.x;

#line 396
    float _S68 = n_1.y;

#line 396
    float k_0 = _S67 * _S68 * a_1;
    *t_2 = float3(1.0f + s_2 * _S67 * _S67 * a_1, s_2 * k_0, - s_2 * _S67);
    *b_1 = float3(k_0, s_2 + _S68 * _S68 * a_1, - _S68);
    return;
}


#line 381
float fresnelDielectric_0(float cosi_0, float eta_0)
{
    float s2_0 = (1.0f - cosi_0 * cosi_0) / (eta_0 * eta_0);
    if(s2_0 >= 1.0f)
    {

#line 385
        return 1.0f;
    }

#line 386
    float cost_0 = sqrt(max(1.0f - s2_0, 0.0f));
    float _S69 = eta_0 * cost_0;

#line 387
    float rs_0 = (cosi_0 - _S69) / (cosi_0 + _S69);
    float _S70 = eta_0 * cosi_0;

#line 388
    float rp_0 = (_S70 - cost_0) / (_S70 + cost_0);
    return 0.5f * (rs_0 * rs_0 + rp_0 * rp_0);
}


#line 233
float albedoAt_0(uint i_3, KernelContext_0 thread* kernelContext_12)
{

#line 233
    return (as_type<float>((kernelContext_12->lights_0[kernelContext_12->params_0[5U] * 20U + i_3])));
}


#line 415
float sheenAlbedo_0(float cosO_0, float r_4, KernelContext_0 thread* kernelContext_13)
{
    float x_1 = clamp(cosO_0, 0.0f, 1.0f) * 15.0f;
    float y_0 = clamp(r_4, 0.0f, 1.0f) * 15.0f;
    uint _S71 = min(uint(x_1), 14U);
    uint _S72 = min(uint(y_0), 14U);
    float fx_1 = x_1 - float(_S71);
    float fy_1 = y_0 - float(_S72);
    uint o_5 = 1024U + _S72 * 16U + _S71;

#line 423
    float _S73 = albedoAt_0(o_5, kernelContext_13);

#line 423
    float _S74 = albedoAt_0(o_5 + 1U, kernelContext_13);
    float a_2 = mix(_S73, _S74, fx_1);
    uint _S75 = o_5 + 16U;

#line 425
    float _S76 = albedoAt_0(_S75, kernelContext_13);

#line 425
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


#line 234 "shaders/aerion/resolve_direct.slang"
uint recvMask_0(uint inst_0, KernelContext_0 thread* kernelContext_14)
{

#line 234
    return kernelContext_14->lights_0[kernelContext_14->params_0[5U] * 20U + 5888U + 2U * inst_0];
}


#line 300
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


#line 254
float iesFactor_0(uint po_0, float3 d_2, KernelContext_0 thread* kernelContext_15)
{

    float _S83 = dot(d_2, float3((as_type<float>((kernelContext_15->lights_0[po_0]))), (as_type<float>((kernelContext_15->lights_0[po_0 + 1U]))), (as_type<float>((kernelContext_15->lights_0[po_0 + 2U])))));
    float _S84 = dot(d_2, float3((as_type<float>((kernelContext_15->lights_0[po_0 + 3U]))), (as_type<float>((kernelContext_15->lights_0[po_0 + 4U]))), (as_type<float>((kernelContext_15->lights_0[po_0 + 5U])))));

    float th_0 = degrees_0(acos(clamp(- dot(d_2, float3((as_type<float>((kernelContext_15->lights_0[po_0 + 6U]))), (as_type<float>((kernelContext_15->lights_0[po_0 + 7U]))), (as_type<float>((kernelContext_15->lights_0[po_0 + 8U]))))), -1.0f, 1.0f)));

#line 260
    float ph_0;
    if((abs(_S83) + abs(_S84)) > 1.00000001168609742e-07f)
    {

#line 261
        ph_0 = degrees_0(atan2(_S84, _S83));

#line 261
    }
    else
    {

#line 261
        ph_0 = 0.0f;

#line 261
    }
    if(ph_0 < 0.0f)
    {

#line 262
        ph_0 = ph_0 + 360.0f;

#line 262
    }

    uint _S85 = min(uint(th_0), 179U);
    uint _S86 = min(uint(ph_0), 359U);
    float ft_0 = th_0 - float(_S85);

    uint t_3 = po_0 + 9U;
    uint _S87 = t_3 + _S86 * 181U + _S85;
    uint _S88 = t_3 + (_S86 + 1U) * 181U + _S85;
    return mix(mix((as_type<float>((kernelContext_15->lights_0[_S87]))), (as_type<float>((kernelContext_15->lights_0[_S87 + 1U]))), ft_0), mix((as_type<float>((kernelContext_15->lights_0[_S88]))), (as_type<float>((kernelContext_15->lights_0[_S88 + 1U]))), ft_0), ph_0 - float(_S86));
}


#line 518
float opacityAt_0(uint instIdx_1, uint prim_0, float2 bary_1, KernelContext_0 thread* kernelContext_16)
{
    uint _S89 = instIdx_1 * 16U;

#line 520
    uint mi_0 = kernelContext_16->instances_0[_S89 + 2U] * 56U;
    float op_0 = kernelContext_16->materials_0[mi_0 + 22U];
    uint tex_0 = uint(kernelContext_16->materials_0[mi_0 + 23U]);

#line 522
    bool _S90;
    if(tex_0 > 0U)
    {

#line 523
        _S90 = op_0 > 0.0f;

#line 523
    }
    else
    {

#line 523
        _S90 = false;

#line 523
    }

#line 523
    float op_1;

#line 523
    if(_S90)
    {
        uint tri_0 = kernelContext_16->instances_0[_S89 + 1U] + 3U * prim_0;
        uint vo_0 = kernelContext_16->instances_0[_S89];



        uint _S91 = 8U * (kernelContext_16->indices_0[tri_0] + vo_0);

#line 530
        float2 uv0_0 = float2(kernelContext_16->uvs_0[_S91], kernelContext_16->uvs_0[_S91 + 1U]);
        uint _S92 = 8U * (kernelContext_16->indices_0[tri_0 + 1U] + vo_0);
        uint _S93 = 8U * (kernelContext_16->indices_0[tri_0 + 2U] + vo_0);
        float2 uv_0 = uv0_0 + float2(bary_1.x)  * (float2(kernelContext_16->uvs_0[_S92], kernelContext_16->uvs_0[_S92 + 1U]) - uv0_0) + float2(bary_1.y)  * (float2(kernelContext_16->uvs_0[_S93], kernelContext_16->uvs_0[_S93 + 1U]) - uv0_0);

#line 533
        op_1 = op_0 * (((&kernelContext_16->texHeap_0->textures_0)->data_0[tex_0 - 1U]).sample((kernelContext_16->texHeap_0->linearSampler_0), (uv_0), level((0.0f)))).x;

#line 523
    }
    else
    {

#line 523
        op_1 = op_0;

#line 523
    }

#line 538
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


#line 541 "shaders/aerion/resolve_direct.slang"
float shadowTransmittance_0(float3 o_6, float3 d_3, float tmax_0, KernelContext_0 thread* kernelContext_17)
{

#line 541
    bool _S94;

    if(!hasTranslucentCompiled_0)
    {

#line 543
        _S94 = true;

#line 543
    }
    else
    {

#line 543
        _S94 = kernelContext_17->params_0[9U] == 0U;

#line 543
    }

#line 543
    float _S95;

#line 543
    if(_S94)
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

#line 553
            bool _S96 = ((&q_1)->next());

#line 553
            if(_S96)
            {
            }
            else
            {

#line 553
                break;
            }

#line 553
        }
        uint _S97 = (_slang_committed_intersection_type_to_uint((&q_1)->get_committed_intersection_type()));

#line 554
        if(_S97 == 1U)
        {

#line 554
            _S95 = 0.0f;

#line 554
        }
        else
        {

#line 554
            _S95 = 1.0f;

#line 554
        }

#line 554
        return _S95;
    }

#line 554
    uint layer_0 = 0U;

#line 554
    float3 _S98 = o_6;

#line 554
    _S95 = tmax_0;

#line 554
    float trans_0 = 1.0f;


    for(;;)
    {

#line 557
        if(layer_0 < 8U)
        {
        }
        else
        {

#line 557
            break;
        }
        thread RayDesc_0 ray_1;
        (&ray_1)->Origin_0 = _S98;
        (&ray_1)->Direction_0 = d_3;
        (&ray_1)->TMin_0 = 0.0f;
        (&ray_1)->TMax_0 = _S95;
        thread raytracing::intersection_query<raytracing::triangle_data, raytracing::instancing> q_2;
        (&q_2)->reset({ (ray_1.Origin_0), (ray_1.Direction_0), (ray_1.TMin_0), (ray_1.TMax_0) }, (kernelContext_17->scene_0), (16U), _slang_ray_flags_to_intersection_params((5U)));
        for(;;)
        {

#line 566
            bool _S99 = ((&q_2)->next());

#line 566
            if(_S99)
            {
            }
            else
            {

#line 566
                break;
            }

#line 566
        }
        uint _S100 = (_slang_committed_intersection_type_to_uint((&q_2)->get_committed_intersection_type()));

#line 567
        if(_S100 != 1U)
        {

#line 568
            return trans_0;
        }

#line 569
        uint _S101 = ((&q_2)->get_committed_instance_id());

#line 569
        uint _S102 = ((&q_2)->get_committed_primitive_id());

#line 569
        float2 _S103 = ((&q_2)->get_committed_triangle_barycentric_coord());

#line 569
        float _S104 = opacityAt_0(_S101, _S102, _S103, kernelContext_17);
        float trans_1 = trans_0 * (1.0f - clamp(_S104, 0.0f, 1.0f));
        if(trans_1 < 0.004999999888241291f)
        {

#line 572
            return 0.0f;
        }

#line 573
        float _S105 = ((&q_2)->get_committed_distance());

#line 573
        float adv_0 = _S105 + 9.9999997473787516e-05f;
        float3 _S106 = _S98 + d_3 * float3(adv_0) ;
        float _S107 = _S95 - adv_0;
        if(_S107 <= 0.0f)
        {

#line 577
            return trans_1;
        }

#line 557
        layer_0 = layer_0 + 1U;

#line 557
        _S98 = _S106;

#line 557
        _S95 = _S107;

#line 557
        trans_0 = trans_1;

#line 557
    }

#line 579
    return 0.0f;
}


#line 366
float DAniso_0(float3 h_5, float ax_0, float ay_0)
{
    float hx_0 = h_5.x / ax_0;
    float hy_0 = h_5.y / ay_0;
    float _S108 = h_5.z;

#line 370
    float d_4 = hx_0 * hx_0 + hy_0 * hy_0 + _S108 * _S108;
    return 1.0f / (3.1415927410125732f * ax_0 * ay_0 * d_4 * d_4);
}


#line 353
float G1Aniso_0(float3 v_7, float ax_1, float ay_1)
{
    float _S109 = max(abs(v_7.z), 9.9999997473787516e-06f);
    float _S110 = v_7.x;

#line 356
    float _S111 = v_7.y;

#line 356
    return 2.0f * _S109 / (_S109 + sqrt(ax_1 * ax_1 * _S110 * _S110 + ay_1 * ay_1 * _S111 * _S111 + _S109 * _S109));
}


#line 374
float3 schlick_0(float3 f0_0, float c_0)
{
    float m_0 = 1.0f - c_0;
    float m2_0 = m_0 * m_0;
    return f0_0 + (float3(1.0f)  - f0_0) * float3((m2_0 * m2_0 * m_0)) ;
}


#line 401
float ggxAlbedo_0(float cosO_1, float alpha_0, KernelContext_0 thread* kernelContext_18)
{
    float x_2 = clamp(cosO_1, 0.0f, 1.0f) * 31.0f;
    float y_1 = clamp(sqrt(alpha_0), 0.0f, 1.0f) * 31.0f;
    uint _S112 = min(uint(x_2), 30U);
    uint _S113 = min(uint(y_1), 30U);
    float fx_2 = x_2 - float(_S112);
    float fy_2 = y_1 - float(_S113);
    uint o_7 = _S113 * 32U + _S112;

#line 409
    float _S114 = albedoAt_0(o_7, kernelContext_18);

#line 409
    float _S115 = albedoAt_0(o_7 + 1U, kernelContext_18);
    float a_3 = mix(_S114, _S115, fx_2);
    uint _S116 = o_7 + 32U;

#line 411
    float _S117 = albedoAt_0(_S116, kernelContext_18);

#line 411
    float _S118 = albedoAt_0(_S116 + 1U, kernelContext_18);
    return mix(a_3, mix(_S117, _S118, fx_2), fy_2);
}


#line 438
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


#line 464
float3 multiscatterFactor_0(const Surface_0 thread* s_4, float cosO_2, KernelContext_0 thread* kernelContext_19)
{
    if(kernelContext_19->params_0[10U] == 0U)
    {

#line 467
        return float3(1.0f) ;
    }

#line 467
    float _S119 = ggxAlbedo_0(cosO_2, sqrt(0.5f * (s_4->alphaX_0 * s_4->alphaX_0 + s_4->alphaY_0 * s_4->alphaY_0)), kernelContext_19);

    float _S120 = max(_S119, 0.10000000149011612f);
    return float3(1.0f)  + s_4->albedo_0 * float3(((1.0f - _S120) / _S120)) ;
}


#line 429
float sheenCore_0(float woz_0, float wiz_0, float hz_0, float alpha_2)
{
    float invA_0 = 1.0f / alpha_2;



    return (2.0f + invA_0) * pow(max(1.0f - hz_0 * hz_0, 1.00000001168609742e-07f), 0.5f * invA_0) / 6.2831854820251465f * (1.0f / (4.0f * max(woz_0 + wiz_0 - woz_0 * wiz_0, 9.9999997473787516e-05f))) * wiz_0;
}


#line 359
float D_0(float hz_1, float alpha_3)
{
    float a2_0 = alpha_3 * alpha_3;
    float d_5 = hz_1 * hz_1 * (a2_0 - 1.0f) + 1.0f;
    return a2_0 / (3.1415927410125732f * d_5 * d_5);
}


#line 346
float G1_0(float cosT_0, float alpha_4)
{
    float a2_1 = alpha_4 * alpha_4;

    return 2.0f * cosT_0 / (cosT_0 + sqrt(a2_1 + (1.0f - a2_1) * (cosT_0 * cosT_0)));
}


#line 458
struct Lobes_0
{
    float3 diffuse_0;
    float3 specular_0;
};


#line 473
Lobes_0 evalLobes_0(const Surface_0 thread* s_5, float3 woL_0, float3 wiL_0, KernelContext_0 thread* kernelContext_20)
{
    float3 hh_0 = normalize(woL_0 + wiL_0);
    float _S121 = max(dot(woL_0, hh_0), 0.0f);
    float _S122 = woL_0.z;

#line 477
    float _S123 = 4.0f * _S122;

#line 477
    float core_0 = DAniso_0(hh_0, s_5->alphaX_0, s_5->alphaY_0) * G1Aniso_0(woL_0, s_5->alphaX_0, s_5->alphaY_0) * G1Aniso_0(wiL_0, s_5->alphaX_0, s_5->alphaY_0) / _S123;

#line 477
    float _S124 = s_5->transmission_0;

    thread Lobes_0 l_1;

#line 479
    bool outSide_0;

    if((s_5->transmission_0) > 0.0f)
    {

#line 481
        outSide_0 = (s_5->dispersion_0) > 9.9999997473787516e-05f;

#line 481
    }
    else
    {

#line 481
        outSide_0 = false;

#line 481
    }

#line 481
    float3 dielSpec_0;

#line 481
    if(outSide_0)
    {

#line 481
        float _S125 = s_5->ior_0;

        float h_6 = (s_5->ior_0 - 1.0f) * 0.02500000037252903f * s_5->dispersion_0;
        float _S126 = max(s_5->ior_0 - h_6, 1.0f);
        float _S127 = max(s_5->ior_0, 1.0f);
        float _S128 = max(s_5->ior_0 + h_6, 1.0f);
        if((s_5->eta_1) >= 1.0f)
        {

#line 487
            outSide_0 = true;

#line 487
        }
        else
        {

#line 487
            outSide_0 = _S125 <= 1.0f;

#line 487
        }

#line 487
        float _S129;

        if(outSide_0)
        {

#line 489
            _S129 = _S126;

#line 489
        }
        else
        {

#line 489
            _S129 = 1.0f / _S126;

#line 489
        }

#line 489
        float _S130 = fresnelDielectric_0(_S121, _S129);
        if(outSide_0)
        {

#line 490
            _S129 = _S127;

#line 490
        }
        else
        {

#line 490
            _S129 = 1.0f / _S127;

#line 490
        }

#line 490
        float _S131 = fresnelDielectric_0(_S121, _S129);
        if(outSide_0)
        {

#line 491
            _S129 = _S128;

#line 491
        }
        else
        {

#line 491
            _S129 = 1.0f / _S128;

#line 491
        }

#line 491
        dielSpec_0 = float3((1.0f - s_5->metallic_0))  * (float3(_S124)  * float3(_S130, _S131, fresnelDielectric_0(_S121, _S129)) + float3((1.0f - _S124))  * float3(fresnelDielectric_0(_S121, _S126), fresnelDielectric_0(_S121, _S127), fresnelDielectric_0(_S121, _S128))) * float3(core_0) ;

#line 481
    }
    else
    {

#line 481
        dielSpec_0 = float3(((1.0f - s_5->metallic_0) * (_S124 * fresnelDielectric_0(_S121, s_5->eta_1) + (1.0f - _S124) * fresnelDielectric_0(_S121, s_5->ior_0)) * core_0)) ;

#line 481
    }

#line 481
    float _S132 = s_5->metallic_0;

#line 481
    float3 _S133 = s_5->albedo_0;

#line 502
    float3 _S134 = float3(s_5->metallic_0)  * schlick_0(s_5->albedo_0, _S121);

#line 502
    float3 _S135 = multiscatterFactor_0(s_5, _S122, kernelContext_20);

#line 502
    (&l_1)->specular_0 = _S134 * _S135 * float3(core_0)  + dielSpec_0;
    float _S136 = wiL_0.z;

#line 503
    (&l_1)->diffuse_0 = float3(((1.0f - _S132) * (1.0f - _S124) * (1.0f - s_5->fSel_0)))  * _S133 * float3((_S136 / 3.1415927410125732f)) ;

#line 503
    float _S137 = s_5->sheenP_0;
    if((s_5->sheenP_0) > 0.0f)
    {

#line 504
        float3 _S138 = float3((1.0f - _S137)) ;

        (&l_1)->specular_0 = _S138 * (&l_1)->specular_0 + s_5->sheenColor_0 * float3(sheenCore_0(_S122, _S136, hh_0.z, s_5->sheenAlpha_0)) ;
        (&l_1)->diffuse_0 = (&l_1)->diffuse_0 * _S138;

#line 504
    }

#line 504
    float _S139 = s_5->coat_0;

#line 509
    if((s_5->coat_0) > 0.0f)
    {

#line 509
        float3 _S140 = float3((1.0f - s_5->coatP_0)) ;


        (&l_1)->specular_0 = _S140 * (&l_1)->specular_0 + float3((_S139 * fresnelDielectric_0(_S121, 1.5f) * (D_0(hh_0.z, s_5->coatAlpha_0) * G1_0(_S122, s_5->coatAlpha_0) * G1_0(_S136, s_5->coatAlpha_0) / _S123))) ;
        (&l_1)->diffuse_0 = (&l_1)->diffuse_0 * _S140;

#line 509
    }

#line 515
    return l_1;
}


#line 65
float lum_0(float3 c_1)
{

#line 65
    return dot(c_1, float3(0.2125999927520752f, 0.71520000696182251f, 0.072200000286102295f));
}


#line 582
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

#line 592
    bool _S141;

    if(any(isnan(u_4)))
    {

#line 594
        _S141 = true;

#line 594
    }
    else
    {

#line 594
        _S141 = any(isinf(u_4));

#line 594
    }

#line 594
    if(_S141)
    {

#line 594
        _S141 = true;

#line 594
    }
    else
    {

#line 594
        _S141 = any(isnan(s_7));

#line 594
    }

#line 594
    if(_S141)
    {

#line 594
        _S141 = true;

#line 594
    }
    else
    {

#line 594
        _S141 = any(isinf(s_7));

#line 594
    }

#line 594
    if(_S141)
    {

#line 595
        return;
    }

#line 596
    uint _S142 = min(slot_0, 3U);
    float w_5 = lum_0(u_4);
    float wd_0 = w_5 + lum_0(s_7);
    (&(*slots_0)[_S142])->u_3 = (&(*slots_0)[_S142])->u_3 + u_4;
    (&(*slots_0)[_S142])->w_4 = (&(*slots_0)[_S142])->w_4 + w_5;
    (&(*slots_0)[_S142])->wr_0 = (&(*slots_0)[_S142])->wr_0 + w_5 * r_5;
    (&(*slots_0)[_S142])->s_6 = (&(*slots_0)[_S142])->s_6 + s_7;
    (&(*slots_0)[_S142])->wdWi_0 = (&(*slots_0)[_S142])->wdWi_0 + float3(wd_0)  * wi_0;
    (&(*slots_0)[_S142])->wdLit_0 = (&(*slots_0)[_S142])->wdLit_0 + wd_0 * lit_0;
    return;
}


#line 236
uint emitterLightGroup_0(float packed_0)
{

#line 236
    return uint(floor(max(packed_0, 0.0f) * 0.5f)) & 7U;
}


#line 237
float emitterSpreadCos_0(float packed_1)
{

#line 237
    return packed_1 - float(emitterLightGroup_0(packed_1) * 2U);
}


#line 239
float areaSpreadFactor_0(float cosOut_0, float packed_2)
{
    float cosHalf_0 = emitterSpreadCos_0(packed_2);
    if(cosHalf_0 <= 0.0f)
    {

#line 243
        return 1.0f;
    }

#line 244
    if(cosOut_0 <= cosHalf_0)
    {

#line 245
        return 0.0f;
    }

    return saturate((cosOut_0 - cosHalf_0) / max(1.0f - cosHalf_0, 9.9999997473787516e-05f)) * (1.0f / max(1.0f - cosHalf_0 * cosHalf_0, 9.9999997473787516e-05f));
}


#line 326
uint sampleAlias_0(float device* table_0, uint base_1, uint n_4, float u_5)
{
    float x_3 = u_5 * float(n_4);
    uint _S143 = min(uint(x_3), n_4 - 1U);

    uint _S144 = base_1 + 2U * _S143;

#line 331
    uint _S145;

#line 331
    if((x_3 - float(_S143)) < table_0[_S144])
    {

#line 331
        _S145 = _S143;

#line 331
    }
    else
    {

#line 331
        _S145 = (as_type<uint>((table_0[_S144 + 1U])));

#line 331
    }

#line 331
    return _S145;
}


#line 118
float3 transformPoint_0(uint base_2, float3 p_4, KernelContext_0 thread* kernelContext_21)
{

#line 118
    InstXform_0 _S146 = loadInstXform_0(base_2, kernelContext_21);

#line 118
    thread InstXform_0 _S147 = _S146;

#line 118
    float3 _S148 = xformPoint_0(&_S147, p_4);

    return _S148;
}


#line 138
float3 transformNormal_0(uint base_3, float3 n_5, KernelContext_0 thread* kernelContext_22)
{

#line 138
    InstXform_0 _S149 = loadInstXform_0(base_3, kernelContext_22);

#line 138
    thread InstXform_0 _S150 = _S149;

#line 138
    NormalXform_0 _S151 = makeNormalXform_0(&_S150);

#line 138
    thread NormalXform_0 _S152 = _S151;

#line 138
    float3 _S153 = xformNormal_0(&_S152, n_5);

    return _S153;
}


#line 317
float packRoughMetal_0(float rough_0, float metallic_1, bool active_0)
{
    if(!active_0)
    {

#line 320
        return -1.0f;
    }

    return float(uint(clamp(saturate(metallic_1) * 31.0f + 0.5f, 0.0f, 31.0f)) * 64U + uint(clamp(sqrt(saturate(rough_0)) * 63.0f + 0.5f, 0.0f, 63.0f)));
}


#line 619
void writeLightingFull_0(uint pixel_1, float3 directDiffuse_0, float3 indirectDiffuse_0, float3 specular_1, float3 emission_1, float visLit_0, float visTotal_0, const array<SlotAccum_0, int(4)> thread* slots_1, uint slotMask_0, const array<float3, int(8)> thread* lightGroups_0, KernelContext_0 thread* kernelContext_23)
{

#line 631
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

#line 648
    uint slot_1 = 0U;
    for(;;)
    {

#line 649
        if(slot_1 < 4U)
        {
        }
        else
        {

#line 649
            break;
        }
        if((slotMask_0 & (1U << slot_1)) == 0U)
        {

#line 652
            slot_1 = slot_1 + 1U;

#line 649
            continue;
        }


        uint o_8 = lo_1 + 17U + 12U * slot_1;

#line 653
        uint _S154 = slot_1;

#line 653
        float3 _S155 = (&(*slots_1)[_S154])->u_3;
        *(kernelContext_23->lightingOut_0+o_8) = (&(*slots_1)[_S154])->u_3.x;
        *(kernelContext_23->lightingOut_0+(o_8 + 1U)) = _S155.y;
        *(kernelContext_23->lightingOut_0+(o_8 + 2U)) = _S155.z;
        *(kernelContext_23->lightingOut_0+(o_8 + 3U)) = (&(*slots_1)[_S154])->w_4;
        *(kernelContext_23->lightingOut_0+(o_8 + 4U)) = (&(*slots_1)[_S154])->wr_0;

#line 658
        float3 _S156 = (&(*slots_1)[_S154])->s_6;
        *(kernelContext_23->lightingOut_0+(o_8 + 5U)) = (&(*slots_1)[_S154])->s_6.x;
        *(kernelContext_23->lightingOut_0+(o_8 + 6U)) = _S156.y;
        *(kernelContext_23->lightingOut_0+(o_8 + 7U)) = _S156.z;

#line 661
        float3 _S157 = (&(*slots_1)[_S154])->wdWi_0;
        *(kernelContext_23->lightingOut_0+(o_8 + 8U)) = (&(*slots_1)[_S154])->wdWi_0.x;
        *(kernelContext_23->lightingOut_0+(o_8 + 9U)) = _S157.y;
        *(kernelContext_23->lightingOut_0+(o_8 + 10U)) = _S157.z;
        *(kernelContext_23->lightingOut_0+(o_8 + 11U)) = (&(*slots_1)[_S154])->wdLit_0;

#line 649
        slot_1 = slot_1 + 1U;

#line 649
    }

#line 649
    uint g_0 = 0U;

#line 667
    for(;;)
    {

#line 667
        if(g_0 < 8U)
        {
        }
        else
        {

#line 667
            break;
        }
        uint go_0 = lo_1 + 65U + g_0 * 3U;

#line 669
        float3 _S158 = (*lightGroups_0)[g_0];
        *(kernelContext_23->lightingOut_0+go_0) = (*lightGroups_0)[g_0].x;
        *(kernelContext_23->lightingOut_0+(go_0 + 1U)) = _S158.y;
        *(kernelContext_23->lightingOut_0+(go_0 + 2U)) = _S158.z;

#line 667
        g_0 = g_0 + 1U;

#line 667
    }

#line 674
    return;
}


[[kernel]] void resolve_direct(uint3 tid_0 [[thread_position_in_grid]], uint device* params_1 [[buffer(15)]], texture2d<uint, access::sample> vbuffer_1 [[texture(0)]], float device* envPixels_1 [[buffer(11)]], float device* beautyOut_1 [[buffer(16)]], texture2d<float, access::read_write> texDirectOut_1 [[texture(1)]], texture2d<float, access::read_write> texIndirectOut_1 [[texture(2)]], texture2d<float, access::read_write> texSpecOut_1 [[texture(3)]], texture2d<float, access::read_write> texEmissiveOut_1 [[texture(4)]], float device* lightingOut_1 [[buffer(17)]], texture2d<float, access::read_write> texGuideOut_1 [[texture(5)]], texture2d<uint, access::read_write> texIdsOut_1 [[texture(6)]], packed_float4 device* albedoDepth_1 [[buffer(19)]], float device* motionOut_1 [[buffer(23)]], float device* normalsOut_1 [[buffer(18)]], uint device* objectIds_1 [[buffer(20)]], uint device* materialIds_1 [[buffer(21)]], float device* coverage_1 [[buffer(22)]], float device* uvSdfOut_1 [[buffer(24)]], float device* tangentOut_1 [[buffer(25)]], uint device* instances_1 [[buffer(5)]], uint device* indices_1 [[buffer(4)]], float device* positions_1 [[buffer(2)]], float device* materials_1 [[buffer(7)]], float device* uvs_1 [[buffer(12)]], float device* vnormals_1 [[buffer(13)]], TexHeap_default_0 constant* texHeap_1 [[buffer(0)]], float device* prevPositions_1 [[buffer(3)]], float device* prevInstances_1 [[buffer(6)]], float device* vfaceSdf_1 [[buffer(14)]], uint device* lights_1 [[buffer(8)]], metal::raytracing::acceleration_structure<metal::raytracing::instancing> scene_1 [[buffer(1)]], float device* emitters_1 [[buffer(9)]], float device* emitCdf_1 [[buffer(10)]])
{

#line 678
    bool _S159;

#line 678
    float dist_0;

#line 678
    float lcWrap_0;

#line 678
    float lLift_0;

#line 678
    float3 wi_1;

#line 678
    float3 liRad_0;

#line 678
    float3 lSpec_0;

#line 678
    float3 lSpec_1;

#line 678
    thread KernelContext_0 kernelContext_24;

#line 678
    (&kernelContext_24)->params_0 = params_1;

#line 678
    (&kernelContext_24)->vbuffer_0 = vbuffer_1;

#line 678
    (&kernelContext_24)->envPixels_0 = envPixels_1;

#line 678
    (&kernelContext_24)->beautyOut_0 = beautyOut_1;

#line 678
    (&kernelContext_24)->texDirectOut_0 = texDirectOut_1;

#line 678
    (&kernelContext_24)->texIndirectOut_0 = texIndirectOut_1;

#line 678
    (&kernelContext_24)->texSpecOut_0 = texSpecOut_1;

#line 678
    (&kernelContext_24)->texEmissiveOut_0 = texEmissiveOut_1;

#line 678
    (&kernelContext_24)->lightingOut_0 = lightingOut_1;

#line 678
    (&kernelContext_24)->texGuideOut_0 = texGuideOut_1;

#line 678
    (&kernelContext_24)->texIdsOut_0 = texIdsOut_1;

#line 678
    (&kernelContext_24)->albedoDepth_0 = albedoDepth_1;

#line 678
    (&kernelContext_24)->motionOut_0 = motionOut_1;

#line 678
    (&kernelContext_24)->normalsOut_0 = normalsOut_1;

#line 678
    (&kernelContext_24)->objectIds_0 = objectIds_1;

#line 678
    (&kernelContext_24)->materialIds_0 = materialIds_1;

#line 678
    (&kernelContext_24)->coverage_0 = coverage_1;

#line 678
    (&kernelContext_24)->uvSdfOut_0 = uvSdfOut_1;

#line 678
    (&kernelContext_24)->tangentOut_0 = tangentOut_1;

#line 678
    (&kernelContext_24)->instances_0 = instances_1;

#line 678
    (&kernelContext_24)->indices_0 = indices_1;

#line 678
    (&kernelContext_24)->positions_0 = positions_1;

#line 678
    (&kernelContext_24)->materials_0 = materials_1;

#line 678
    (&kernelContext_24)->uvs_0 = uvs_1;

#line 678
    (&kernelContext_24)->vnormals_0 = vnormals_1;

#line 678
    (&kernelContext_24)->texHeap_0 = texHeap_1;

#line 678
    (&kernelContext_24)->prevPositions_0 = prevPositions_1;

#line 678
    (&kernelContext_24)->prevInstances_0 = prevInstances_1;

#line 678
    (&kernelContext_24)->vfaceSdf_0 = vfaceSdf_1;

#line 678
    (&kernelContext_24)->lights_0 = lights_1;

#line 678
    (&kernelContext_24)->scene_0 = scene_1;

#line 678
    (&kernelContext_24)->emitters_0 = emitters_1;

#line 678
    (&kernelContext_24)->emitCdf_0 = emitCdf_1;

    uint w_6 = params_1[0U];
    uint h_7 = params_1[1U];
    uint _S160 = tid_0.x;

#line 682
    bool writeLighting_0;

#line 682
    if(_S160 >= w_6)
    {

#line 682
        writeLighting_0 = true;

#line 682
    }
    else
    {

#line 682
        writeLighting_0 = (tid_0.y) >= h_7;

#line 682
    }

#line 682
    if(writeLighting_0)
    {

#line 683
        return;
    }
    uint _S161 = tid_0.y;

#line 685
    uint pixel_2 = _S161 * w_6 + _S160;
    bool skipLighting_0 = ((&kernelContext_24)->params_0[47U] & 1U) != 0U;
    bool needExtra_0 = ((&kernelContext_24)->params_0[47U] & 2U) != 0U;
    bool skipAuxGbuf_0 = ((&kernelContext_24)->params_0[47U] & 8U) != 0U;
    bool skipBeauty_0 = ((&kernelContext_24)->params_0[47U] & 16U) != 0U;
    if(writeLightingCompiled_0)
    {

#line 690
        writeLighting_0 = !skipLighting_0;

#line 690
    }
    else
    {

#line 690
        writeLighting_0 = false;

#line 690
    }

#line 690
    if(writeLighting_0)
    {

#line 690
        writeLighting_0 = (&kernelContext_24)->params_0[12U] != 0U;

#line 690
    }
    else
    {

#line 690
        writeLighting_0 = false;

#line 690
    }
    uint _S162 = max((&kernelContext_24)->params_0[48U], 1U);
    uint _S163 = max((&kernelContext_24)->params_0[49U], 1U);

#line 692
    float _S164 = pf_0(50U, &kernelContext_24);

#line 692
    float _S165 = pf_0(51U, &kernelContext_24);

#line 692
    float _S166 = pf_0(2U, &kernelContext_24);



    bool isOrtho_1 = ((&kernelContext_24)->params_0[58U] & 1U) != 0U;

#line 696
    float _S167 = pf_0(59U, &kernelContext_24);

#line 696
    float pixelAspect_0;
    if(_S167 > 0.0f)
    {

#line 697
        float _S168 = pf_0(59U, &kernelContext_24);

#line 697
        pixelAspect_0 = _S168;

#line 697
    }
    else
    {

#line 697
        pixelAspect_0 = 1.0f;

#line 697
    }
    float aspect_3 = float(_S162) / float(_S163) * pixelAspect_0;
    bool _S169 = _S162 == w_6;

#line 699
    bool hasEnv_0;

#line 699
    if(_S169)
    {

#line 699
        hasEnv_0 = _S163 == h_7;

#line 699
    }
    else
    {

#line 699
        hasEnv_0 = false;

#line 699
    }

#line 699
    uint2 vbufCoord_0;
    if(hasEnv_0)
    {

#line 700
        vbufCoord_0 = tid_0.xy;

#line 700
    }
    else
    {

#line 702
        uint _S170 = (_S160 * 2U + 1U) * _S162 / (2U * w_6);

#line 702
        uint _S171 = min(_S170, _S162 - 1U);
        uint _S172 = (_S161 * 2U + 1U) * _S163 / (2U * h_7);

#line 703
        vbufCoord_0 = uint2(_S171, min(_S172, _S163 - 1U));

#line 700
    }



    float2 pxNativeRay_0 = float2(float(vbufCoord_0.x) + 0.5f - _S164, float(vbufCoord_0.y) + 0.5f - _S165);
    float2 pxUnjittered_0 = float2(float(_S160) + 0.5f, float(_S161) + 0.5f);
    thread float3 org_2;

#line 706
    thread float3 camDir_1;

#line 706
    float3 _S173 = pixelRay_0(pxNativeRay_0, _S162, _S163, _S166, aspect_3, isOrtho_1, &org_2, &camDir_1, &kernelContext_24);

    bool hasPrev_0 = (&kernelContext_24)->params_0[3U] != 0U;
    if((&kernelContext_24)->params_0[7U] > 0U)
    {

#line 709
        hasEnv_0 = (&kernelContext_24)->params_0[8U] > 0U;

#line 709
    }
    else
    {

#line 709
        hasEnv_0 = false;

#line 709
    }

#line 709
    float _S174 = pf_0(14U, &kernelContext_24);

#line 709
    float _S175 = pf_0(15U, &kernelContext_24);

#line 709
    float _S176 = pf_0(16U, &kernelContext_24);
    float3 sky_0 = float3(_S174, _S175, _S176);

    int3 _S177 = int3(int2(vbufCoord_0), int(0));

#line 712
    uint2 vis_0 = (((&kernelContext_24)->vbuffer_0).read(vec<uint,2>(((_S177)).xy), uint(((_S177)).z)).xy);


    uint _S178 = vis_0.x;

#line 715
    float2 motion_0;

#line 715
    float3 bg_0;

#line 715
    if(_S178 == 4294967295U)
    {
        if(hasPrev_0)
        {

#line 717
            float2 _S179 = projectPrevDir_0(_S173, float(w_6), float(h_7), aspect_3, pxUnjittered_0, &kernelContext_24);

#line 717
            motion_0 = _S179;

#line 717
        }
        else
        {

#line 717
            motion_0 = float2(0.0f) ;

#line 717
        }
        if(!skipLighting_0)
        {
            float3 _S180 = float3(0.0f) ;
            if((&kernelContext_24)->params_0[11U] == 0U)
            {

#line 722
                if(hasEnv_0)
                {

#line 722
                    float3 _S181 = envRadiance_0(_S173, &kernelContext_24);

#line 722
                    bg_0 = _S181;

#line 722
                }
                else
                {

#line 722
                    bg_0 = sky_0;

#line 722
                }

#line 721
            }
            else
            {

#line 721
                bg_0 = _S180;

#line 721
            }

            if(!skipBeauty_0)
            {
                uint _S182 = 3U * pixel_2;

#line 725
                *((&kernelContext_24)->beautyOut_0+_S182) = bg_0.x;
                *((&kernelContext_24)->beautyOut_0+(_S182 + 1U)) = bg_0.y;
                *((&kernelContext_24)->beautyOut_0+(_S182 + 2U)) = bg_0.z;

#line 723
            }

#line 729
            uint2 _S183 = tid_0.xy;

#line 729
            (&kernelContext_24)->texDirectOut_0.write(float4(0.0f, 0.0f, 0.0f, 1.0f),_S183);
            float4 _S184 = float4(0.0f, 0.0f, 0.0f, 0.0f);

#line 730
            (&kernelContext_24)->texIndirectOut_0.write(_S184,_S183);
            (&kernelContext_24)->texSpecOut_0.write(_S184,_S183);
            (&kernelContext_24)->texEmissiveOut_0.write(float4(bg_0, 0.0f),_S183);
            if(writeLightingCompiled_0)
            {
            }
            else
            {

#line 733
                writeLighting_0 = false;

#line 733
            }

#line 733
            if(writeLighting_0)
            {

#line 733
                writeLightingZero_0(pixel_2, bg_0, &kernelContext_24);

#line 733
            }

#line 718
        }

#line 736
        uint2 _S185 = tid_0.xy;

#line 736
        float4 _S186 = float4(0.0f, 0.0f, 0.0f, 0.0f);

#line 736
        (&kernelContext_24)->texGuideOut_0.write(_S186,_S185);
        (&kernelContext_24)->texIdsOut_0.write(uint4(0U, 0U, int(0), int(0)),_S185);

#line 737
        *((&kernelContext_24)->albedoDepth_0+pixel_2) = packed_float4(_S186) ;

        uint _S187 = 2U * pixel_2;

#line 739
        *((&kernelContext_24)->motionOut_0+_S187) = motion_0.x;
        *((&kernelContext_24)->motionOut_0+(_S187 + 1U)) = motion_0.y;
        if(!skipAuxGbuf_0)
        {
            uint _S188 = 3U * pixel_2;

#line 743
            *((&kernelContext_24)->normalsOut_0+_S188) = 0.0f;
            *((&kernelContext_24)->normalsOut_0+(_S188 + 1U)) = 0.0f;
            *((&kernelContext_24)->normalsOut_0+(_S188 + 2U)) = 0.0f;
            *((&kernelContext_24)->objectIds_0+pixel_2) = 0U;
            *((&kernelContext_24)->materialIds_0+pixel_2) = 0U;
            *((&kernelContext_24)->coverage_0+pixel_2) = 0.0f;

#line 741
        }

#line 750
        if(needExtra_0)
        {
            uint _S189 = 3U * pixel_2;

#line 752
            *((&kernelContext_24)->uvSdfOut_0+_S189) = 0.0f;
            uint _S190 = _S189 + 1U;

#line 753
            *((&kernelContext_24)->uvSdfOut_0+_S190) = 0.0f;
            uint _S191 = _S189 + 2U;

#line 754
            *((&kernelContext_24)->uvSdfOut_0+_S191) = -1.0f;
            *((&kernelContext_24)->tangentOut_0+_S189) = 0.0f;
            *((&kernelContext_24)->tangentOut_0+_S190) = 0.0f;
            *((&kernelContext_24)->tangentOut_0+_S191) = 0.0f;

#line 750
        }

#line 759
        return;
    }



    uint prim_1 = vis_0.y;
    uint inst_1 = _S178 * 16U;
    if((((&kernelContext_24)->instances_0[inst_1 + 3U] >> 24U) & 32U) != 0U)
    {
        if(!skipBeauty_0)
        {
            uint _S192 = 3U * pixel_2;

#line 770
            *((&kernelContext_24)->beautyOut_0+_S192) = 0.0f;
            *((&kernelContext_24)->beautyOut_0+(_S192 + 1U)) = 0.0f;
            *((&kernelContext_24)->beautyOut_0+(_S192 + 2U)) = 0.0f;

#line 768
        }

#line 774
        if(!skipAuxGbuf_0)
        {
            *((&kernelContext_24)->coverage_0+pixel_2) = 0.0f;
            *((&kernelContext_24)->objectIds_0+pixel_2) = 0U;
            *((&kernelContext_24)->materialIds_0+pixel_2) = 0U;

#line 774
        }

#line 774
        *((&kernelContext_24)->albedoDepth_0+pixel_2) = packed_float4(float4(0.0f, 0.0f, 0.0f, 0.0f)) ;

#line 781
        uint2 _S193 = tid_0.xy;

#line 781
        float4 _S194 = float4(0.0f) ;

#line 781
        (&kernelContext_24)->texDirectOut_0.write(_S194,_S193);
        (&kernelContext_24)->texIndirectOut_0.write(_S194,_S193);
        (&kernelContext_24)->texSpecOut_0.write(float4(0.0f, 0.0f, 0.0f, -1.0f),_S193);
        (&kernelContext_24)->texEmissiveOut_0.write(_S194,_S193);
        (&kernelContext_24)->texGuideOut_0.write(_S194,_S193);
        (&kernelContext_24)->texIdsOut_0.write(uint4(0U, 0U, int(0), int(0)),_S193);
        return;
    }
    uint vo_1 = (&kernelContext_24)->instances_0[inst_1];
    uint tri_1 = (&kernelContext_24)->instances_0[inst_1 + 1U] + 3U * prim_1;
    uint matIdx_0 = (&kernelContext_24)->instances_0[inst_1 + 2U];
    uint mi_1 = matIdx_0 * 56U;

    uint i0_0 = (&kernelContext_24)->indices_0[tri_1] + vo_1;
    uint i1_0 = (&kernelContext_24)->indices_0[tri_1 + 1U] + vo_1;
    uint i2_0 = (&kernelContext_24)->indices_0[tri_1 + 2U] + vo_1;

#line 796
    InstXform_0 _S195 = loadInstXform_0(inst_1 + 4U, &kernelContext_24);

#line 796
    float3 _S196 = vertexPos_0(i0_0, &kernelContext_24);

#line 796
    thread InstXform_0 _S197 = _S195;

#line 796
    float3 _S198 = xformPoint_0(&_S197, _S196);

#line 796
    float3 _S199 = vertexPos_0(i1_0, &kernelContext_24);

#line 796
    thread InstXform_0 _S200 = _S195;

#line 796
    float3 _S201 = xformPoint_0(&_S200, _S199);

#line 796
    float3 _S202 = vertexPos_0(i2_0, &kernelContext_24);

#line 796
    thread InstXform_0 _S203 = _S195;

#line 796
    float3 _S204 = xformPoint_0(&_S203, _S202);

#line 802
    float3 e1_1 = _S201 - _S198;
    float3 e2_1 = _S204 - _S198;

    thread float hitT_0;
    thread float2 rawBary_0;
    bool _S205 = intersectTriPlane_0(org_2, _S173, _S198, e1_1, e2_1, &hitT_0, &rawBary_0);
    float2 bary_2 = clampBary_0(rawBary_0);
    float b1_2 = bary_2.x;
    float b2_3 = bary_2.y;
    float b0_0 = 1.0f - b1_2 - b2_3;

#line 811
    float3 _S206 = float3(b0_0) ;

#line 811
    float3 _S207 = float3(b1_2) ;

#line 811
    float3 _S208 = float3(b2_3) ;

    float3 p_5 = _S206 * _S198 + _S207 * _S201 + _S208 * _S204;
    float depth_0 = max(hitT_0, 0.0f) * - camDir_1.z;

    uint texBase_0 = uint((&kernelContext_24)->materials_0[mi_1 + 10U]);
    uint texMR_0 = uint((&kernelContext_24)->materials_0[mi_1 + 11U]);
    uint texEm_0 = uint((&kernelContext_24)->materials_0[mi_1 + 12U]);
    uint texNm_0 = uint((&kernelContext_24)->materials_0[mi_1 + 13U]);
    uint _S209 = mi_1 + 23U;
    uint _S210 = mi_1 + 34U;
    uint texCoat_0 = uint((&kernelContext_24)->materials_0[mi_1 + 36U]);
    uint texCoatRough_0 = uint((&kernelContext_24)->materials_0[mi_1 + 37U]);
    uint texSheenCol_0 = uint((&kernelContext_24)->materials_0[mi_1 + 38U]);
    uint texSheenRough_0 = uint((&kernelContext_24)->materials_0[mi_1 + 39U]);
    uint texTrans_0 = uint((&kernelContext_24)->materials_0[mi_1 + 40U]);
    uint texSss_0 = uint((&kernelContext_24)->materials_0[mi_1 + 41U]);
    bool hasAnyTex_0 = (((((((((((texBase_0 | texMR_0) | texEm_0) | texNm_0) | uint((&kernelContext_24)->materials_0[_S209])) | uint((&kernelContext_24)->materials_0[_S210])) | texCoat_0) | texCoatRough_0) | texSheenCol_0) | texSheenRough_0) | texTrans_0) | texSss_0) != 0U;

#line 828
    bool needUv_0;
    if(hasAnyTex_0)
    {

#line 829
        needUv_0 = true;

#line 829
    }
    else
    {

#line 829
        needUv_0 = needExtra_0;

#line 829
    }

#line 829
    if(needUv_0)
    {

#line 829
        needUv_0 = true;

#line 829
    }
    else
    {

#line 829
        needUv_0 = (&kernelContext_24)->materials_0[mi_1 + 32U] > 9.9999997473787516e-05f;

#line 829
    }

    float2 _S211 = float2(0.0f) ;

#line 831
    float2 uv_1;

#line 831
    float2 d1_0;

#line 831
    float2 d2_0;

#line 831
    float2 dUVdx_0;

#line 831
    float2 dUVdy_0;

#line 837
    if(needUv_0)
    {
        uint _S212 = 8U * i0_0;

#line 839
        float2 uv0_1 = float2((&kernelContext_24)->uvs_0[_S212], (&kernelContext_24)->uvs_0[_S212 + 1U]);
        uint _S213 = 8U * i1_0;
        uint _S214 = 8U * i2_0;
        float2 d1_1 = float2((&kernelContext_24)->uvs_0[_S213], (&kernelContext_24)->uvs_0[_S213 + 1U]) - uv0_1;
        float2 d2_1 = float2((&kernelContext_24)->uvs_0[_S214], (&kernelContext_24)->uvs_0[_S214 + 1U]) - uv0_1;
        float2 uv_2 = uv0_1 + float2(b1_2)  * d1_1 + float2(b2_3)  * d2_1;
        if(hasAnyTex_0)
        {

            thread float3 orgX_0;

#line 848
            thread float3 camDirX_0;

#line 848
            float3 _S215 = pixelRay_0(pxNativeRay_0 + float2(1.0f, 0.0f), _S162, _S163, _S166, aspect_3, isOrtho_1, &orgX_0, &camDirX_0, &kernelContext_24);

#line 848
            thread float3 orgY_0;

#line 848
            thread float3 camDirY_0;

#line 848
            float3 _S216 = pixelRay_0(pxNativeRay_0 + float2(0.0f, 1.0f), _S162, _S163, _S166, aspect_3, isOrtho_1, &orgY_0, &camDirY_0, &kernelContext_24);


            thread float tX_0;
            thread float2 baryX_0;
            bool okX_0 = intersectTriPlane_0(orgX_0, _S215, _S198, e1_1, e2_1, &tX_0, &baryX_0);

#line 851
            thread float tY_0;
            thread float2 baryY_0;

            bool okY_0 = intersectTriPlane_0(orgY_0, _S216, _S198, e1_1, e2_1, &tY_0, &baryY_0);
            if(okX_0)
            {

#line 855
                uv_1 = uv0_1 + float2(baryX_0.x)  * d1_1 + float2(baryX_0.y)  * d2_1 - uv_2;

#line 855
            }
            else
            {

#line 855
                uv_1 = _S211;

#line 855
            }
            if(okY_0)
            {

#line 856
                d1_0 = uv0_1 + float2(baryY_0.x)  * d1_1 + float2(baryY_0.y)  * d2_1 - uv_2;

#line 856
            }
            else
            {

#line 856
                d1_0 = _S211;

#line 856
            }

            float lx_0 = length(uv_1);
            if(lx_0 > 0.5f)
            {

#line 859
                uv_1 = uv_1 * float2((0.5f / lx_0)) ;

#line 859
            }
            float ly_0 = length(d1_0);
            if(ly_0 > 0.5f)
            {

#line 861
                d1_0 = d1_0 * float2((0.5f / ly_0)) ;

#line 861
            }

#line 845
        }
        else
        {

#line 845
            uv_1 = _S211;

#line 845
            d1_0 = _S211;

#line 845
        }

#line 834
        float2 _S217 = uv_1;
        float2 _S218 = d1_0;

#line 835
        uv_1 = uv_2;

#line 835
        d1_0 = d1_1;

#line 835
        d2_0 = d2_1;

#line 835
        dUVdx_0 = _S217;

#line 835
        dUVdy_0 = _S218;

    }
    else
    {

#line 837
        uv_1 = _S211;

#line 837
        d1_0 = _S211;

#line 837
        d2_0 = _S211;

#line 837
        dUVdx_0 = _S211;

#line 837
        dUVdy_0 = _S211;

#line 837
    }

#line 867
    float3 ng_1 = normalize(cross(e1_1, e2_1));
    bool outside_0 = (dot(ng_1, _S173)) <= 0.0f;
    if(outside_0)
    {

#line 869
        bg_0 = ng_1;

#line 869
    }
    else
    {

#line 869
        bg_0 = - ng_1;

#line 869
    }

#line 869
    float3 _S219 = vertexNormal_0(i0_0, &kernelContext_24);

#line 869
    float3 _S220 = vertexNormal_0(i1_0, &kernelContext_24);

#line 869
    float3 _S221 = vertexNormal_0(i2_0, &kernelContext_24);

#line 874
    float3 nsObj_0 = _S206 * _S219 + _S207 * _S220 + _S208 * _S221;
    float3 _S222 = float3(0.0f) ;


    bool hasSmoothNormals_0 = (dot(nsObj_0, nsObj_0)) > 9.999999960041972e-13f;

#line 878
    float3 ns_0;

#line 878
    float3 wn0_0;

#line 878
    float3 wn1_0;

#line 878
    float3 wn2_0;
    if(hasSmoothNormals_0)
    {

#line 879
        thread InstXform_0 _S223 = _S195;

#line 879
        NormalXform_0 _S224 = makeNormalXform_0(&_S223);

#line 879
        thread NormalXform_0 _S225 = _S224;

#line 879
        float3 _S226 = xformNormal_0(&_S225, _S219);

#line 879
        thread NormalXform_0 _S227 = _S224;

#line 879
        float3 _S228 = xformNormal_0(&_S227, _S220);

#line 879
        thread NormalXform_0 _S229 = _S224;

#line 879
        float3 _S230 = xformNormal_0(&_S229, _S221);

#line 885
        float3 ns_1 = normalize(_S206 * _S226 + _S207 * _S228 + _S208 * _S230);
        if((dot(ns_1, ng_1)) < 0.0f)
        {

#line 886
            ns_0 = - ns_1;

#line 886
        }
        else
        {

#line 886
            ns_0 = ns_1;

#line 886
        }

#line 886
        wn0_0 = _S226;

#line 886
        wn1_0 = _S228;

#line 886
        wn2_0 = _S230;

#line 879
    }
    else
    {

#line 879
        ns_0 = ng_1;

#line 879
        wn0_0 = _S222;

#line 879
        wn1_0 = _S222;

#line 879
        wn2_0 = _S222;

#line 879
    }

#line 879
    float3 n_6;

#line 889
    if(outside_0)
    {

#line 889
        n_6 = ns_0;

#line 889
    }
    else
    {

#line 889
        n_6 = - ns_0;

#line 889
    }

#line 894
    uint matFlags_0 = (as_type<uint>(((&kernelContext_24)->materials_0[mi_1 + 35U])));
    float3 albedo_1 = float3((&kernelContext_24)->materials_0[mi_1], (&kernelContext_24)->materials_0[mi_1 + 1U], (&kernelContext_24)->materials_0[mi_1 + 2U]);

#line 895
    float3 albedo_2;
    if((matFlags_0 & 1U) != 0U)
    {
        uint _S231 = 8U * i0_0;
        uint _S232 = 8U * i1_0;
        uint _S233 = 8U * i2_0;

#line 900
        albedo_2 = albedo_1 * (_S206 * float3((&kernelContext_24)->uvs_0[_S231 + 4U], (&kernelContext_24)->uvs_0[_S231 + 5U], (&kernelContext_24)->uvs_0[_S231 + 6U]) + _S207 * float3((&kernelContext_24)->uvs_0[_S232 + 4U], (&kernelContext_24)->uvs_0[_S232 + 5U], (&kernelContext_24)->uvs_0[_S232 + 6U]) + _S208 * float3((&kernelContext_24)->uvs_0[_S233 + 4U], (&kernelContext_24)->uvs_0[_S233 + 5U], (&kernelContext_24)->uvs_0[_S233 + 6U]));

#line 896
    }
    else
    {

#line 896
        albedo_2 = albedo_1;

#line 896
    }

#line 903
    float2 _S234 = float2(1.0f) ;
    float3 _S235 = float3(1.0f) ;

#line 904
    float2 texRM_0;
    if(texBase_0 > 0U)
    {

        if((matFlags_0 & 2U) != 0U)
        {
            uint _S236 = 8U * i0_0;
            uint _S237 = 8U * i1_0;
            uint _S238 = 8U * i2_0;

#line 912
            texRM_0 = float2(b0_0)  * float2((&kernelContext_24)->uvs_0[_S236 + 2U], (&kernelContext_24)->uvs_0[_S236 + 3U]) + float2(b1_2)  * float2((&kernelContext_24)->uvs_0[_S237 + 2U], (&kernelContext_24)->uvs_0[_S237 + 3U]) + float2(b2_3)  * float2((&kernelContext_24)->uvs_0[_S238 + 2U], (&kernelContext_24)->uvs_0[_S238 + 3U]);

#line 908
        }
        else
        {

#line 908
            texRM_0 = uv_1;

#line 908
        }

#line 908
        albedo_2 = albedo_2 * (((&(&kernelContext_24)->texHeap_0->textures_0)->data_0[texBase_0 - 1U]).sample(((&kernelContext_24)->texHeap_0->linearSampler_0), (texRM_0), gradient2d((dUVdx_0), (dUVdy_0)))).xyz;

#line 905
    }

#line 919
    bool _S239 = texMR_0 > 0U;

#line 919
    if(_S239)
    {

#line 919
        texRM_0 = (((&(&kernelContext_24)->texHeap_0->textures_0)->data_0[texMR_0 - 1U]).sample(((&kernelContext_24)->texHeap_0->linearSampler_0), (uv_1), gradient2d((dUVdx_0), (dUVdy_0)))).yz;

#line 919
    }
    else
    {

#line 919
        texRM_0 = _S234;

#line 919
    }

#line 919
    float3 texEmission_0;

#line 925
    if(texEm_0 > 0U)
    {

#line 925
        texEmission_0 = (((&(&kernelContext_24)->texHeap_0->textures_0)->data_0[texEm_0 - 1U]).sample(((&kernelContext_24)->texHeap_0->linearSampler_0), (uv_1), gradient2d((dUVdx_0), (dUVdy_0)))).xyz;

#line 925
    }
    else
    {

#line 925
        texEmission_0 = _S235;

#line 925
    }

#line 925
    float3 gbufNormal_0;

#line 925
    float3 n_7;

#line 931
    if(texNm_0 > 0U)
    {
        float _S240 = d1_0.x;

#line 933
        float _S241 = d2_0.y;

#line 933
        float _S242 = d2_0.x;

#line 933
        float _S243 = d1_0.y;

#line 933
        float det_0 = _S240 * _S241 - _S242 * _S243;

#line 933
        float3 _S244 = float3(det_0) ;
        float3 dPdu_0 = (e1_1 * float3(_S241)  - e2_1 * float3(_S243) ) / _S244;
        float3 dPdv_0 = (e2_1 * float3(_S240)  - e1_1 * float3(_S242) ) / _S244;
        float3 tg_0 = dPdu_0 - ns_0 * float3(dot(ns_0, dPdu_0)) ;
        if((abs(det_0)) > 9.99999968265522539e-21f)
        {

#line 937
            needUv_0 = (dot(tg_0, tg_0)) > 9.99999968265522539e-21f;

#line 937
        }
        else
        {

#line 937
            needUv_0 = false;

#line 937
        }

#line 937
        if(needUv_0)
        {
            float3 tg_1 = normalize(tg_0);
            float3 bt_0 = cross(ns_0, tg_1);
            if((dot(bt_0, dPdv_0)) > 0.0f)
            {

#line 941
                gbufNormal_0 = - bt_0;

#line 941
            }
            else
            {

#line 941
                gbufNormal_0 = bt_0;

#line 941
            }



            float3 nt_0 = (((&(&kernelContext_24)->texHeap_0->textures_0)->data_0[texNm_0 - 1U]).sample(((&kernelContext_24)->texHeap_0->linearSampler_0), (uv_1), gradient2d((dUVdx_0), (dUVdy_0)))).xyz * float3(2.0f)  - float3(1.0f) ;
            uint _S245 = mi_1 + 14U;

#line 946
            float3 ns_2 = normalize(float3((nt_0.x * (&kernelContext_24)->materials_0[_S245]))  * tg_1 + float3((nt_0.y * (&kernelContext_24)->materials_0[_S245]))  * gbufNormal_0 + float3(nt_0.z)  * ns_0);
            if(outside_0)
            {

#line 947
                n_7 = ns_2;

#line 947
            }
            else
            {

#line 947
                n_7 = - ns_2;

#line 947
            }

#line 937
        }
        else
        {

#line 937
            n_7 = n_6;

#line 937
        }

#line 931
    }
    else
    {

#line 931
        n_7 = n_6;

#line 931
    }

#line 952
    float sss_0 = (&kernelContext_24)->materials_0[mi_1 + 24U];
    if(texSss_0 > 0U)
    {

#line 953
        needUv_0 = sss_0 > 0.0f;

#line 953
    }
    else
    {

#line 953
        needUv_0 = false;

#line 953
    }

#line 953
    float sss_1;

#line 953
    if(needUv_0)
    {

#line 953
        sss_1 = clamp(sss_0 * (((&(&kernelContext_24)->texHeap_0->textures_0)->data_0[texSss_0 - 1U]).sample(((&kernelContext_24)->texHeap_0->linearSampler_0), (uv_1), gradient2d((dUVdx_0), (dUVdy_0)))).x, 0.0f, 1.0f);

#line 953
    }
    else
    {

#line 953
        sss_1 = sss_0;

#line 953
    }

#line 967
    bool _S246 = sss_1 > 0.0010000000474974513f;

#line 967
    float sssWrap_0;

#line 967
    float sssDiffMax_0;

#line 967
    float3 nSss_0;

#line 967
    float3 sssRadNorm_0;

#line 967
    if(_S246)
    {

        float3 aSss_0 = clamp(albedo_2, float3(0.0010000000474974513f) , float3(0.99900001287460327f) );


        float3 sssDiffLen_0 = float3((&kernelContext_24)->materials_0[mi_1 + 25U], (&kernelContext_24)->materials_0[mi_1 + 26U], (&kernelContext_24)->materials_0[mi_1 + 27U]) * rsqrt(max(_S235 - (float3(1.0f)  - exp(aSss_0 * (float3(-5.094059944152832f)  + aSss_0 * (float3(2.6118800640106201f)  - aSss_0 * float3(4.3180499076843262f) )))), float3(0.014999999664723873f) )) * float3(1.1499999761581421f) ;
        float _S247 = max(sssDiffLen_0.x, max(sssDiffLen_0.y, sssDiffLen_0.z));
        float sssSoft_0 = clamp(sss_1 * (0.18000000715255737f + _S247 * 0.64999997615814209f), 0.0f, 0.5f);
        float3 _S248 = normalize(mix(n_7, n_6, float3(sssSoft_0) ));
        if(sssSoft_0 > 0.0099999997764825821f)
        {

#line 977
            gbufNormal_0 = normalize(mix(n_7, n_6, float3((sssSoft_0 * 0.55000001192092896f)) ));

#line 977
        }
        else
        {

#line 977
            gbufNormal_0 = n_7;

#line 977
        }



        float _S249 = clamp(sss_1 * (0.2199999988079071f + 0.55000001192092896f * _S247), 0.0f, 0.55000001192092896f);
        if(_S247 > 9.9999997473787516e-06f)
        {

#line 982
            ns_0 = sssDiffLen_0 / float3(_S247) ;

#line 982
        }
        else
        {

#line 982
            ns_0 = _S235;

#line 982
        }

#line 982
        nSss_0 = _S248;

#line 982
        sssWrap_0 = _S249;

#line 982
        sssDiffMax_0 = _S247;

#line 982
        sssRadNorm_0 = ns_0;

#line 967
    }
    else
    {

#line 967
        gbufNormal_0 = n_7;

#line 967
        nSss_0 = n_7;

#line 967
        sssWrap_0 = 0.0f;

#line 967
        sssDiffMax_0 = 0.0f;

#line 967
        sssRadNorm_0 = _S235;

#line 967
    }

#line 984
    float3 volAbs_0 = float3((&kernelContext_24)->materials_0[mi_1 + 28U], (&kernelContext_24)->materials_0[mi_1 + 29U], (&kernelContext_24)->materials_0[mi_1 + 30U]);
    float volDensity_0 = (&kernelContext_24)->materials_0[mi_1 + 31U];

    float primOp_0 = (&kernelContext_24)->materials_0[mi_1 + 22U];
    uint texOp_0 = uint((&kernelContext_24)->materials_0[_S209]);
    if(texOp_0 > 0U)
    {

#line 989
        needUv_0 = primOp_0 > 0.0f;

#line 989
    }
    else
    {

#line 989
        needUv_0 = false;

#line 989
    }

#line 989
    float primOp_1;

#line 989
    if(needUv_0)
    {

#line 989
        primOp_1 = primOp_0 * (((&(&kernelContext_24)->texHeap_0->textures_0)->data_0[texOp_0 - 1U]).sample(((&kernelContext_24)->texHeap_0->linearSampler_0), (uv_1), gradient2d((dUVdx_0), (dUVdy_0)))).x;

#line 989
    }
    else
    {

#line 989
        primOp_1 = primOp_0;

#line 989
    }

#line 995
    float primOp_2 = clamp(primOp_1, 0.0f, 1.0f);

    float3 wo_0 = - _S173;
    float woN_0 = dot(n_7, wo_0);
    if(woN_0 < 0.05000000074505806f)
    {

#line 999
        n_7 = normalize(n_7 + wo_0 * float3((0.05000000074505806f - woN_0)) );

#line 999
    }

#line 1004
    if(hasPrev_0)
    {

#line 1004
        float3 _S250 = prevVertexPos_0(i0_0, &kernelContext_24);

        float3 _S251 = _S206 * _S250;

#line 1006
        float3 _S252 = prevVertexPos_0(i1_0, &kernelContext_24);

#line 1006
        float3 _S253 = _S251 + _S207 * _S252;

#line 1006
        float3 _S254 = prevVertexPos_0(i2_0, &kernelContext_24);

#line 1006
        float3 _S255 = prevTransformPoint_0(_S178, _S253 + _S208 * _S254, &kernelContext_24);

#line 1006
        float2 _S256 = projectPrevPoint_0(_S255, float(w_6), float(h_7), aspect_3, pxUnjittered_0, &kernelContext_24);

#line 1006
        motion_0 = _S256;

#line 1004
    }
    else
    {

#line 1004
        motion_0 = _S211;

#line 1004
    }

#line 1014
    if(_S169)
    {

#line 1014
        needUv_0 = _S163 == h_7;

#line 1014
    }
    else
    {

#line 1014
        needUv_0 = false;

#line 1014
    }

#line 1014
    bool fullGbuf_0;

#line 1014
    if(needUv_0)
    {

#line 1014
        fullGbuf_0 = !skipAuxGbuf_0;

#line 1014
    }
    else
    {

#line 1014
        fullGbuf_0 = false;

#line 1014
    }

#line 1014
    *((&kernelContext_24)->albedoDepth_0+pixel_2) = packed_float4(float4(albedo_2, depth_0)) ;

    uint _S257 = 2U * pixel_2;

#line 1016
    *((&kernelContext_24)->motionOut_0+_S257) = motion_0.x;
    *((&kernelContext_24)->motionOut_0+(_S257 + 1U)) = motion_0.y;
    uint2 _S258 = tid_0.xy;

#line 1018
    (&kernelContext_24)->texGuideOut_0.write(float4(gbufNormal_0, depth_0),_S258);
    uint _S259 = _S178 + 1U;

#line 1019
    uint _S260 = matIdx_0 + 1U;

#line 1019
    (&kernelContext_24)->texIdsOut_0.write(uint4(_S259, _S260, int(0), int(0)),_S258);

#line 1019
    float transmission_1;

#line 1019
    float3 sheenColVal_0;

#line 1019
    float3 indirectDiffuse_1;
    if(fullGbuf_0)
    {
        uint _S261 = 3U * pixel_2;

#line 1022
        *((&kernelContext_24)->normalsOut_0+_S261) = gbufNormal_0.x;
        uint _S262 = _S261 + 1U;

#line 1023
        float _S263 = gbufNormal_0.y;

#line 1023
        *((&kernelContext_24)->normalsOut_0+_S262) = _S263;
        uint _S264 = _S261 + 2U;

#line 1024
        *((&kernelContext_24)->normalsOut_0+_S264) = gbufNormal_0.z;
        *((&kernelContext_24)->objectIds_0+pixel_2) = _S259;
        *((&kernelContext_24)->materialIds_0+pixel_2) = _S260;
        *((&kernelContext_24)->coverage_0+pixel_2) = 1.0f;
        if(needExtra_0)
        {

            float s0_0 = (&kernelContext_24)->vfaceSdf_0[i0_0];
            float s1_0 = (&kernelContext_24)->vfaceSdf_0[i1_0];
            float s2_1 = (&kernelContext_24)->vfaceSdf_0[i2_0];
            if(s0_0 >= 0.0f)
            {

#line 1034
                needUv_0 = s1_0 >= 0.0f;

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
                needUv_0 = s2_1 >= 0.0f;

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
                transmission_1 = b0_0 * s0_0 + b1_2 * s1_0 + b2_3 * s2_1;

#line 1034
            }
            else
            {

#line 1034
                transmission_1 = -1.0f;

#line 1034
            }


            float _S265 = d1_0.x;

#line 1037
            float _S266 = d2_0.x;

#line 1037
            float detT_0 = _S265 * d2_0.y - d1_0.y * _S266;

            if((abs(detT_0)) > 9.999999960041972e-13f)
            {

#line 1039
                sheenColVal_0 = (float3(_S265)  * e2_1 - float3(_S266)  * e1_1) / float3(detT_0) ;

#line 1039
            }
            else
            {

#line 1039
                sheenColVal_0 = _S222;

#line 1039
            }

            float3 tCand_0 = sheenColVal_0 - gbufNormal_0 * float3(dot(sheenColVal_0, gbufNormal_0)) ;
            if((dot(tCand_0, tCand_0)) <= 9.999999960041972e-13f)
            {
                if((abs(_S263)) < 0.89999997615814209f)
                {

#line 1044
                    indirectDiffuse_1 = float3(0.0f, 1.0f, 0.0f);

#line 1044
                }
                else
                {

#line 1044
                    indirectDiffuse_1 = float3(1.0f, 0.0f, 0.0f);

#line 1044
                }

#line 1044
                sheenColVal_0 = indirectDiffuse_1 - gbufNormal_0 * float3(dot(indirectDiffuse_1, gbufNormal_0)) ;

#line 1042
            }
            else
            {

#line 1042
                sheenColVal_0 = tCand_0;

#line 1042
            }

#line 1047
            float3 strandTangent_0 = normalize(sheenColVal_0);

            *((&kernelContext_24)->uvSdfOut_0+_S261) = uv_1.x;
            *((&kernelContext_24)->uvSdfOut_0+_S262) = uv_1.y;
            *((&kernelContext_24)->uvSdfOut_0+_S264) = transmission_1;
            *((&kernelContext_24)->tangentOut_0+_S261) = strandTangent_0.x;
            *((&kernelContext_24)->tangentOut_0+_S262) = strandTangent_0.y;
            *((&kernelContext_24)->tangentOut_0+_S264) = strandTangent_0.z;

#line 1028
        }

#line 1020
    }

#line 1058
    if(skipLighting_0)
    {

#line 1059
        return;
    }

    float3 emission_2 = float3((&kernelContext_24)->materials_0[mi_1 + 3U], (&kernelContext_24)->materials_0[mi_1 + 4U], (&kernelContext_24)->materials_0[mi_1 + 5U]) * texEmission_0;
    float metallic_2 = (&kernelContext_24)->materials_0[mi_1 + 6U] * texRM_0.y;
    float rough_1 = (&kernelContext_24)->materials_0[mi_1 + 7U] * texRM_0.x;
    float transmission_2 = (&kernelContext_24)->materials_0[mi_1 + 8U];
    if(texTrans_0 > 0U)
    {

#line 1066
        needUv_0 = transmission_2 > 0.0f;

#line 1066
    }
    else
    {

#line 1066
        needUv_0 = false;

#line 1066
    }

#line 1066
    if(needUv_0)
    {

#line 1066
        transmission_1 = clamp(transmission_2 * (((&(&kernelContext_24)->texHeap_0->textures_0)->data_0[texTrans_0 - 1U]).sample(((&kernelContext_24)->texHeap_0->linearSampler_0), (uv_1), gradient2d((dUVdx_0), (dUVdy_0)))).x, 0.0f, 1.0f);

#line 1066
    }
    else
    {

#line 1066
        transmission_1 = transmission_2;

#line 1066
    }

#line 1075
    float ior_1 = (&kernelContext_24)->materials_0[mi_1 + 9U];
    float _S267 = max(rough_1 * rough_1, 0.0010000000474974513f);

#line 1076
    float eta_2;
    if(outside_0)
    {

#line 1077
        eta_2 = ior_1;

#line 1077
    }
    else
    {

#line 1077
        eta_2 = 1.0f / ior_1;

#line 1077
    }

    thread float3 T_0;

#line 1079
    thread float3 B_0;
    float aniso_0 = clamp((&kernelContext_24)->materials_0[mi_1 + 32U], 0.0f, 1.0f);

#line 1080
    float alphaX_1;

#line 1080
    float2 ldUVdx_0;


    if(aniso_0 > 9.9999997473787516e-05f)
    {
        float _S268 = d2_0.y;

#line 1085
        float _S269 = d1_0.y;

#line 1085
        float detA_0 = d1_0.x * _S268 - d2_0.x * _S269;
        if((abs(detA_0)) > 9.99999968265522539e-21f)
        {

#line 1086
            sheenColVal_0 = (e1_1 * float3(_S268)  - e2_1 * float3(_S269) ) / float3(detA_0) ;

#line 1086
        }
        else
        {

#line 1086
            sheenColVal_0 = _S222;

#line 1086
        }
        float3 tgA_0 = sheenColVal_0 - n_7 * float3(dot(n_7, sheenColVal_0)) ;
        if((dot(tgA_0, tgA_0)) > 9.999999960041972e-13f)
        {
            float3 _S270 = normalize(tgA_0);

#line 1090
            T_0 = _S270;
            B_0 = cross(n_7, _S270);

#line 1088
        }
        else
        {

#line 1095
            basis_0(n_7, &T_0, &B_0);

#line 1088
        }

#line 1097
        float anisoRot_0 = (&kernelContext_24)->materials_0[mi_1 + 33U];
        float cs_0 = cos(anisoRot_0);
        float sn_0 = sin(anisoRot_0);
        float2 _S271 = float2(cs_0, sn_0);
        uint texAniso_0 = uint((&kernelContext_24)->materials_0[_S210]);
        if(texAniso_0 > 0U)
        {


            float3 aTex_0 = (((&(&kernelContext_24)->texHeap_0->textures_0)->data_0[texAniso_0 - 1U]).sample(((&kernelContext_24)->texHeap_0->linearSampler_0), (uv_1), gradient2d((dUVdx_0), (dUVdy_0)))).xyz;
            float2 mapDir_0 = aTex_0.xy * float2(2.0f)  - float2(1.0f) ;
            float mLen_0 = length(mapDir_0);
            if(mLen_0 > 9.9999997473787516e-05f)
            {
                float2 mapDir_1 = mapDir_0 / float2(mLen_0) ;
                float _S272 = mapDir_1.x;

#line 1112
                float _S273 = mapDir_1.y;

#line 1112
                ldUVdx_0 = float2(cs_0 * _S272 - sn_0 * _S273, sn_0 * _S272 + cs_0 * _S273);

#line 1109
            }
            else
            {

#line 1109
                ldUVdx_0 = _S271;

#line 1109
            }

#line 1109
            alphaX_1 = clamp(aniso_0 * aTex_0.z, 0.0f, 1.0f);

#line 1102
        }
        else
        {

#line 1102
            ldUVdx_0 = _S271;

#line 1102
            alphaX_1 = aniso_0;

#line 1102
        }

#line 1116
        float3 _S274 = normalize(float3(ldUVdx_0.x)  * T_0 + float3(ldUVdx_0.y)  * B_0);

#line 1116
        T_0 = _S274;
        B_0 = cross(n_7, _S274);

#line 1117
        alphaX_1 = max(mix(_S267, 1.0f, alphaX_1 * alphaX_1), 0.0010000000474974513f);

#line 1083
    }
    else
    {

#line 1123
        basis_0(n_7, &T_0, &B_0);

#line 1123
        alphaX_1 = _S267;

#line 1083
    }

#line 1125
    float _S275 = max(dot(wo_0, n_7), 9.9999997473787516e-05f);

#line 1125
    float3 woL_1 = float3(dot(wo_0, T_0), dot(wo_0, B_0), _S275);
    float fSel_1 = fresnelDielectric_0(_S275, ior_1);

    thread Surface_0 surf_0;
    (&surf_0)->albedo_0 = albedo_2;
    (&surf_0)->metallic_0 = metallic_2;
    (&surf_0)->alpha_1 = _S267;
    (&surf_0)->alphaX_0 = alphaX_1;
    (&surf_0)->alphaY_0 = _S267;
    (&surf_0)->transmission_0 = transmission_1;
    (&surf_0)->ior_0 = ior_1;
    (&surf_0)->eta_1 = eta_2;
    (&surf_0)->dispersion_0 = (&kernelContext_24)->materials_0[mi_1 + 21U];
    (&surf_0)->fSel_0 = fSel_1;
    float coatVal_0 = (&kernelContext_24)->materials_0[mi_1 + 15U];
    if(texCoat_0 > 0U)
    {

#line 1140
        needUv_0 = coatVal_0 > 0.0f;

#line 1140
    }
    else
    {

#line 1140
        needUv_0 = false;

#line 1140
    }

#line 1140
    float coatVal_1;

#line 1140
    if(needUv_0)
    {

#line 1140
        coatVal_1 = clamp(coatVal_0 * (((&(&kernelContext_24)->texHeap_0->textures_0)->data_0[texCoat_0 - 1U]).sample(((&kernelContext_24)->texHeap_0->linearSampler_0), (uv_1), gradient2d((dUVdx_0), (dUVdy_0)))).x, 0.0f, 1.0f);

#line 1140
    }
    else
    {

#line 1140
        coatVal_1 = coatVal_0;

#line 1140
    }

#line 1149
    float coatRoughVal_0 = (&kernelContext_24)->materials_0[mi_1 + 16U];
    if(texCoatRough_0 > 0U)
    {

#line 1150
        needUv_0 = coatRoughVal_0 > 0.0f;

#line 1150
    }
    else
    {

#line 1150
        needUv_0 = false;

#line 1150
    }

#line 1150
    float coatRoughVal_1;

#line 1150
    if(needUv_0)
    {

#line 1150
        coatRoughVal_1 = clamp(coatRoughVal_0 * (((&(&kernelContext_24)->texHeap_0->textures_0)->data_0[texCoatRough_0 - 1U]).sample(((&kernelContext_24)->texHeap_0->linearSampler_0), (uv_1), gradient2d((dUVdx_0), (dUVdy_0)))).y, 0.0f, 1.0f);

#line 1150
    }
    else
    {

#line 1150
        coatRoughVal_1 = coatRoughVal_0;

#line 1150
    }

#line 1159
    if(outside_0)
    {

#line 1159
        pixelAspect_0 = coatVal_1;

#line 1159
    }
    else
    {

#line 1159
        pixelAspect_0 = 0.0f;

#line 1159
    }

#line 1159
    (&surf_0)->coat_0 = pixelAspect_0;
    (&surf_0)->coatAlpha_0 = max(coatRoughVal_1 * coatRoughVal_1, 0.0010000000474974513f);
    (&surf_0)->coatP_0 = pixelAspect_0 * fresnelDielectric_0(_S275, 1.5f);
    float3 sheenColVal_1 = float3((&kernelContext_24)->materials_0[mi_1 + 18U], (&kernelContext_24)->materials_0[mi_1 + 19U], (&kernelContext_24)->materials_0[mi_1 + 20U]);
    if(texSheenCol_0 > 0U)
    {

#line 1163
        needUv_0 = any(sheenColVal_1 > (float3(0.0f) ));

#line 1163
    }
    else
    {

#line 1163
        needUv_0 = false;

#line 1163
    }

#line 1163
    if(needUv_0)
    {

#line 1163
        sheenColVal_0 = sheenColVal_1 * (((&(&kernelContext_24)->texHeap_0->textures_0)->data_0[texSheenCol_0 - 1U]).sample(((&kernelContext_24)->texHeap_0->linearSampler_0), (uv_1), gradient2d((dUVdx_0), (dUVdy_0)))).xyz;

#line 1163
    }
    else
    {

#line 1163
        sheenColVal_0 = sheenColVal_1;

#line 1163
    }

#line 1169
    if(outside_0)
    {

#line 1169
        ns_0 = sheenColVal_0;

#line 1169
    }
    else
    {

#line 1169
        ns_0 = _S222;

#line 1169
    }

#line 1169
    (&surf_0)->sheenColor_0 = ns_0;
    float _S276 = max(ns_0.x, max(ns_0.y, ns_0.z));
    float sheenRoughVal_0 = (&kernelContext_24)->materials_0[mi_1 + 17U];
    if(texSheenRough_0 > 0U)
    {

#line 1172
        needUv_0 = sheenRoughVal_0 > 0.0f;

#line 1172
    }
    else
    {

#line 1172
        needUv_0 = false;

#line 1172
    }

#line 1172
    float sheenRoughVal_1;

#line 1172
    if(needUv_0)
    {

#line 1172
        sheenRoughVal_1 = sheenRoughVal_0 * (((&(&kernelContext_24)->texHeap_0->textures_0)->data_0[texSheenRough_0 - 1U]).sample(((&kernelContext_24)->texHeap_0->linearSampler_0), (uv_1), gradient2d((dUVdx_0), (dUVdy_0)))).x;

#line 1172
    }
    else
    {

#line 1172
        sheenRoughVal_1 = sheenRoughVal_0;

#line 1172
    }

#line 1178
    float _S277 = max(sheenRoughVal_1, 0.070000000298023224f);
    (&surf_0)->sheenAlpha_0 = _S277 * _S277;
    if(_S276 > 0.0f)
    {

#line 1180
        float _S278 = sheenAlbedo_0(_S275, _S277, &kernelContext_24);

#line 1180
        pixelAspect_0 = _S276 * _S278;

#line 1180
    }
    else
    {

#line 1180
        pixelAspect_0 = 0.0f;

#line 1180
    }

#line 1180
    (&surf_0)->sheenP_0 = pixelAspect_0;

#line 1187
    thread array<SlotAccum_0, int(4)> slots_2;
    thread array<float3, int(8)> lightGroups_1;

#line 1188
    uint g_1 = 0U;
    for(;;)
    {

#line 1189
        if(g_1 < 8U)
        {
        }
        else
        {

#line 1189
            break;
        }

#line 1190
        lightGroups_1[g_1] = _S222;

#line 1189
        g_1 = g_1 + 1U;

#line 1189
    }

#line 1189
    uint layer_1;

    if(writeLightingCompiled_0)
    {

#line 1191
        layer_1 = 0U;

        for(;;)
        {

#line 1193
            if(layer_1 < 4U)
            {
            }
            else
            {

#line 1193
                break;
            }

#line 1193
            uint _S279 = layer_1;

            (&slots_2[_S279])->u_3 = _S222;
            (&slots_2[_S279])->w_4 = 0.0f;
            (&slots_2[_S279])->wr_0 = 0.0f;
            (&slots_2[_S279])->s_6 = _S222;
            (&slots_2[_S279])->wdWi_0 = _S222;
            (&slots_2[_S279])->wdLit_0 = 0.0f;

#line 1193
            layer_1 = layer_1 + 1U;

#line 1193
        }

#line 1191
    }

#line 1205
    if(hasSmoothNormals_0)
    {

#line 1205
        ns_0 = shadingPointOffset_0(p_5, _S198, _S201, _S204, wn0_0, wn1_0, wn2_0, b1_2, b2_3, bg_0);

#line 1205
    }
    else
    {

#line 1205
        ns_0 = p_5;

#line 1205
    }

#line 1205
    float3 _S280 = float3(9.9999997473787516e-05f) ;
    float3 _S281 = ns_0 + bg_0 * _S280;

#line 1206
    uint _S282 = recvMask_0(_S178, &kernelContext_24);

#line 1213
    uint lightCount_0 = (&kernelContext_24)->params_0[5U];

#line 1213
    bool useRestirDi_0;
    if(((&kernelContext_24)->params_0[47U] & 4U) != 0U)
    {

#line 1214
        useRestirDi_0 = lightCount_0 > 8U;

#line 1214
    }
    else
    {

#line 1214
        useRestirDi_0 = false;

#line 1214
    }

#line 1214
    bool isVolWater_0;

#line 1214
    bool inWater_0;

#line 1214
    bool promotedGuide_0;

#line 1214
    bool hasTexturedRM_0;

#line 1214
    bool inWater_1;

#line 1214
    bool _S283;

#line 1214
    float giWeight_0;

#line 1214
    float packedRough_0;

#line 1214
    float packedMetal_0;

#line 1214
    float visRatio_0;

#line 1214
    float visTotal_1;

#line 1214
    float visLit_1;

#line 1214
    float3 wSunScatter_0;

#line 1214
    float3 curOrg_0;

#line 1214
    float3 waterBodyColor_0;

#line 1214
    float3 directDiffuse_1;

#line 1214
    float3 specular_2;
    if(!useRestirDi_0)
    {

#line 1215
        layer_1 = 0U;

#line 1215
        indirectDiffuse_1 = _S222;

#line 1215
        wSunScatter_0 = _S222;

#line 1215
        giWeight_0 = 0.0f;

#line 1215
        packedRough_0 = 0.0f;
        for(;;)
        {

#line 1216
            if(layer_1 < lightCount_0)
            {
            }
            else
            {

#line 1216
                break;
            }
            uint o_9 = layer_1 * 20U;
            uint kind_0 = (&kernelContext_24)->lights_0[o_9];
            bool virt_0 = kind_0 == 3U;
            if(virt_0)
            {

#line 1221
                needUv_0 = !writeLighting_0;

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
                directDiffuse_1 = indirectDiffuse_1;

#line 1221
                specular_2 = wSunScatter_0;

#line 1221
                visTotal_1 = giWeight_0;

#line 1221
                visLit_1 = packedRough_0;
                layer_1 = layer_1 + 1U;

#line 1222
                indirectDiffuse_1 = directDiffuse_1;

#line 1222
                wSunScatter_0 = specular_2;

#line 1222
                giWeight_0 = visTotal_1;

#line 1222
                packedRough_0 = visLit_1;

#line 1216
                continue;
            }

#line 1223
            if(((&kernelContext_24)->lights_0[o_9 + 14U] & _S282) == 0U)
            {

#line 1223
                directDiffuse_1 = indirectDiffuse_1;

#line 1223
                specular_2 = wSunScatter_0;

#line 1223
                visTotal_1 = giWeight_0;

#line 1223
                visLit_1 = packedRough_0;
                layer_1 = layer_1 + 1U;

#line 1224
                indirectDiffuse_1 = directDiffuse_1;

#line 1224
                wSunScatter_0 = specular_2;

#line 1224
                giWeight_0 = visTotal_1;

#line 1224
                packedRough_0 = visLit_1;

#line 1216
                continue;
            }

#line 1226
            float3 col_0 = float3((as_type<float>(((&kernelContext_24)->lights_0[o_9 + 1U]))), (as_type<float>(((&kernelContext_24)->lights_0[o_9 + 2U]))), (as_type<float>(((&kernelContext_24)->lights_0[o_9 + 3U])))) * float3((as_type<float>(((&kernelContext_24)->lights_0[o_9 + 4U])))) ;
            float3 vec_0 = float3((as_type<float>(((&kernelContext_24)->lights_0[o_9 + 5U]))), (as_type<float>(((&kernelContext_24)->lights_0[o_9 + 6U]))), (as_type<float>(((&kernelContext_24)->lights_0[o_9 + 7U]))));
            float lRadius_0 = (as_type<float>(((&kernelContext_24)->lights_0[o_9 + 16U])));



            bool _S284 = kind_0 == 1U;

#line 1232
            if(_S284)
            {

#line 1232
                useRestirDi_0 = true;

#line 1232
            }
            else
            {

#line 1232
                useRestirDi_0 = virt_0;

#line 1232
            }

#line 1232
            if(useRestirDi_0)
            {
                float3 wi_2 = - normalize(vec_0);
                if(_S284)
                {

#line 1235
                    isVolWater_0 = lRadius_0 > 9.9999997473787516e-06f;

#line 1235
                }
                else
                {

#line 1235
                    isVolWater_0 = false;

#line 1235
                }

#line 1235
                if(isVolWater_0)
                {
                    float2 bnL_0 = stBlueNoise2_0(_S258, (&kernelContext_24)->params_0[4U], 64U + layer_1);

                    float cosT_1 = mix(cos(min(lRadius_0, 1.5697963237762451f)), 1.0f, bnL_0.x);
                    float sinT_0 = sqrt(max(1.0f - cosT_1 * cosT_1, 0.0f));
                    float phi_0 = 6.2831854820251465f * bnL_0.y;
                    thread float3 lt_0;

#line 1242
                    thread float3 lb_0;
                    basis_0(wi_2, &lt_0, &lb_0);

#line 1243
                    curOrg_0 = normalize(lt_0 * float3((cos(phi_0) * sinT_0))  + lb_0 * float3((sin(phi_0) * sinT_0))  + wi_2 * float3(cosT_1) );

#line 1235
                }
                else
                {

#line 1235
                    curOrg_0 = wi_2;

#line 1235
                }

#line 1235
                packedMetal_0 = 1.00000001504746622e+30f;

#line 1235
                waterBodyColor_0 = col_0;

#line 1232
            }
            else
            {

#line 1251
                float3 toL_0 = vec_0 - p_5;
                float _S285 = max(dot(toL_0, toL_0), 9.99999993922529029e-09f);
                float dist_1 = sqrt(_S285);
                float3 wi_3 = toL_0 / float3(dist_1) ;
                if(lRadius_0 > 9.9999997473787516e-06f)
                {

#line 1255
                    isVolWater_0 = dist_1 > lRadius_0;

#line 1255
                }
                else
                {

#line 1255
                    isVolWater_0 = false;

#line 1255
                }

#line 1255
                if(isVolWater_0)
                {
                    float2 bnL_1 = stBlueNoise2_0(_S258, (&kernelContext_24)->params_0[4U], 64U + layer_1);
                    float r_6 = lRadius_0 * sqrt(bnL_1.x);
                    float phi_1 = 6.2831854820251465f * bnL_1.y;
                    thread float3 lt_1;

#line 1260
                    thread float3 lb_1;
                    basis_0(wi_3, &lt_1, &lb_1);

                    float3 toS_0 = vec_0 + (lt_1 * float3(cos(phi_1))  + lb_1 * float3(sin(phi_1)) ) * float3(r_6)  - p_5;

                    float dist_2 = sqrt(max(dot(toS_0, toS_0), 9.99999993922529029e-09f));

#line 1265
                    curOrg_0 = toS_0 / float3(dist_2) ;

#line 1265
                    packedMetal_0 = dist_2;

#line 1255
                }
                else
                {

#line 1255
                    curOrg_0 = wi_3;

#line 1255
                    packedMetal_0 = dist_1;

#line 1255
                }

#line 1268
                float3 liRad_1 = col_0 / float3(_S285) ;
                uint _S286 = o_9 + 15U;

#line 1269
                if((&kernelContext_24)->lights_0[_S286] != 0U)
                {

#line 1269
                    float _S287 = iesFactor_0((&kernelContext_24)->lights_0[_S286] - 1U, - curOrg_0, &kernelContext_24);

#line 1269
                    waterBodyColor_0 = liRad_1 * float3(_S287) ;

#line 1269
                }
                else
                {

#line 1269
                    waterBodyColor_0 = liRad_1;

#line 1269
                }

                if(kind_0 == 2U)
                {

                    float att_0 = saturate(dot(float3((as_type<float>(((&kernelContext_24)->lights_0[o_9 + 8U]))), (as_type<float>(((&kernelContext_24)->lights_0[o_9 + 9U]))), (as_type<float>(((&kernelContext_24)->lights_0[o_9 + 10U])))), - curOrg_0) * (as_type<float>(((&kernelContext_24)->lights_0[o_9 + 11U]))) + (as_type<float>(((&kernelContext_24)->lights_0[o_9 + 12U]))));

#line 1274
                    directDiffuse_1 = waterBodyColor_0 * float3((att_0 * att_0)) ;

#line 1271
                }
                else
                {

#line 1271
                    directDiffuse_1 = waterBodyColor_0;

#line 1271
                }

#line 1271
                waterBodyColor_0 = directDiffuse_1;

#line 1232
            }

#line 1278
            float c_2 = dot(n_7, curOrg_0);
            float cSssRaw_0 = dot(nSss_0, curOrg_0);
            if(_S246)
            {

#line 1280
                visRatio_0 = max(0.0f, (cSssRaw_0 + sssWrap_0) / ((1.0f + sssWrap_0) * (1.0f + 0.5f * sssWrap_0)));

#line 1280
            }
            else
            {

#line 1280
                visRatio_0 = max(c_2, 0.0f);

#line 1280
            }
            if(_S246)
            {

#line 1281
                isVolWater_0 = sssDiffMax_0 > 9.9999997473787516e-05f;

#line 1281
            }
            else
            {

#line 1281
                isVolWater_0 = false;

#line 1281
            }

#line 1281
            if(isVolWater_0)
            {

#line 1281
                inWater_0 = outside_0;

#line 1281
            }
            else
            {

#line 1281
                inWater_0 = false;

#line 1281
            }
            float3 kD_0 = (&surf_0)->albedo_0 * float3(((1.0f - (&surf_0)->metallic_0) * (1.0f - (&surf_0)->transmission_0) * (1.0f - (&surf_0)->fSel_0) * (1.0f - (&surf_0)->coatP_0) / 3.1415927410125732f)) ;
            bool _S288 = c_2 > 0.0f;

#line 1283
            if(_S288)
            {

#line 1283
                promotedGuide_0 = true;

#line 1283
            }
            else
            {

#line 1283
                if(inWater_0)
                {

#line 1283
                    promotedGuide_0 = visRatio_0 > 0.0f;

#line 1283
                }
                else
                {

#line 1283
                    promotedGuide_0 = false;

#line 1283
                }

#line 1283
            }

#line 1283
            if(promotedGuide_0)
            {

#line 1283
                float _S289 = shadowTransmittance_0(_S281, curOrg_0, packedMetal_0 * 0.99900001287460327f, &kernelContext_24);


                thread Lobes_0 l_2;
                (&l_2)->diffuse_0 = _S222;
                (&l_2)->specular_0 = _S222;
                if(_S288)
                {
                    float3 wiL_1 = float3(dot(curOrg_0, T_0), dot(curOrg_0, B_0), c_2);

#line 1291
                    thread Surface_0 _S290 = surf_0;

#line 1291
                    Lobes_0 _S291 = evalLobes_0(&_S290, woL_1, wiL_1, &kernelContext_24);
                    l_2 = _S291;

#line 1289
                }

#line 1294
                if(inWater_0)
                {

#line 1294
                    hasTexturedRM_0 = visRatio_0 > 0.0f;

#line 1294
                }
                else
                {

#line 1294
                    hasTexturedRM_0 = false;

#line 1294
                }

#line 1294
                if(hasTexturedRM_0)
                {

                    (&l_2)->diffuse_0 = mix((&l_2)->diffuse_0, kD_0 * float3(visRatio_0)  * mix(_S235, float3(0.72000002861022949f)  + float3(0.2800000011920929f)  * sssRadNorm_0, float3((sss_1 * (1.0f - saturate(cSssRaw_0)))) ), float3(sss_1) );

#line 1294
                }

#line 1299
                float3 cd_0 = (&l_2)->diffuse_0 * waterBodyColor_0;
                float3 cs_1 = (&l_2)->specular_0 * waterBodyColor_0;
                if(!virt_0)
                {

#line 1301
                    float3 _S292 = float3(_S289) ;

                    float3 directDiffuse_2 = indirectDiffuse_1 + cd_0 * _S292;
                    float3 specular_3 = wSunScatter_0 + cs_1 * _S292;
                    if(writeLightingCompiled_0)
                    {

#line 1305
                        inWater_1 = writeLighting_0;

#line 1305
                    }
                    else
                    {

#line 1305
                        inWater_1 = false;

#line 1305
                    }

#line 1305
                    if(inWater_1)
                    {

#line 1306
                        lightGroups_1[(&kernelContext_24)->lights_0[o_9 + 17U] & 7U] = lightGroups_1[(&kernelContext_24)->lights_0[o_9 + 17U] & 7U] + (cd_0 + cs_1) * _S292;

#line 1305
                    }

#line 1305
                    directDiffuse_1 = directDiffuse_2;

#line 1305
                    specular_2 = specular_3;

#line 1301
                }
                else
                {

#line 1301
                    directDiffuse_1 = indirectDiffuse_1;

#line 1301
                    specular_2 = wSunScatter_0;

#line 1301
                }

#line 1308
                if(writeLightingCompiled_0)
                {

#line 1308
                    inWater_1 = writeLighting_0;

#line 1308
                }
                else
                {

#line 1308
                    inWater_1 = false;

#line 1308
                }

#line 1308
                if(inWater_1)
                {

#line 1308
                    _S283 = _S288;

#line 1308
                }
                else
                {

#line 1308
                    _S283 = false;

#line 1308
                }

#line 1308
                if(_S283)
                {
                    if(virt_0)
                    {

#line 1310
                        visTotal_1 = 0.0f;

#line 1310
                    }
                    else
                    {

#line 1310
                        visTotal_1 = lum_0(cd_0 + cs_1);

#line 1310
                    }
                    float visTotal_2 = giWeight_0 + visTotal_1;
                    float visLit_2 = packedRough_0 + _S289 * visTotal_1;

#line 1312
                    float3 _S293 = float3(c_2) ;
                    accumSlot_0(&slots_2, (&kernelContext_24)->lights_0[o_9 + 13U], cd_0 / _S293, cs_1 / _S293, curOrg_0, _S289, _S289 * c_2);

#line 1313
                    visTotal_1 = visTotal_2;

#line 1313
                    visLit_1 = visLit_2;

#line 1308
                }
                else
                {

#line 1308
                    visTotal_1 = giWeight_0;

#line 1308
                    visLit_1 = packedRough_0;

#line 1308
                }

#line 1283
            }
            else
            {

#line 1283
                directDiffuse_1 = indirectDiffuse_1;

#line 1283
                specular_2 = wSunScatter_0;

#line 1283
                visTotal_1 = giWeight_0;

#line 1283
                visLit_1 = packedRough_0;

#line 1283
            }

#line 1216
            layer_1 = layer_1 + 1U;

#line 1216
            indirectDiffuse_1 = directDiffuse_1;

#line 1216
            wSunScatter_0 = specular_2;

#line 1216
            giWeight_0 = visTotal_1;

#line 1216
            packedRough_0 = visLit_1;

#line 1216
        }

#line 1216
        directDiffuse_1 = indirectDiffuse_1;

#line 1216
        specular_2 = wSunScatter_0;

#line 1216
        visTotal_1 = giWeight_0;

#line 1216
        visLit_1 = packedRough_0;

#line 1215
    }
    else
    {

#line 1215
        directDiffuse_1 = _S222;

#line 1215
        specular_2 = _S222;

#line 1215
        visTotal_1 = 0.0f;

#line 1215
        visLit_1 = 0.0f;

#line 1215
    }

#line 1319
    uint emitterCount_0 = (&kernelContext_24)->params_0[6U];

#line 1319
    uint li_0;
    if(emitterCount_0 > 0U)
    {

        if(emitterCount_0 <= 8U)
        {

#line 1323
            needUv_0 = emitterCount_0 <= (max((&kernelContext_24)->params_0[45U], 1U));

#line 1323
        }
        else
        {

#line 1323
            needUv_0 = false;

#line 1323
        }

#line 1323
        if(needUv_0)
        {

            uint _S294 = (&kernelContext_24)->params_0[45U] / emitterCount_0;

#line 1326
            uint _S295 = max(_S294, 1U);
            float _S296 = 1.0f / float(_S295);

#line 1327
            layer_1 = 0U;
            for(;;)
            {

#line 1328
                if(layer_1 < emitterCount_0)
                {
                }
                else
                {

#line 1328
                    break;
                }
                uint e_0 = layer_1 * 16U;
                if(((as_type<uint>(((&kernelContext_24)->emitters_0[e_0 + 14U]))) & _S282) == 0U)
                {

#line 1332
                    layer_1 = layer_1 + 1U;

#line 1328
                    continue;
                }



                float3 a_4 = float3((&kernelContext_24)->emitters_0[e_0], (&kernelContext_24)->emitters_0[e_0 + 1U], (&kernelContext_24)->emitters_0[e_0 + 2U]);
                float3 b_2 = float3((&kernelContext_24)->emitters_0[e_0 + 3U], (&kernelContext_24)->emitters_0[e_0 + 4U], (&kernelContext_24)->emitters_0[e_0 + 5U]);
                float3 cTri_0 = float3((&kernelContext_24)->emitters_0[e_0 + 6U], (&kernelContext_24)->emitters_0[e_0 + 7U], (&kernelContext_24)->emitters_0[e_0 + 8U]);
                float3 _S297 = float3((&kernelContext_24)->emitters_0[e_0 + 9U], (&kernelContext_24)->emitters_0[e_0 + 10U], (&kernelContext_24)->emitters_0[e_0 + 11U]);
                float _S298 = (&kernelContext_24)->emitters_0[e_0 + 12U];
                float3 _S299 = normalize(cross(b_2 - a_4, cTri_0 - a_4));

#line 1338
                li_0 = 0U;

#line 1338
                indirectDiffuse_1 = directDiffuse_1;

#line 1338
                wSunScatter_0 = specular_2;

#line 1338
                giWeight_0 = visTotal_1;

#line 1338
                packedRough_0 = visLit_1;

                for(;;)
                {

#line 1340
                    if(li_0 < _S295)
                    {
                    }
                    else
                    {

#line 1340
                        break;
                    }
                    float2 bn_0 = stBlueNoise2_0(_S258, (&kernelContext_24)->params_0[4U], layer_1 * 8U + li_0);

                    float u2_0 = bn_0.y;
                    float su_0 = sqrt(bn_0.x);

                    float3 toL_1 = a_4 * float3((1.0f - su_0))  + b_2 * float3((su_0 * (1.0f - u2_0)))  + cTri_0 * float3((su_0 * u2_0))  - p_5;
                    float _S300 = max(dot(toL_1, toL_1), 9.99999997475242708e-07f);
                    float dist_3 = sqrt(_S300);
                    float3 wi_4 = toL_1 / float3(dist_3) ;
                    float cosi_1 = dot(n_7, wi_4);
                    float cosl_0 = abs(dot(_S299, wi_4));
                    uint _S301 = e_0 + 15U;

#line 1353
                    float sp_0 = areaSpreadFactor_0(cosl_0, (&kernelContext_24)->emitters_0[_S301]);
                    if(cosi_1 > 0.0f)
                    {

#line 1354
                        needUv_0 = cosl_0 > 9.9999997473787516e-06f;

#line 1354
                    }
                    else
                    {

#line 1354
                        needUv_0 = false;

#line 1354
                    }

#line 1354
                    if(needUv_0)
                    {

#line 1354
                        useRestirDi_0 = sp_0 > 0.0f;

#line 1354
                    }
                    else
                    {

#line 1354
                        useRestirDi_0 = false;

#line 1354
                    }

#line 1354
                    if(useRestirDi_0)
                    {

#line 1354
                        float _S302 = shadowTransmittance_0(_S281, wi_4, dist_3 * 0.99900001287460327f, &kernelContext_24);


                        float3 wiL_2 = float3(dot(wi_4, T_0), dot(wi_4, B_0), cosi_1);

#line 1357
                        thread Surface_0 _S303 = surf_0;

#line 1357
                        Lobes_0 _S304 = evalLobes_0(&_S303, woL_1, wiL_2, &kernelContext_24);

#line 1357
                        float3 _S305 = float3((_S298 * cosl_0 * sp_0 / _S300 * _S296)) ;


                        float3 cd_1 = _S304.diffuse_0 * _S297 * _S305;
                        float3 cs_2 = _S304.specular_0 * _S297 * _S305;
                        if(_S302 > 0.0f)
                        {

#line 1362
                            float3 _S306 = float3(_S302) ;

                            float3 directDiffuse_3 = indirectDiffuse_1 + cd_1 * _S306;
                            float3 specular_4 = wSunScatter_0 + cs_2 * _S306;
                            if(writeLightingCompiled_0)
                            {

#line 1366
                                isVolWater_0 = writeLighting_0;

#line 1366
                            }
                            else
                            {

#line 1366
                                isVolWater_0 = false;

#line 1366
                            }

#line 1366
                            if(isVolWater_0)
                            {

#line 1367
                                lightGroups_1[emitterLightGroup_0((&kernelContext_24)->emitters_0[_S301])] = lightGroups_1[emitterLightGroup_0((&kernelContext_24)->emitters_0[_S301])] + (cd_1 + cs_2) * _S306;

#line 1366
                            }

#line 1366
                            curOrg_0 = directDiffuse_3;

#line 1366
                            waterBodyColor_0 = specular_4;

#line 1362
                        }
                        else
                        {

#line 1362
                            curOrg_0 = indirectDiffuse_1;

#line 1362
                            waterBodyColor_0 = wSunScatter_0;

#line 1362
                        }

#line 1369
                        if(writeLightingCompiled_0)
                        {

#line 1369
                            isVolWater_0 = writeLighting_0;

#line 1369
                        }
                        else
                        {

#line 1369
                            isVolWater_0 = false;

#line 1369
                        }

#line 1369
                        if(isVolWater_0)
                        {
                            float vv_0 = lum_0(cd_1 + cs_2);
                            float visTotal_3 = giWeight_0 + vv_0;
                            float visLit_3 = packedRough_0 + _S302 * vv_0;

#line 1373
                            float3 _S307 = float3(cosi_1) ;
                            accumSlot_0(&slots_2, 3U, cd_1 / _S307, cs_2 / _S307, wi_4, _S302, _S302 * cosi_1);

#line 1374
                            packedMetal_0 = visTotal_3;

#line 1374
                            visRatio_0 = visLit_3;

#line 1369
                        }
                        else
                        {

#line 1369
                            packedMetal_0 = giWeight_0;

#line 1369
                            visRatio_0 = packedRough_0;

#line 1369
                        }

#line 1369
                        indirectDiffuse_1 = curOrg_0;

#line 1369
                        wSunScatter_0 = waterBodyColor_0;

#line 1369
                        giWeight_0 = packedMetal_0;

#line 1369
                        packedRough_0 = visRatio_0;

#line 1354
                    }

#line 1340
                    li_0 = li_0 + 1U;

#line 1340
                }

#line 1340
                directDiffuse_1 = indirectDiffuse_1;

#line 1340
                specular_2 = wSunScatter_0;

#line 1340
                visTotal_1 = giWeight_0;

#line 1340
                visLit_1 = packedRough_0;

#line 1328
                layer_1 = layer_1 + 1U;

#line 1328
            }

#line 1323
        }
        else
        {

#line 1383
            uint _S308 = max((&kernelContext_24)->params_0[45U], 1U);
            float _S309 = 1.0f / float(_S308);

#line 1384
            layer_1 = 0U;
            for(;;)
            {

#line 1385
                if(layer_1 < _S308)
                {
                }
                else
                {

#line 1385
                    break;
                }
                uint _S310 = layer_1 * 2U;
                float2 bn1_0 = stBlueNoise2_0(_S258, (&kernelContext_24)->params_0[4U], _S310 + 1U);

                float u1_0 = bn1_0.x;
                float u2_1 = bn1_0.y;

                uint e_1 = sampleAlias_0((&kernelContext_24)->emitCdf_0, 0U, emitterCount_0, stBlueNoise2_0(_S258, (&kernelContext_24)->params_0[4U], _S310).x) * 16U;
                if(((as_type<uint>(((&kernelContext_24)->emitters_0[e_1 + 14U]))) & _S282) == 0U)
                {

#line 1395
                    layer_1 = layer_1 + 1U;

#line 1385
                    continue;
                }

#line 1396
                float3 a_5 = float3((&kernelContext_24)->emitters_0[e_1], (&kernelContext_24)->emitters_0[e_1 + 1U], (&kernelContext_24)->emitters_0[e_1 + 2U]);
                float3 b_3 = float3((&kernelContext_24)->emitters_0[e_1 + 3U], (&kernelContext_24)->emitters_0[e_1 + 4U], (&kernelContext_24)->emitters_0[e_1 + 5U]);
                float3 cTri_1 = float3((&kernelContext_24)->emitters_0[e_1 + 6U], (&kernelContext_24)->emitters_0[e_1 + 7U], (&kernelContext_24)->emitters_0[e_1 + 8U]);
                float3 le_0 = float3((&kernelContext_24)->emitters_0[e_1 + 9U], (&kernelContext_24)->emitters_0[e_1 + 10U], (&kernelContext_24)->emitters_0[e_1 + 11U]);
                float area_0 = (&kernelContext_24)->emitters_0[e_1 + 12U];
                float _S311 = max((&kernelContext_24)->emitters_0[e_1 + 13U], 9.99999993922529029e-09f);

                float su_1 = sqrt(u1_0);

                float3 toL_2 = a_5 * float3((1.0f - su_1))  + b_3 * float3((su_1 * (1.0f - u2_1)))  + cTri_1 * float3((su_1 * u2_1))  - p_5;
                float _S312 = max(dot(toL_2, toL_2), 9.99999997475242708e-07f);
                float dist_4 = sqrt(_S312);
                float3 wi_5 = toL_2 / float3(dist_4) ;
                float cosi_2 = dot(n_7, wi_5);
                float cosl_1 = abs(dot(normalize(cross(b_3 - a_5, cTri_1 - a_5)), wi_5));
                uint _S313 = e_1 + 15U;

#line 1411
                float sp_1 = areaSpreadFactor_0(cosl_1, (&kernelContext_24)->emitters_0[_S313]);
                if(cosi_2 > 0.0f)
                {

#line 1412
                    needUv_0 = cosl_1 > 9.9999997473787516e-06f;

#line 1412
                }
                else
                {

#line 1412
                    needUv_0 = false;

#line 1412
                }

#line 1412
                if(needUv_0)
                {

#line 1412
                    useRestirDi_0 = sp_1 > 0.0f;

#line 1412
                }
                else
                {

#line 1412
                    useRestirDi_0 = false;

#line 1412
                }

#line 1412
                if(useRestirDi_0)
                {

#line 1412
                    float _S314 = shadowTransmittance_0(_S281, wi_5, dist_4 * 0.99900001287460327f, &kernelContext_24);


                    float3 wiL_3 = float3(dot(wi_5, T_0), dot(wi_5, B_0), cosi_2);

#line 1415
                    thread Surface_0 _S315 = surf_0;

#line 1415
                    Lobes_0 _S316 = evalLobes_0(&_S315, woL_1, wiL_3, &kernelContext_24);

#line 1415
                    float3 _S317 = float3((area_0 * cosl_1 * sp_1 / (_S312 * _S311) * _S309)) ;


                    float3 cd_2 = _S316.diffuse_0 * le_0 * _S317;
                    float3 cs_3 = _S316.specular_0 * le_0 * _S317;
                    if(_S314 > 0.0f)
                    {

#line 1420
                        float3 _S318 = float3(_S314) ;

                        float3 directDiffuse_4 = directDiffuse_1 + cd_2 * _S318;
                        float3 specular_5 = specular_2 + cs_3 * _S318;
                        if(writeLightingCompiled_0)
                        {

#line 1424
                            isVolWater_0 = writeLighting_0;

#line 1424
                        }
                        else
                        {

#line 1424
                            isVolWater_0 = false;

#line 1424
                        }

#line 1424
                        if(isVolWater_0)
                        {

#line 1425
                            lightGroups_1[emitterLightGroup_0((&kernelContext_24)->emitters_0[_S313])] = lightGroups_1[emitterLightGroup_0((&kernelContext_24)->emitters_0[_S313])] + (cd_2 + cs_3) * _S318;

#line 1424
                        }

#line 1424
                        indirectDiffuse_1 = directDiffuse_4;

#line 1424
                        wSunScatter_0 = specular_5;

#line 1420
                    }
                    else
                    {

#line 1420
                        indirectDiffuse_1 = directDiffuse_1;

#line 1420
                        wSunScatter_0 = specular_2;

#line 1420
                    }

#line 1427
                    if(writeLightingCompiled_0)
                    {

#line 1427
                        isVolWater_0 = writeLighting_0;

#line 1427
                    }
                    else
                    {

#line 1427
                        isVolWater_0 = false;

#line 1427
                    }

#line 1427
                    if(isVolWater_0)
                    {
                        float vv_1 = lum_0(cd_2 + cs_3);
                        float visTotal_4 = visTotal_1 + vv_1;
                        float visLit_4 = visLit_1 + _S314 * vv_1;

#line 1431
                        float3 _S319 = float3(cosi_2) ;
                        accumSlot_0(&slots_2, 3U, cd_2 / _S319, cs_3 / _S319, wi_5, _S314, _S314 * cosi_2);

#line 1432
                        giWeight_0 = visTotal_4;

#line 1432
                        packedRough_0 = visLit_4;

#line 1427
                    }
                    else
                    {

#line 1427
                        giWeight_0 = visTotal_1;

#line 1427
                        packedRough_0 = visLit_1;

#line 1427
                    }

#line 1412
                }
                else
                {

#line 1412
                    indirectDiffuse_1 = directDiffuse_1;

#line 1412
                    wSunScatter_0 = specular_2;

#line 1412
                    giWeight_0 = visTotal_1;

#line 1412
                    packedRough_0 = visLit_1;

#line 1412
                }

#line 1412
                directDiffuse_1 = indirectDiffuse_1;

#line 1412
                specular_2 = wSunScatter_0;

#line 1412
                visTotal_1 = giWeight_0;

#line 1412
                visLit_1 = packedRough_0;

#line 1385
                layer_1 = layer_1 + 1U;

#line 1385
            }

#line 1323
        }

#line 1320
    }

#line 1320
    float _S320 = pf_0(46U, &kernelContext_24);

#line 1441
    bool _S321 = _S320 > 0.0f;

#line 1441
    if(_S321)
    {

#line 1441
        if(hasEnv_0)
        {

#line 1441
            needUv_0 = true;

#line 1441
        }
        else
        {

#line 1441
            needUv_0 = any(sky_0 > (float3(0.0f) ));

#line 1441
        }

#line 1441
    }
    else
    {

#line 1441
        needUv_0 = false;

#line 1441
    }

#line 1441
    if(needUv_0)
    {

        if(hasEnv_0)
        {

#line 1444
            float3 _S322 = envRadiance_0(n_7, &kernelContext_24);

#line 1444
            float3 _S323 = float3(0.5f)  * _S322;

#line 1444
            float3 _S324 = envRadiance_0(normalize(n_7 + T_0), &kernelContext_24);

#line 1444
            float3 _S325 = float3(0.25f) ;

#line 1444
            float3 _S326 = _S323 + _S325 * _S324;

#line 1444
            float3 _S327 = envRadiance_0(normalize(n_7 + B_0), &kernelContext_24);

#line 1444
            indirectDiffuse_1 = _S326 + _S325 * _S327;

#line 1444
        }
        else
        {

#line 1444
            indirectDiffuse_1 = sky_0;

#line 1444
        }

        float3 reflDir_0 = reflect(- wo_0, n_7);
        if(hasEnv_0)
        {

#line 1447
            float3 _S328 = envRadiance_0(reflDir_0, &kernelContext_24);

#line 1447
            wSunScatter_0 = _S328;

#line 1447
        }
        else
        {

#line 1447
            wSunScatter_0 = sky_0;

#line 1447
        }

        float3 kS_0 = clamp(schlick_0(mix(float3(fSel_1) , albedo_2, float3(metallic_2) ), _S275) * float3((1.0f - rough_1 * 0.64999997615814209f))  + float3((&surf_0)->coatP_0) , _S222, _S235);
        float3 kD_1 = float3(((1.0f - metallic_2) * (1.0f - transmission_1) * (1.0f - fSel_1))) ;

#line 1450
        float3 _S329 = float3(_S320) ;
        float3 _S330 = _S329 * kD_1 * albedo_2 * indirectDiffuse_1;
        float3 specular_6 = specular_2 + _S329 * kS_0 * wSunScatter_0;
        if(writeLightingCompiled_0)
        {

#line 1453
            needUv_0 = writeLighting_0;

#line 1453
        }
        else
        {

#line 1453
            needUv_0 = false;

#line 1453
        }

#line 1453
        if(needUv_0)
        {

#line 1454
            lightGroups_1[0U] = lightGroups_1[0U] + _S329 * (kD_1 * albedo_2 * indirectDiffuse_1 + kS_0 * wSunScatter_0);

#line 1453
        }

#line 1453
        indirectDiffuse_1 = _S330;

#line 1453
        specular_2 = specular_6;

#line 1441
    }
    else
    {

#line 1441
        indirectDiffuse_1 = _S222;

#line 1441
    }

#line 1463
    if(hasTranslucentCompiled_0)
    {

#line 1463
        needUv_0 = primOp_2 < 0.99500000476837158f;

#line 1463
    }
    else
    {

#line 1463
        needUv_0 = false;

#line 1463
    }

#line 1463
    float3 emission_3;

#line 1463
    if(needUv_0)
    {
        if(volDensity_0 > 0.0f)
        {

#line 1465
            isVolWater_0 = outside_0;

#line 1465
        }
        else
        {

#line 1465
            isVolWater_0 = false;

#line 1465
        }


        if(_S320 <= 0.0f)
        {

#line 1468
            needUv_0 = !isVolWater_0;

#line 1468
        }
        else
        {

#line 1468
            needUv_0 = false;

#line 1468
        }

#line 1468
        if(needUv_0)
        {

#line 1468
            if(hasEnv_0)
            {

#line 1468
                needUv_0 = true;

#line 1468
            }
            else
            {

#line 1468
                needUv_0 = any(sky_0 > (float3(0.0f) ));

#line 1468
            }

#line 1468
        }
        else
        {

#line 1468
            needUv_0 = false;

#line 1468
        }

#line 1468
        if(needUv_0)
        {

            if(hasEnv_0)
            {

#line 1471
                float3 _S331 = envRadiance_0(n_7, &kernelContext_24);

#line 1471
                float3 _S332 = float3(0.5f)  * _S331;

#line 1471
                float3 _S333 = envRadiance_0(normalize(n_7 + T_0), &kernelContext_24);

#line 1471
                float3 _S334 = float3(0.25f) ;

#line 1471
                float3 _S335 = _S332 + _S334 * _S333;

#line 1471
                float3 _S336 = envRadiance_0(normalize(n_7 + B_0), &kernelContext_24);

#line 1471
                wSunScatter_0 = _S335 + _S334 * _S336;

#line 1471
            }
            else
            {

#line 1471
                wSunScatter_0 = sky_0;

#line 1471
            }

#line 1471
            indirectDiffuse_1 = indirectDiffuse_1 + float3(((1.0f - metallic_2) * (1.0f - transmission_1) * (1.0f - fSel_1)))  * albedo_2 * wSunScatter_0 * float3(0.85000002384185791f) ;

#line 1468
        }

#line 1468
        float3 _S337 = float3(primOp_2) ;

#line 1476
        float3 directDiffuse_5 = directDiffuse_1 * _S337;
        float3 indirectDiffuse_2 = indirectDiffuse_1 * _S337;
        float3 specular_7 = specular_2 * _S337;
        float3 emission_4 = emission_2 * _S337;
        float3 _S338 = float3((1.0f - primOp_2)) ;
        float3 _S339 = p_5 + _S173 * float3(max(0.0010000000474974513f, hitT_0 * 9.9999997473787516e-05f)) ;
        float _S340 = hitT_0;



        if(isVolWater_0)
        {

#line 1486
            pixelAspect_0 = 1.0f;

#line 1486
        }
        else
        {

#line 1486
            pixelAspect_0 = 0.0f;

#line 1486
        }

#line 1486
        float3 _S341 = float3(0.34000000357627869f) ;

#line 1486
        float3 _S342 = float3(0.05000000074505806f) ;

        float3 _S343 = ((_S235 - volAbs_0) * _S341 + _S342) * float3(volDensity_0) ;

        if(isVolWater_0)
        {

#line 1490
            layer_1 = 0U;

            for(;;)
            {

#line 1492
                if(layer_1 < lightCount_0)
                {
                }
                else
                {

#line 1492
                    wSunScatter_0 = _S222;

#line 1492
                    break;
                }
                uint so_0 = layer_1 * 20U;
                if((&kernelContext_24)->lights_0[so_0] == 1U)
                {
                    float3 sWi_0 = - normalize(float3((as_type<float>(((&kernelContext_24)->lights_0[so_0 + 5U]))), (as_type<float>(((&kernelContext_24)->lights_0[so_0 + 6U]))), (as_type<float>(((&kernelContext_24)->lights_0[so_0 + 7U])))));
                    float _S344 = sWi_0.y;

#line 1498
                    if(_S344 > 0.0f)
                    {

#line 1498
                        float _S345 = shadowTransmittance_0(p_5 + bg_0 * float3(0.0020000000949949026f) , sWi_0, 1.00000001504746622e+30f, &kernelContext_24);

#line 1498
                        wSunScatter_0 = clamp(float3((as_type<float>(((&kernelContext_24)->lights_0[so_0 + 1U]))), (as_type<float>(((&kernelContext_24)->lights_0[so_0 + 2U]))), (as_type<float>(((&kernelContext_24)->lights_0[so_0 + 3U])))) * float3((as_type<float>(((&kernelContext_24)->lights_0[so_0 + 4U]))))  * float3((0.012000000104308128f * _S344 * _S345)) , _S222, float3(0.2800000011920929f) );

#line 1498
                    }
                    else
                    {

#line 1498
                        wSunScatter_0 = _S222;

#line 1498
                    }

#line 1504
                    break;
                }

#line 1492
                layer_1 = layer_1 + 1U;

#line 1492
            }

#line 1490
        }
        else
        {

#line 1490
            wSunScatter_0 = _S222;

#line 1490
        }

#line 1508
        if(hasEnv_0)
        {

#line 1508
            float3 _S346 = envRadiance_0(float3(0.0f, 1.0f, 0.0f), &kernelContext_24);

#line 1508
            bg_0 = _S346;

#line 1508
        }
        else
        {

#line 1508
            bg_0 = sky_0;

#line 1508
        }

#line 1508
        float3 _S347 = float3(0.045000001788139343f) ;

#line 1508
        float3 _S348 = volAbs_0 * (_S347 * bg_0 + wSunScatter_0);
        thread float3 lOrgX_0;

#line 1509
        thread float3 lCamDirX_0;

#line 1509
        float3 _S349 = pixelRay_0(pxNativeRay_0 + float2(1.0f, 0.0f), _S162, _S163, _S166, aspect_3, isOrtho_1, &lOrgX_0, &lCamDirX_0, &kernelContext_24);

#line 1509
        thread float3 lOrgY_0;

#line 1509
        thread float3 lCamDirY_0;

#line 1509
        float3 _S350 = pixelRay_0(pxNativeRay_0 + float2(0.0f, 1.0f), _S162, _S163, _S166, aspect_3, isOrtho_1, &lOrgY_0, &lCamDirY_0, &kernelContext_24);

#line 1509
        curOrg_0 = _S339;

#line 1509
        inWater_0 = isVolWater_0;

#line 1509
        waterBodyColor_0 = _S348;

#line 1509
        promotedGuide_0 = isVolWater_0;

#line 1509
        float3 waterSigmaA_0 = _S343;

#line 1509
        giWeight_0 = pixelAspect_0;

#line 1509
        packedRough_0 = rough_1;

#line 1509
        packedMetal_0 = metallic_2;

#line 1509
        hasTexturedRM_0 = _S239;

#line 1509
        layer_1 = 0U;

#line 1509
        float3 remain_0 = _S338;

#line 1509
        indirectDiffuse_1 = indirectDiffuse_2;

#line 1509
        emission_3 = emission_4;

#line 1509
        visRatio_0 = _S340;

#line 1509
        directDiffuse_1 = directDiffuse_5;

#line 1509
        specular_2 = specular_7;



        for(;;)
        {

#line 1513
            if(layer_1 < 4U)
            {

#line 1513
                needUv_0 = (max(remain_0.x, max(remain_0.y, remain_0.z))) > 0.019999999552965164f;

#line 1513
            }
            else
            {

#line 1513
                needUv_0 = false;

#line 1513
            }

#line 1513
            if(needUv_0)
            {
            }
            else
            {

#line 1513
                break;
            }
            thread RayDesc_0 cRay_0;
            (&cRay_0)->Origin_0 = curOrg_0;
            (&cRay_0)->Direction_0 = _S173;
            (&cRay_0)->TMin_0 = 0.0f;
            (&cRay_0)->TMax_0 = 1.00000001504746622e+30f;
            thread raytracing::intersection_query<raytracing::triangle_data, raytracing::instancing> cq_0;
            (&cq_0)->reset({ (cRay_0.Origin_0), (cRay_0.Direction_0), (cRay_0.TMin_0), (cRay_0.TMax_0) }, ((&kernelContext_24)->scene_0), (1U), _slang_ray_flags_to_intersection_params((1U)));
            for(;;)
            {

#line 1522
                bool _S351 = ((&cq_0)->next());

#line 1522
                if(_S351)
                {
                }
                else
                {

#line 1522
                    break;
                }

#line 1522
            }
            uint _S352 = (_slang_committed_intersection_type_to_uint((&cq_0)->get_committed_intersection_type()));

#line 1523
            if(_S352 != 1U)
            {
                if(inWater_0)
                {

#line 1525
                    indirectDiffuse_1 = indirectDiffuse_1 + remain_0 * waterBodyColor_0;

#line 1525
                }
                else
                {


                    if((&kernelContext_24)->params_0[11U] == 0U)
                    {
                        if(hasEnv_0)
                        {

#line 1532
                            float3 _S353 = envRadiance_0(_S173, &kernelContext_24);

#line 1532
                            bg_0 = _S353;

#line 1532
                        }
                        else
                        {

#line 1532
                            bg_0 = sky_0;

#line 1532
                        }

#line 1532
                        emission_3 = emission_3 + remain_0 * bg_0;

#line 1530
                    }

#line 1525
                }

#line 1534
                if(!promotedGuide_0)
                {
                    (&kernelContext_24)->texIdsOut_0.write(uint4(0U, 0U, int(0), int(0)),_S258);
                    (&kernelContext_24)->texGuideOut_0.write(float4(0.0f, 0.0f, 0.0f, 0.0f),_S258);

#line 1537
                    giWeight_0 = 0.0f;

#line 1534
                }

#line 1540
                break;
            }

            uint lInstIdx_0 = ((&cq_0)->get_committed_instance_id());
            uint lPrim_0 = ((&cq_0)->get_committed_primitive_id());
            float2 lBary_0 = ((&cq_0)->get_committed_triangle_barycentric_coord());
            float stepT_0 = ((&cq_0)->get_committed_distance());
            float curT_0 = visRatio_0 + stepT_0;

#line 1547
            float3 _S354 = float3(stepT_0) ;
            float3 lP_0 = curOrg_0 + _S173 * _S354;
            float3 _S355 = lP_0 + _S173 * float3(max(0.0010000000474974513f, stepT_0 * 9.9999997473787516e-05f)) ;

            uint lInst_0 = lInstIdx_0 * 16U;
            uint lVo_0 = (&kernelContext_24)->instances_0[lInst_0];
            uint lTri_0 = (&kernelContext_24)->instances_0[lInst_0 + 1U] + 3U * lPrim_0;
            uint lMatIdx_0 = (&kernelContext_24)->instances_0[lInst_0 + 2U];
            uint lMi_0 = lMatIdx_0 * 56U;
            uint li0_0 = (&kernelContext_24)->indices_0[lTri_0] + lVo_0;
            uint li1_0 = (&kernelContext_24)->indices_0[lTri_0 + 1U] + lVo_0;
            uint li2_0 = (&kernelContext_24)->indices_0[lTri_0 + 2U] + lVo_0;
            float lb1_0 = lBary_0.x;
            float lb2_0 = lBary_0.y;
            float lb0_0 = 1.0f - lb1_0 - lb2_0;

            uint _S356 = 8U * li0_0;

#line 1563
            float2 luv0_0 = float2((&kernelContext_24)->uvs_0[_S356], (&kernelContext_24)->uvs_0[_S356 + 1U]);
            uint _S357 = 8U * li1_0;
            uint _S358 = 8U * li2_0;
            float2 ld1_0 = float2((&kernelContext_24)->uvs_0[_S357], (&kernelContext_24)->uvs_0[_S357 + 1U]) - luv0_0;
            float2 ld2_0 = float2((&kernelContext_24)->uvs_0[_S358], (&kernelContext_24)->uvs_0[_S358 + 1U]) - luv0_0;
            float2 luv_0 = luv0_0 + float2(lb1_0)  * ld1_0 + float2(lb2_0)  * ld2_0;

            float opL_0 = (&kernelContext_24)->materials_0[lMi_0 + 22U];
            uint lTexOp_0 = uint((&kernelContext_24)->materials_0[lMi_0 + 23U]);
            if(lTexOp_0 > 0U)
            {

#line 1572
                useRestirDi_0 = opL_0 > 0.0f;

#line 1572
            }
            else
            {

#line 1572
                useRestirDi_0 = false;

#line 1572
            }

#line 1572
            float opL_1;

#line 1572
            if(useRestirDi_0)
            {

#line 1572
                opL_1 = opL_0 * (((&(&kernelContext_24)->texHeap_0->textures_0)->data_0[lTexOp_0 - 1U]).sample(((&kernelContext_24)->texHeap_0->linearSampler_0), (luv_0), level((0.0f)))).x;

#line 1572
            }
            else
            {

#line 1572
                opL_1 = opL_0;

#line 1572
            }

#line 1578
            float opL_2 = clamp(opL_1, 0.0f, 1.0f);
            if(opL_2 < 0.004999999888241291f)
            {

#line 1513
                uint _S359 = layer_1 + 1U;

#line 1513
                curOrg_0 = _S355;

#line 1513
                layer_1 = _S359;

#line 1513
                visRatio_0 = curT_0;

#line 1513
                continue;
            }

#line 1513
            float3 remain_1;

#line 1513
            float3 indirectDiffuse_3;

#line 1582
            if(inWater_0)
            {

                float3 wTrans_0 = exp(- waterSigmaA_0 * _S354);
                float3 indirectDiffuse_4 = indirectDiffuse_1 + remain_0 * (_S235 - wTrans_0) * waterBodyColor_0;
                float3 remain_2 = remain_0 * wTrans_0;

#line 1587
                inWater_1 = false;

#line 1587
                remain_1 = remain_2;

#line 1587
                indirectDiffuse_3 = indirectDiffuse_4;

#line 1582
            }
            else
            {

#line 1582
                inWater_1 = inWater_0;

#line 1582
                remain_1 = remain_0;

#line 1582
                indirectDiffuse_3 = indirectDiffuse_1;

#line 1582
            }

#line 1591
            uint _S360 = lInst_0 + 4U;

#line 1591
            float3 _S361 = vertexPos_0(li0_0, &kernelContext_24);

#line 1591
            float3 _S362 = transformPoint_0(_S360, _S361, &kernelContext_24);

#line 1591
            float3 _S363 = vertexPos_0(li1_0, &kernelContext_24);

#line 1591
            float3 _S364 = transformPoint_0(_S360, _S363, &kernelContext_24);

#line 1591
            float3 _S365 = vertexPos_0(li2_0, &kernelContext_24);

#line 1591
            float3 _S366 = transformPoint_0(_S360, _S365, &kernelContext_24);


            float3 le1_0 = _S364 - _S362;
            float3 le2_0 = _S366 - _S362;

            uint lTexBase_0 = uint((&kernelContext_24)->materials_0[lMi_0 + 10U]);
            uint lTexMR_0 = uint((&kernelContext_24)->materials_0[lMi_0 + 11U]);
            uint lTexEm_0 = uint((&kernelContext_24)->materials_0[lMi_0 + 12U]);
            uint lTexNm_0 = uint((&kernelContext_24)->materials_0[lMi_0 + 13U]);

#line 1600
            float2 ldUVdy_0;

#line 1600
            float2 lTexRM_0;


            if((((lTexBase_0 | lTexMR_0) | lTexEm_0) | lTexNm_0) != 0U)
            {
                thread float ltX_0;
                thread float2 lbX_0;
                bool lokX_0 = intersectTriPlane_0(lOrgX_0, _S349, _S362, le1_0, le2_0, &ltX_0, &lbX_0);

#line 1605
                thread float ltY_0;
                thread float2 lbY_0;

                bool lokY_0 = intersectTriPlane_0(lOrgY_0, _S350, _S362, le1_0, le2_0, &ltY_0, &lbY_0);
                if(lokX_0)
                {

#line 1609
                    ldUVdx_0 = luv0_0 + float2(lbX_0.x)  * ld1_0 + float2(lbX_0.y)  * ld2_0 - luv_0;

#line 1609
                }
                else
                {

#line 1609
                    ldUVdx_0 = _S211;

#line 1609
                }
                if(lokY_0)
                {

#line 1610
                    ldUVdy_0 = luv0_0 + float2(lbY_0.x)  * ld1_0 + float2(lbY_0.y)  * ld2_0 - luv_0;

#line 1610
                }
                else
                {

#line 1610
                    ldUVdy_0 = _S211;

#line 1610
                }
                float llx_0 = length(ldUVdx_0);
                if(llx_0 > 0.5f)
                {

#line 1612
                    lTexRM_0 = ldUVdx_0 * float2((0.5f / llx_0)) ;

#line 1612
                }
                else
                {

#line 1612
                    lTexRM_0 = ldUVdx_0;

#line 1612
                }
                float lly_0 = length(ldUVdy_0);

#line 1613
                float2 ldUVdy_1;
                if(lly_0 > 0.5f)
                {

#line 1614
                    ldUVdy_1 = ldUVdy_0 * float2((0.5f / lly_0)) ;

#line 1614
                }
                else
                {

#line 1614
                    ldUVdy_1 = ldUVdy_0;

#line 1614
                }

#line 1614
                ldUVdx_0 = lTexRM_0;

#line 1614
                ldUVdy_0 = ldUVdy_1;

#line 1603
            }
            else
            {

#line 1603
                ldUVdx_0 = _S211;

#line 1603
                ldUVdy_0 = _S211;

#line 1603
            }

#line 1617
            float3 lNg_0 = normalize(cross(le1_0, le2_0));
            bool lOut_0 = (dot(lNg_0, _S173)) <= 0.0f;

#line 1618
            float3 lNout_0;
            if(lOut_0)
            {

#line 1619
                lNout_0 = lNg_0;

#line 1619
            }
            else
            {

#line 1619
                lNout_0 = - lNg_0;

#line 1619
            }

#line 1619
            float3 _S367 = vertexNormal_0(li0_0, &kernelContext_24);

            float3 _S368 = float3(lb0_0)  * _S367;

#line 1621
            float3 _S369 = vertexNormal_0(li1_0, &kernelContext_24);

#line 1621
            float3 _S370 = _S368 + float3(lb1_0)  * _S369;

#line 1621
            float3 _S371 = vertexNormal_0(li2_0, &kernelContext_24);

#line 1621
            float3 lNsObj_0 = _S370 + float3(lb2_0)  * _S371;

#line 1621
            float3 lNs_0;
            if((dot(lNsObj_0, lNsObj_0)) > 9.999999960041972e-13f)
            {

#line 1622
                float3 _S372 = transformNormal_0(_S360, lNsObj_0, &kernelContext_24);

                float3 lNs_1 = normalize(_S372);
                if((dot(lNs_1, lNg_0)) < 0.0f)
                {

#line 1625
                    lNs_0 = - lNs_1;

#line 1625
                }
                else
                {

#line 1625
                    lNs_0 = lNs_1;

#line 1625
                }

#line 1622
            }
            else
            {

#line 1622
                lNs_0 = lNg_0;

#line 1622
            }

#line 1622
            float3 lN_0;

#line 1628
            if(lOut_0)
            {

#line 1628
                lN_0 = lNs_0;

#line 1628
            }
            else
            {

#line 1628
                lN_0 = - lNs_0;

#line 1628
            }


            float3 lAlb_0 = float3((&kernelContext_24)->materials_0[lMi_0], (&kernelContext_24)->materials_0[lMi_0 + 1U], (&kernelContext_24)->materials_0[lMi_0 + 2U]);

#line 1631
            float3 lAlb_1;


            if(lTexBase_0 > 0U)
            {

#line 1634
                lAlb_1 = lAlb_0 * (((&(&kernelContext_24)->texHeap_0->textures_0)->data_0[lTexBase_0 - 1U]).sample(((&kernelContext_24)->texHeap_0->linearSampler_0), (luv_0), gradient2d((ldUVdx_0), (ldUVdy_0)))).xyz;

#line 1634
            }
            else
            {

#line 1634
                lAlb_1 = lAlb_0;

#line 1634
            }

            if(lTexMR_0 > 0U)
            {

#line 1636
                lTexRM_0 = (((&(&kernelContext_24)->texHeap_0->textures_0)->data_0[lTexMR_0 - 1U]).sample(((&kernelContext_24)->texHeap_0->linearSampler_0), (luv_0), gradient2d((ldUVdx_0), (ldUVdy_0)))).yz;

#line 1636
            }
            else
            {

#line 1636
                lTexRM_0 = _S234;

#line 1636
            }

#line 1636
            float3 lTexEmCol_0;

            if(lTexEm_0 > 0U)
            {

#line 1638
                lTexEmCol_0 = (((&(&kernelContext_24)->texHeap_0->textures_0)->data_0[lTexEm_0 - 1U]).sample(((&kernelContext_24)->texHeap_0->linearSampler_0), (luv_0), gradient2d((ldUVdx_0), (ldUVdy_0)))).xyz;

#line 1638
            }
            else
            {

#line 1638
                lTexEmCol_0 = _S235;

#line 1638
            }

#line 1638
            float3 lN_1;

            if(lTexNm_0 > 0U)
            {
                float _S373 = ld1_0.x;

#line 1642
                float _S374 = ld2_0.y;

#line 1642
                float _S375 = ld2_0.x;

#line 1642
                float _S376 = ld1_0.y;

#line 1642
                float detL_0 = _S373 * _S374 - _S375 * _S376;

#line 1642
                float3 _S377 = float3(detL_0) ;
                float3 dPduL_0 = (le1_0 * float3(_S374)  - le2_0 * float3(_S376) ) / _S377;
                float3 dPdvL_0 = (le2_0 * float3(_S373)  - le1_0 * float3(_S375) ) / _S377;
                float3 tgL_0 = dPduL_0 - lNs_0 * float3(dot(lNs_0, dPduL_0)) ;
                if((abs(detL_0)) > 9.99999968265522539e-21f)
                {

#line 1646
                    isVolWater_0 = (dot(tgL_0, tgL_0)) > 9.99999968265522539e-21f;

#line 1646
                }
                else
                {

#line 1646
                    isVolWater_0 = false;

#line 1646
                }

#line 1646
                if(isVolWater_0)
                {
                    float3 tgL_1 = normalize(tgL_0);
                    float3 btL_0 = cross(lNs_0, tgL_1);
                    if((dot(btL_0, dPdvL_0)) > 0.0f)
                    {

#line 1650
                        lN_1 = - btL_0;

#line 1650
                    }
                    else
                    {

#line 1650
                        lN_1 = btL_0;

#line 1650
                    }

                    float3 ntL_0 = (((&(&kernelContext_24)->texHeap_0->textures_0)->data_0[lTexNm_0 - 1U]).sample(((&kernelContext_24)->texHeap_0->linearSampler_0), (luv_0), gradient2d((ldUVdx_0), (ldUVdy_0)))).xyz * float3(2.0f)  - float3(1.0f) ;
                    uint _S378 = lMi_0 + 14U;

#line 1653
                    float3 lNs_2 = normalize(float3((ntL_0.x * (&kernelContext_24)->materials_0[_S378]))  * tgL_1 + float3((ntL_0.y * (&kernelContext_24)->materials_0[_S378]))  * lN_1 + float3(ntL_0.z)  * lNs_0);
                    if(lOut_0)
                    {

#line 1654
                        bg_0 = lNs_2;

#line 1654
                    }
                    else
                    {

#line 1654
                        bg_0 = - lNs_2;

#line 1654
                    }

#line 1654
                    lN_1 = bg_0;

#line 1646
                }
                else
                {

#line 1646
                    lN_1 = lN_0;

#line 1646
                }

#line 1640
            }
            else
            {

#line 1640
                lN_1 = lN_0;

#line 1640
            }

#line 1657
            float lSss_0 = (&kernelContext_24)->materials_0[lMi_0 + 24U];

            float lSssAvgR_0 = ((&kernelContext_24)->materials_0[lMi_0 + 25U] + (&kernelContext_24)->materials_0[lMi_0 + 26U] + (&kernelContext_24)->materials_0[lMi_0 + 27U]) * 0.3333333432674408f;
            float lSssSoft_0 = clamp(lSss_0 * lSssAvgR_0 * 8.0f, 0.0f, 0.72000002861022949f);
            bool _S379 = lSss_0 > 0.0010000000474974513f;

#line 1661
            float3 lNsss_0;

#line 1661
            if(_S379)
            {

#line 1661
                lNsss_0 = normalize(mix(lN_1, lN_0, float3(lSssSoft_0) ));

#line 1661
            }
            else
            {

#line 1661
                lNsss_0 = lN_1;

#line 1661
            }
            float _S380 = clamp(lSss_0 * (0.2800000011920929f + 4.8000001907348633f * lSssAvgR_0), 0.0f, 0.72000002861022949f);
            float lVolDens_0 = (&kernelContext_24)->materials_0[lMi_0 + 31U];
            float3 lVolAbs_0 = float3((&kernelContext_24)->materials_0[lMi_0 + 28U], (&kernelContext_24)->materials_0[lMi_0 + 29U], (&kernelContext_24)->materials_0[lMi_0 + 30U]);

            float lWoN_0 = dot(lN_1, wo_0);

#line 1666
            float3 lN_2;
            if(lWoN_0 < 0.05000000074505806f)
            {

#line 1667
                lN_2 = normalize(lN_1 + wo_0 * float3((0.05000000074505806f - lWoN_0)) );

#line 1667
            }
            else
            {

#line 1667
                lN_2 = lN_1;

#line 1667
            }


            thread float3 lT_0;

#line 1670
            thread float3 lB_0;
            basis_0(lN_2, &lT_0, &lB_0);
            float _S381 = max(dot(wo_0, lN_2), 9.9999997473787516e-05f);

#line 1672
            float3 lWoL_0 = float3(dot(wo_0, lT_0), dot(wo_0, lB_0), _S381);
            float lMetal_0 = (&kernelContext_24)->materials_0[lMi_0 + 6U] * lTexRM_0.y;
            float lRough_0 = (&kernelContext_24)->materials_0[lMi_0 + 7U] * lTexRM_0.x;
            float lTrans_0 = (&kernelContext_24)->materials_0[lMi_0 + 8U];
            float lIor_0 = (&kernelContext_24)->materials_0[lMi_0 + 9U];

#line 1676
            float lEta_0;
            if(lOut_0)
            {

#line 1677
                lEta_0 = lIor_0;

#line 1677
            }
            else
            {

#line 1677
                lEta_0 = 1.0f / lIor_0;

#line 1677
            }
            float lFSel_0 = fresnelDielectric_0(_S381, lEta_0);

            thread Surface_0 lSurf_0;
            (&lSurf_0)->albedo_0 = lAlb_1;
            (&lSurf_0)->metallic_0 = lMetal_0;
            float _S382 = max(lRough_0 * lRough_0, 0.0010000000474974513f);

#line 1683
            (&lSurf_0)->alpha_1 = _S382;
            (&lSurf_0)->alphaX_0 = _S382;
            (&lSurf_0)->alphaY_0 = _S382;
            (&lSurf_0)->transmission_0 = lTrans_0;
            (&lSurf_0)->ior_0 = lIor_0;
            (&lSurf_0)->eta_1 = lEta_0;
            (&lSurf_0)->dispersion_0 = (&kernelContext_24)->materials_0[lMi_0 + 21U];
            (&lSurf_0)->fSel_0 = lFSel_0;
            if(lOut_0)
            {

#line 1691
                pixelAspect_0 = (&kernelContext_24)->materials_0[lMi_0 + 15U];

#line 1691
            }
            else
            {

#line 1691
                pixelAspect_0 = 0.0f;

#line 1691
            }

#line 1691
            (&lSurf_0)->coat_0 = pixelAspect_0;
            uint _S383 = lMi_0 + 16U;

#line 1692
            (&lSurf_0)->coatAlpha_0 = max((&kernelContext_24)->materials_0[_S383] * (&kernelContext_24)->materials_0[_S383], 0.0010000000474974513f);
            (&lSurf_0)->coatP_0 = pixelAspect_0 * fresnelDielectric_0(_S381, 1.5f);
            if(lOut_0)
            {

#line 1694
                bg_0 = float3((&kernelContext_24)->materials_0[lMi_0 + 18U], (&kernelContext_24)->materials_0[lMi_0 + 19U], (&kernelContext_24)->materials_0[lMi_0 + 20U]);

#line 1694
            }
            else
            {

#line 1694
                bg_0 = _S222;

#line 1694
            }

#line 1694
            (&lSurf_0)->sheenColor_0 = bg_0;
            float _S384 = max(bg_0.x, max(bg_0.y, bg_0.z));
            float _S385 = max((&kernelContext_24)->materials_0[lMi_0 + 17U], 0.070000000298023224f);
            (&lSurf_0)->sheenAlpha_0 = _S385 * _S385;
            if(_S384 > 0.0f)
            {

#line 1698
                float _S386 = sheenAlbedo_0(_S381, _S385, &kernelContext_24);

#line 1698
                sss_1 = _S384 * _S386;

#line 1698
            }
            else
            {

#line 1698
                sss_1 = 0.0f;

#line 1698
            }

#line 1698
            (&lSurf_0)->sheenP_0 = sss_1;

#line 1703
            float3 lEmit_0 = float3((&kernelContext_24)->materials_0[lMi_0 + 3U], (&kernelContext_24)->materials_0[lMi_0 + 4U], (&kernelContext_24)->materials_0[lMi_0 + 5U]) * lTexEmCol_0;
            float3 _S387 = lP_0 + lNout_0 * _S280;

#line 1704
            uint _S388 = recvMask_0(lInstIdx_0, &kernelContext_24);

#line 1704
            li_0 = 0U;

#line 1704
            float3 lDirect_0 = _S222;

#line 1704
            float3 lSpec_2 = _S222;


            for(;;)
            {

#line 1707
                if(li_0 < lightCount_0)
                {
                }
                else
                {

#line 1707
                    break;
                }
                uint o_10 = li_0 * 20U;
                uint kind_1 = (&kernelContext_24)->lights_0[o_10];
                if(kind_1 == 3U)
                {

#line 1711
                    isVolWater_0 = true;

#line 1711
                }
                else
                {

#line 1711
                    isVolWater_0 = ((&kernelContext_24)->lights_0[o_10 + 14U] & _S388) == 0U;

#line 1711
                }

#line 1711
                if(isVolWater_0)
                {

#line 1711
                    lSpec_0 = lSpec_2;
                    li_0 = li_0 + 1U;

#line 1712
                    lSpec_2 = lSpec_0;

#line 1707
                    continue;
                }

#line 1713
                float3 col_1 = float3((as_type<float>(((&kernelContext_24)->lights_0[o_10 + 1U]))), (as_type<float>(((&kernelContext_24)->lights_0[o_10 + 2U]))), (as_type<float>(((&kernelContext_24)->lights_0[o_10 + 3U])))) * float3((as_type<float>(((&kernelContext_24)->lights_0[o_10 + 4U])))) ;
                float3 vec_1 = float3((as_type<float>(((&kernelContext_24)->lights_0[o_10 + 5U]))), (as_type<float>(((&kernelContext_24)->lights_0[o_10 + 6U]))), (as_type<float>(((&kernelContext_24)->lights_0[o_10 + 7U]))));



                if(kind_1 == 1U)
                {

#line 1718
                    wi_1 = - normalize(vec_1);

#line 1718
                    dist_0 = 1.00000001504746622e+30f;

#line 1718
                    liRad_0 = col_1;

#line 1718
                }
                else
                {

#line 1726
                    float3 toL_3 = vec_1 - lP_0;
                    float _S389 = max(dot(toL_3, toL_3), 9.99999993922529029e-09f);
                    float dist_5 = sqrt(_S389);
                    float3 wi_6 = toL_3 / float3(dist_5) ;
                    float3 liRad_2 = col_1 / float3(_S389) ;
                    uint _S390 = o_10 + 15U;

#line 1731
                    if((&kernelContext_24)->lights_0[_S390] != 0U)
                    {

#line 1731
                        float _S391 = iesFactor_0((&kernelContext_24)->lights_0[_S390] - 1U, - wi_6, &kernelContext_24);

#line 1731
                        wi_1 = liRad_2 * float3(_S391) ;

#line 1731
                    }
                    else
                    {

#line 1731
                        wi_1 = liRad_2;

#line 1731
                    }

                    if(kind_1 == 2U)
                    {

                        float att_1 = saturate(dot(float3((as_type<float>(((&kernelContext_24)->lights_0[o_10 + 8U]))), (as_type<float>(((&kernelContext_24)->lights_0[o_10 + 9U]))), (as_type<float>(((&kernelContext_24)->lights_0[o_10 + 10U])))), - wi_6) * (as_type<float>(((&kernelContext_24)->lights_0[o_10 + 11U]))) + (as_type<float>(((&kernelContext_24)->lights_0[o_10 + 12U]))));

#line 1736
                        liRad_0 = wi_1 * float3((att_1 * att_1)) ;

#line 1733
                    }
                    else
                    {

#line 1733
                        liRad_0 = wi_1;

#line 1733
                    }

#line 1733
                    wi_1 = wi_6;

#line 1733
                    dist_0 = dist_5;

#line 1718
                }

#line 1740
                float c_3 = dot(lN_2, wi_1);
                if(_S379)
                {

#line 1741
                    float _S392 = 1.0f + _S380;

#line 1741
                    lcWrap_0 = max(0.0f, (dot(lNsss_0, wi_1) + _S380) / (_S392 * _S392));

#line 1741
                }
                else
                {

#line 1741
                    lcWrap_0 = max(c_3, 0.0f);

#line 1741
                }
                bool _S393 = c_3 > 0.0f;

#line 1742
                if(_S393)
                {

#line 1742
                    _S283 = true;

#line 1742
                }
                else
                {

#line 1742
                    if(_S379)
                    {

#line 1742
                        _S283 = lcWrap_0 > 0.0f;

#line 1742
                    }
                    else
                    {

#line 1742
                        _S283 = false;

#line 1742
                    }

#line 1742
                }

#line 1742
                if(_S283)
                {

#line 1742
                    float _S394 = shadowTransmittance_0(_S387, wi_1, dist_0 * 0.99900001287460327f, &kernelContext_24);


                    if(_S379)
                    {

#line 1745
                        lLift_0 = lSss_0 * clamp(lSssAvgR_0 * 2.5999999046325684f, 0.0f, 0.2199999988079071f);

#line 1745
                    }
                    else
                    {

#line 1745
                        lLift_0 = 0.0f;

#line 1745
                    }

#line 1745
                    float dTr_0;
                    if(_S379)
                    {

#line 1746
                        dTr_0 = mix(_S394, max(_S394, lLift_0), lSss_0 * 0.69999998807907104f);

#line 1746
                    }
                    else
                    {

#line 1746
                        dTr_0 = _S394;

#line 1746
                    }
                    thread Lobes_0 l_3;
                    (&l_3)->diffuse_0 = _S222;
                    (&l_3)->specular_0 = _S222;
                    if(_S393)
                    {
                        float3 wiL_4 = float3(dot(wi_1, lT_0), dot(wi_1, lB_0), c_3);

#line 1752
                        thread Surface_0 _S395 = lSurf_0;

#line 1752
                        Lobes_0 _S396 = evalLobes_0(&_S395, lWoL_0, wiL_4, &kernelContext_24);
                        l_3 = _S396;

#line 1750
                    }

#line 1755
                    if(_S379)
                    {

#line 1755
                        _S159 = lcWrap_0 > 0.0f;

#line 1755
                    }
                    else
                    {

#line 1755
                        _S159 = false;

#line 1755
                    }

#line 1755
                    if(_S159)
                    {

                        (&l_3)->diffuse_0 = mix((&l_3)->diffuse_0, lAlb_1 * float3(((1.0f - lMetal_0) * (1.0f - lTrans_0) * (1.0f - lFSel_0) * (1.0f - (&lSurf_0)->coatP_0) / 3.1415927410125732f))  * float3(lcWrap_0) , float3(lSss_0) );

#line 1755
                    }

#line 1761
                    float3 lSpec_3 = lSpec_2 + (&l_3)->specular_0 * liRad_0 * float3(_S394) ;

#line 1761
                    lSpec_0 = lDirect_0 + (&l_3)->diffuse_0 * liRad_0 * float3(dTr_0) ;

#line 1761
                    lSpec_1 = lSpec_3;

#line 1742
                }
                else
                {

#line 1742
                    lSpec_0 = lDirect_0;

#line 1742
                    lSpec_1 = lSpec_2;

#line 1742
                }

#line 1742
                lDirect_0 = lSpec_0;

#line 1742
                lSpec_0 = lSpec_1;

#line 1707
                li_0 = li_0 + 1U;

#line 1707
                lSpec_2 = lSpec_0;

#line 1707
            }

#line 1764
            if(_S321)
            {

#line 1764
                isVolWater_0 = true;

#line 1764
            }
            else
            {

#line 1764
                isVolWater_0 = promotedGuide_0;

#line 1764
            }

#line 1764
            if(isVolWater_0)
            {

#line 1764
                if(hasEnv_0)
                {

#line 1764
                    _S283 = true;

#line 1764
                }
                else
                {

#line 1764
                    _S283 = any(sky_0 > (float3(0.0f) ));

#line 1764
                }

#line 1764
            }
            else
            {

#line 1764
                _S283 = false;

#line 1764
            }

#line 1764
            if(_S283)
            {
                if(_S321)
                {

#line 1766
                    dist_0 = _S320;

#line 1766
                }
                else
                {

#line 1766
                    dist_0 = 0.75f;

#line 1766
                }

                if(hasEnv_0)
                {

#line 1768
                    float3 _S397 = envRadiance_0(lNsss_0, &kernelContext_24);

#line 1768
                    float3 _S398 = float3(0.5f)  * _S397;

#line 1768
                    float3 _S399 = envRadiance_0(normalize(lNsss_0 + lT_0), &kernelContext_24);

#line 1768
                    float3 _S400 = float3(0.25f) ;

#line 1768
                    float3 _S401 = _S398 + _S400 * _S399;

#line 1768
                    float3 _S402 = envRadiance_0(normalize(lNsss_0 + lB_0), &kernelContext_24);

#line 1768
                    wi_1 = _S401 + _S400 * _S402;

#line 1768
                }
                else
                {

#line 1768
                    wi_1 = sky_0;

#line 1768
                }

                if(hasEnv_0)
                {

#line 1770
                    float3 _S403 = envRadiance_0(reflect(- wo_0, lN_2), &kernelContext_24);

#line 1770
                    liRad_0 = _S403;

#line 1770
                }
                else
                {

#line 1770
                    liRad_0 = sky_0;

#line 1770
                }

                float3 lkS_0 = clamp(schlick_0(mix(float3(lFSel_0) , lAlb_1, float3(lMetal_0) ), _S381) * float3((1.0f - lRough_0 * 0.64999997615814209f))  + float3((&lSurf_0)->coatP_0) , _S222, _S235);

                float3 _S404 = float3(dist_0)  * float3(((1.0f - lMetal_0) * (1.0f - lTrans_0) * (1.0f - lFSel_0)))  * lAlb_1 * wi_1;
                if(_S321)
                {

#line 1775
                    lSpec_0 = lSpec_2 + float3(dist_0)  * lkS_0 * liRad_0;

#line 1775
                }
                else
                {

#line 1775
                    lSpec_0 = lSpec_2;

#line 1775
                }

#line 1775
                wi_1 = _S404;

#line 1764
            }
            else
            {

#line 1764
                wi_1 = _S222;

#line 1764
                lSpec_0 = lSpec_2;

#line 1764
            }

#line 1779
            float3 wL_0 = remain_1 * float3(opL_2) ;
            float3 directDiffuse_6 = directDiffuse_1 + wL_0 * lDirect_0;
            float3 indirectDiffuse_5 = indirectDiffuse_3 + wL_0 * wi_1;
            float3 specular_8 = specular_2 + wL_0 * lSpec_0;
            float3 emission_5 = emission_3 + wL_0 * lEmit_0;
            float3 remain_3 = remain_1 * float3((1.0f - opL_2)) ;

            if(!promotedGuide_0)
            {

#line 1786
                if(opL_2 >= 0.34999999403953552f)
                {

#line 1786
                    _S159 = true;

#line 1786
                }
                else
                {

#line 1786
                    _S159 = lVolDens_0 > 0.0f;

#line 1786
                }

#line 1786
            }
            else
            {

#line 1786
                _S159 = false;

#line 1786
            }

#line 1786
            bool promotedGuide_1;

#line 1786
            bool hasTexturedRM_1;

#line 1786
            if(_S159)
            {
                float lDepth_0 = max(curT_0, 0.0f) * - camDir_1.z;
                if(_S379)
                {

#line 1789
                    liRad_0 = normalize(mix(lN_2, lN_0, float3(clamp(lSss_0 * 0.64999997615814209f, 0.0f, 0.75f)) ));

#line 1789
                }
                else
                {

#line 1789
                    liRad_0 = lN_2;

#line 1789
                }

#line 1789
                *((&kernelContext_24)->albedoDepth_0+pixel_2) = packed_float4(float4(mix(lAlb_1, albedo_2, _S337), lDepth_0)) ;


                (&kernelContext_24)->texGuideOut_0.write(float4(liRad_0, lDepth_0),_S258);
                uint _S405 = lInstIdx_0 + 1U;

#line 1793
                uint _S406 = lMatIdx_0 + 1U;

#line 1793
                (&kernelContext_24)->texIdsOut_0.write(uint4(_S405, _S406, int(0), int(0)),_S258);
                if(fullGbuf_0)
                {
                    uint _S407 = 3U * pixel_2;

#line 1796
                    *((&kernelContext_24)->normalsOut_0+_S407) = liRad_0.x;
                    *((&kernelContext_24)->normalsOut_0+(_S407 + 1U)) = liRad_0.y;
                    *((&kernelContext_24)->normalsOut_0+(_S407 + 2U)) = liRad_0.z;
                    *((&kernelContext_24)->objectIds_0+pixel_2) = _S405;
                    *((&kernelContext_24)->materialIds_0+pixel_2) = _S406;

#line 1794
                }

#line 1803
                if(lVolDens_0 > 0.0f)
                {

#line 1803
                    sssWrap_0 = lum_0(wL_0 / float3(max(opL_2, 0.0010000000474974513f)) );

#line 1803
                }
                else
                {

#line 1803
                    sssWrap_0 = lum_0(wL_0);

#line 1803
                }

#line 1803
                promotedGuide_1 = true;

#line 1803
                dist_0 = sssWrap_0;

#line 1803
                lcWrap_0 = lRough_0;

#line 1803
                lLift_0 = lMetal_0;

#line 1803
                hasTexturedRM_1 = true;

#line 1786
            }
            else
            {

#line 1786
                promotedGuide_1 = promotedGuide_0;

#line 1786
                dist_0 = giWeight_0;

#line 1786
                lcWrap_0 = packedRough_0;

#line 1786
                lLift_0 = packedMetal_0;

#line 1786
                hasTexturedRM_1 = hasTexturedRM_0;

#line 1786
            }

#line 1786
            bool _S408;

#line 1809
            if(lVolDens_0 > 0.0f)
            {

#line 1809
                _S408 = lOut_0;

#line 1809
            }
            else
            {

#line 1809
                _S408 = false;

#line 1809
            }

#line 1809
            bool _S409;

#line 1809
            if(_S408)
            {

#line 1809
                _S409 = opL_2 < 0.99500000476837158f;

#line 1809
            }
            else
            {

#line 1809
                _S409 = false;

#line 1809
            }

#line 1809
            bool inWater_2;

#line 1809
            if(_S409)
            {

                float3 _S410 = ((_S235 - lVolAbs_0) * _S341 + _S342) * float3(lVolDens_0) ;

#line 1812
                uint sli_0 = 0U;

                for(;;)
                {

#line 1814
                    if(sli_0 < lightCount_0)
                    {
                    }
                    else
                    {

#line 1814
                        liRad_0 = _S222;

#line 1814
                        break;
                    }
                    uint so_1 = sli_0 * 20U;
                    if((&kernelContext_24)->lights_0[so_1] == 1U)
                    {
                        float3 sWi_1 = - normalize(float3((as_type<float>(((&kernelContext_24)->lights_0[so_1 + 5U]))), (as_type<float>(((&kernelContext_24)->lights_0[so_1 + 6U]))), (as_type<float>(((&kernelContext_24)->lights_0[so_1 + 7U])))));
                        float _S411 = sWi_1.y;

#line 1820
                        if(_S411 > 0.0f)
                        {

#line 1820
                            float _S412 = shadowTransmittance_0(lP_0 + lNout_0 * float3(0.0020000000949949026f) , sWi_1, 1.00000001504746622e+30f, &kernelContext_24);

#line 1820
                            liRad_0 = clamp(float3((as_type<float>(((&kernelContext_24)->lights_0[so_1 + 1U]))), (as_type<float>(((&kernelContext_24)->lights_0[so_1 + 2U]))), (as_type<float>(((&kernelContext_24)->lights_0[so_1 + 3U])))) * float3((as_type<float>(((&kernelContext_24)->lights_0[so_1 + 4U]))))  * float3((0.012000000104308128f * _S411 * _S412)) , _S222, float3(0.2800000011920929f) );

#line 1820
                        }
                        else
                        {

#line 1820
                            liRad_0 = _S222;

#line 1820
                        }

#line 1826
                        break;
                    }

#line 1814
                    sli_0 = sli_0 + 1U;

#line 1814
                }

#line 1829
                if(hasEnv_0)
                {

#line 1829
                    float3 _S413 = envRadiance_0(float3(0.0f, 1.0f, 0.0f), &kernelContext_24);

#line 1829
                    ns_0 = _S413;

#line 1829
                }
                else
                {

#line 1829
                    ns_0 = sky_0;

#line 1829
                }

#line 1829
                float3 _S414 = lVolAbs_0 * (_S347 * ns_0 + liRad_0);

#line 1829
                inWater_2 = true;

#line 1829
                liRad_0 = _S414;

#line 1829
                lSpec_1 = _S410;

#line 1809
            }
            else
            {

#line 1809
                inWater_2 = inWater_1;

#line 1809
                liRad_0 = waterBodyColor_0;

#line 1809
                lSpec_1 = waterSigmaA_0;

#line 1809
            }

#line 1831
            if(opL_2 >= 0.99500000476837158f)
            {

#line 1831
                giWeight_0 = dist_0;

#line 1831
                packedRough_0 = lcWrap_0;

#line 1831
                packedMetal_0 = lLift_0;

#line 1831
                hasTexturedRM_0 = hasTexturedRM_1;

#line 1831
                directDiffuse_1 = directDiffuse_6;

#line 1831
                indirectDiffuse_1 = indirectDiffuse_5;

#line 1831
                specular_2 = specular_8;

#line 1831
                emission_3 = emission_5;
                break;
            }

#line 1832
            inWater_0 = inWater_2;

#line 1832
            waterBodyColor_0 = liRad_0;

#line 1832
            promotedGuide_0 = promotedGuide_1;

#line 1832
            waterSigmaA_0 = lSpec_1;

#line 1832
            giWeight_0 = dist_0;

#line 1832
            packedRough_0 = lcWrap_0;

#line 1832
            packedMetal_0 = lLift_0;

#line 1832
            hasTexturedRM_0 = hasTexturedRM_1;

#line 1832
            remain_0 = remain_3;

#line 1832
            indirectDiffuse_1 = indirectDiffuse_5;

#line 1832
            emission_3 = emission_5;

#line 1832
            directDiffuse_1 = directDiffuse_6;

#line 1832
            specular_2 = specular_8;

#line 1513
            uint _S359 = layer_1 + 1U;

#line 1513
            curOrg_0 = _S355;

#line 1513
            layer_1 = _S359;

#line 1513
            visRatio_0 = curT_0;

#line 1513
        }

#line 1463
    }
    else
    {

#line 1463
        giWeight_0 = 1.0f;

#line 1463
        packedRough_0 = rough_1;

#line 1463
        packedMetal_0 = metallic_2;

#line 1463
        hasTexturedRM_0 = _S239;

#line 1463
        emission_3 = emission_2;

#line 1463
    }

#line 1836
    if(!skipBeauty_0)
    {
        float3 total_0 = directDiffuse_1 + indirectDiffuse_1 + specular_2 + emission_3;
        uint _S415 = 3U * pixel_2;

#line 1839
        *((&kernelContext_24)->beautyOut_0+_S415) = total_0.x;
        *((&kernelContext_24)->beautyOut_0+(_S415 + 1U)) = total_0.y;
        *((&kernelContext_24)->beautyOut_0+(_S415 + 2U)) = total_0.z;

#line 1836
    }

#line 1843
    if(visTotal_1 > 9.99999997475242708e-07f)
    {

#line 1843
        visRatio_0 = clamp(visLit_1 / visTotal_1, 0.0f, 1.0f);

#line 1843
    }
    else
    {

#line 1843
        visRatio_0 = 1.0f;

#line 1843
    }
    (&kernelContext_24)->texDirectOut_0.write(float4(directDiffuse_1, visRatio_0),_S258);
    (&kernelContext_24)->texIndirectOut_0.write(float4(indirectDiffuse_1, giWeight_0),_S258);
    (&kernelContext_24)->texSpecOut_0.write(float4(specular_2, packRoughMetal_0(packedRough_0, packedMetal_0, hasTexturedRM_0)),_S258);
    (&kernelContext_24)->texEmissiveOut_0.write(float4(emission_3, 0.0f),_S258);

    if(writeLightingCompiled_0)
    {
    }
    else
    {

#line 1849
        writeLighting_0 = false;

#line 1849
    }

#line 1849
    if(writeLighting_0)
    {
        uint slotMask_1 = ((&kernelContext_24)->params_0[47U] >> 8U) & 15U;

#line 1851
        thread array<SlotAccum_0, int(4)> _S416 = slots_2;

#line 1851
        thread array<float3, int(8)> _S417 = lightGroups_1;

#line 1851
        writeLightingFull_0(pixel_2, directDiffuse_1, indirectDiffuse_1, specular_2, emission_3, visLit_1, visTotal_1, &_S416, slotMask_1, &_S417, &kernelContext_24);

#line 1849
    }

#line 1854
    return;
}

