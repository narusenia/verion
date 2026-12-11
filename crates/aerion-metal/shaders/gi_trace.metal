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


#line 56 "shaders/aerion/gi_trace.slang"
struct KernelContext_0
{
    uint device* params_0;
    texture2d<uint, access::sample> curIds_0;
    texture2d<float, access::sample> curGuide_0;
    float device* albedoDepth_0;
    float device* materials_0;
    texture2d<float, access::sample> prevDirect_0;
    texture2d<float, access::sample> prevIndirect_0;
    texture2d<float, access::sample> prevSpec_0;
    texture2d<float, access::sample> prevEmissive_0;
    metal::raytracing::acceleration_structure<metal::raytracing::instancing> scene_0;
    float device* envPixels_0;
    uint device* instances_0;
    uint device* indices_0;
    float device* positions_0;
    float device* vnormals_0;
    float device* uvs_0;
    TexHeap_default_0 constant* texHeap_0;
    uint device* hashKeys_0;
    float device* hashRadiance_0;
    uint device* lights_0;
    float device* emitCdf_0;
    float device* emitters_0;
    uint device* hashAccum_0;
    texture2d<float, access::read_write> texIndirectOut_0;
    texture2d<float, access::read_write> texSpecOut_0;
    float device* beautyOut_0;
    float device* lightingOut_0;
};


#line 58
float pf_0(uint i_0, KernelContext_0 thread* kernelContext_0)
{

#line 58
    return (as_type<float>((kernelContext_0->params_0[i_0])));
}


#line 188
float3 pixelRayDir_0(float2 px_0, uint w_0, uint h_0, float t_0, float aspect_0, float3 thread* camDir_0, KernelContext_0 thread* kernelContext_1)
{
    float _S1 = 2.0f * px_0.x / float(w_0) - 1.0f;

#line 190
    float _S2 = pf_0(17U, kernelContext_1);

#line 190
    float u_0 = (_S1 + _S2) * aspect_0 * t_0;
    float _S3 = 1.0f - 2.0f * px_0.y / float(h_0);

#line 191
    float _S4 = pf_0(18U, kernelContext_1);
    *camDir_0 = normalize(float3(u_0, (_S3 + _S4) * t_0, -1.0f));
    thread float3 worldDir_0;

#line 193
    uint r_0 = 0U;
    for(;;)
    {

#line 194
        if(r_0 < 3U)
        {
        }
        else
        {

#line 194
            break;
        }
        uint o_0 = 21U + 4U * r_0;

#line 196
        uint _S5 = r_0;

#line 196
        float _S6 = pf_0(o_0, kernelContext_1);
        float _S7 = _S6 * (*camDir_0).x;

#line 197
        float _S8 = pf_0(o_0 + 1U, kernelContext_1);

#line 197
        float _S9 = _S7 + _S8 * (*camDir_0).y;

#line 197
        float _S10 = pf_0(o_0 + 2U, kernelContext_1);

#line 197
        worldDir_0[_S5] = _S9 + _S10 * (*camDir_0).z;

#line 194
        r_0 = r_0 + 1U;

#line 194
    }

#line 199
    return normalize(worldDir_0);
}


#line 170
float fresnelDielectric_0(float cosi_0, float eta_0)
{
    float s2_0 = (1.0f - cosi_0 * cosi_0) / (eta_0 * eta_0);
    if(s2_0 >= 1.0f)
    {

#line 174
        return 1.0f;
    }

#line 175
    float cost_0 = sqrt(max(1.0f - s2_0, 0.0f));
    float _S11 = eta_0 * cost_0;

#line 176
    float rs_0 = (cosi_0 - _S11) / (cosi_0 + _S11);
    float _S12 = eta_0 * cosi_0;

#line 177
    float rp_0 = (_S12 - cost_0) / (_S12 + cost_0);
    return 0.5f * (rs_0 * rs_0 + rp_0 * rp_0);
}


#line 63
uint pcgHash_0(uint v_0)
{
    uint state_0 = v_0 * 747796405U + 2891336453U;
    uint word_0 = ((state_0 >> ((state_0 >> 28U) + 4U)) ^ state_0) * 277803737U;
    return (word_0 >> 22U) ^ word_0;
}

float hash01_0(uint seed_0)
{
    return float((pcgHash_0(seed_0)) >> 8U) * 5.9604644775390625e-08f;
}


#line 132
void basis_0(float3 n_0, float3 thread* t_1, float3 thread* b_0)
{
    float _S13 = n_0.z;

#line 134
    float s_0;

#line 134
    if(_S13 >= 0.0f)
    {

#line 134
        s_0 = 1.0f;

#line 134
    }
    else
    {

#line 134
        s_0 = -1.0f;

#line 134
    }
    float a_0 = -1.0f / (s_0 + _S13);
    float _S14 = n_0.x;

#line 136
    float _S15 = n_0.y;

#line 136
    float k_0 = _S14 * _S15 * a_0;
    *t_1 = float3(1.0f + s_0 * _S14 * _S14 * a_0, s_0 * k_0, - s_0 * _S14);
    *b_0 = float3(k_0, s_0 + _S15 * _S15 * a_0, - _S15);
    return;
}


#line 141
float3 cosineHemisphere_0(float u1_0, float u2_0, float3 n_1)
{
    float r_1 = sqrt(max(u1_0, 0.0f));
    float phi_0 = 6.2831854820251465f * u2_0;
    float x_0 = r_1 * cos(phi_0);
    float y_0 = r_1 * sin(phi_0);
    float z_0 = sqrt(max(1.0f - u1_0, 0.0f));
    thread float3 t_2;

#line 148
    thread float3 b_1;
    basis_0(n_1, &t_2, &b_1);
    return normalize(t_2 * float3(x_0)  + b_1 * float3(y_0)  + n_1 * float3(z_0) );
}


#line 203
bool projectCurScreen_0(float3 pWorld_0, float w_1, float h_1, float aspect_1, float tanHalf_0, float2 thread* px_1, float thread* linZ_0, KernelContext_0 thread* kernelContext_2)
{
    thread float3 pc_0;

#line 205
    uint r_2 = 0U;
    for(;;)
    {

#line 206
        if(r_2 < 3U)
        {
        }
        else
        {

#line 206
            break;
        }
        uint o_1 = 33U + 4U * r_2;

#line 208
        uint _S16 = r_2;

#line 208
        float _S17 = pf_0(o_1, kernelContext_2);
        float _S18 = _S17 * pWorld_0.x;

#line 209
        float _S19 = pf_0(o_1 + 1U, kernelContext_2);

#line 209
        float _S20 = _S18 + _S19 * pWorld_0.y;

#line 209
        float _S21 = pf_0(o_1 + 2U, kernelContext_2);

#line 209
        float _S22 = _S20 + _S21 * pWorld_0.z;

#line 209
        float _S23 = pf_0(o_1 + 3U, kernelContext_2);

#line 209
        pc_0[_S16] = _S22 + _S23;

#line 206
        r_2 = r_2 + 1U;

#line 206
    }

#line 211
    float _S24 = - pc_0.z;

#line 211
    *linZ_0 = _S24;
    if(_S24 <= 9.9999997473787516e-05f)
    {
        *px_1 = float2(-1.0f) ;
        return false;
    }

    float v_1 = pc_0.y / *linZ_0;
    float _S25 = pc_0.x / *linZ_0 / (aspect_1 * tanHalf_0);

#line 219
    float _S26 = pf_0(17U, kernelContext_2);

#line 219
    float ndcX_0 = _S25 - _S26;
    float _S27 = v_1 / tanHalf_0;

#line 220
    float _S28 = pf_0(18U, kernelContext_2);
    float _S29 = 0.5f * (ndcX_0 + 1.0f) * w_1;

#line 221
    *px_1 = float2(_S29, 0.5f * (1.0f - (_S27 - _S28)) * h_1);

#line 221
    bool _S30;
    if(_S29 >= 0.0f)
    {

#line 222
        _S30 = ((*px_1).x) < w_1;

#line 222
    }
    else
    {

#line 222
        _S30 = false;

#line 222
    }

#line 222
    if(_S30)
    {

#line 222
        _S30 = ((*px_1).y) >= 0.0f;

#line 222
    }
    else
    {

#line 222
        _S30 = false;

#line 222
    }

#line 222
    if(_S30)
    {

#line 222
        _S30 = ((*px_1).y) < h_1;

#line 222
    }
    else
    {

#line 222
        _S30 = false;

#line 222
    }

#line 222
    return _S30;
}


#line 318
bool screenSpaceTrace_0(float3 origin_0, float3 dir_0, float w_2, float h_2, float aspect_2, float tanHalf_1, float baseCell_0, bool includeEmissiveAndSpec_0, float jitter_0, float3 thread* outRad_0, KernelContext_0 thread* kernelContext_3)
{

#line 330
    *outRad_0 = float3(0.0f) ;
    float _S31 = max(baseCell_0 * 0.34999999403953552f, 0.019999999552965164f) * (0.5f + jitter_0);

#line 331
    uint s_1 = 0U;

#line 331
    float t_3 = _S31;

    for(;;)
    {

#line 333
        if(s_1 < 8U)
        {
        }
        else
        {

#line 333
            break;
        }

        thread float2 sp_0;
        thread float rayZ_0;

#line 337
        bool _S32 = projectCurScreen_0(origin_0 + dir_0 * float3(t_3) , w_2, h_2, aspect_2, tanHalf_1, &sp_0, &rayZ_0, kernelContext_3);
        if(!_S32)
        {

#line 339
            return false;
        }
        int3 _S33 = int3(int2(int(sp_0.x), int(sp_0.y)), int(0));
        if((((kernelContext_3->curIds_0).read(vec<uint,2>(((_S33)).xy), uint(((_S33)).z)).xy).x) != 0U)
        {
            float4 hG_0 = ((kernelContext_3->curGuide_0).read(vec<uint,2>(((_S33)).xy), uint(((_S33)).z)));

            float dz_0 = rayZ_0 - hG_0.w;
            float _S34 = max(t_3 * 0.34999999403953552f, baseCell_0 * 0.75f);

#line 347
            bool _S35;
            if(dz_0 > 0.0099999997764825821f)
            {

#line 348
                _S35 = dz_0 < _S34;

#line 348
            }
            else
            {

#line 348
                _S35 = false;

#line 348
            }

#line 348
            bool _S36;

#line 348
            if(_S35)
            {

#line 348
                _S36 = (dot(hG_0.xyz, dir_0)) < 0.15000000596046448f;

#line 348
            }
            else
            {

#line 348
                _S36 = false;

#line 348
            }

#line 348
            if(_S36)
            {
                float3 rad_0 = ((kernelContext_3->prevDirect_0).read(vec<uint,2>(((_S33)).xy), uint(((_S33)).z))).xyz + ((kernelContext_3->prevIndirect_0).read(vec<uint,2>(((_S33)).xy), uint(((_S33)).z))).xyz;

#line 350
                float3 rad_1;
                if(includeEmissiveAndSpec_0)
                {

#line 351
                    rad_1 = rad_0 + (((kernelContext_3->prevSpec_0).read(vec<uint,2>(((_S33)).xy), uint(((_S33)).z))).xyz + ((kernelContext_3->prevEmissive_0).read(vec<uint,2>(((_S33)).xy), uint(((_S33)).z))).xyz);

#line 351
                }
                else
                {

#line 351
                    rad_1 = rad_0;

#line 351
                }

                *outRad_0 = rad_1;
                return true;
            }

#line 342
        }

#line 357
        float t_4 = t_3 * 1.5499999523162842f;

#line 333
        s_1 = s_1 + 1U;

#line 333
        t_3 = t_4;

#line 333
    }

#line 359
    return false;
}


#line 88
float3 envRadiance_0(float3 d_0, KernelContext_0 thread* kernelContext_4)
{
    uint w_3 = kernelContext_4->params_0[7U];
    uint h_3 = kernelContext_4->params_0[8U];

#line 96
    uint o_2 = 3U * (min(uint(acos(clamp(d_0.y, -1.0f, 1.0f)) / 3.1415927410125732f * float(h_3)), h_3 - 1U) * w_3 + min(uint((atan2(d_0.x, - d_0.z) * 0.15915493667125702f + 0.5f) * float(w_3)), w_3 - 1U));
    return float3(kernelContext_4->envPixels_0[o_2], kernelContext_4->envPixels_0[o_2 + 1U], kernelContext_4->envPixels_0[o_2 + 2U]);
}


#line 60
float3 vertexPos_0(uint v_2, KernelContext_0 thread* kernelContext_5)
{

#line 60
    uint _S37 = 3U * v_2;

#line 60
    return float3(kernelContext_5->positions_0[_S37], kernelContext_5->positions_0[_S37 + 1U], kernelContext_5->positions_0[_S37 + 2U]);
}


#line 108
float3 transformPoint_0(uint base_0, float3 p_0, KernelContext_0 thread* kernelContext_6)
{
    thread float3 r_3;

#line 110
    uint row_0 = 0U;
    for(;;)
    {

#line 111
        if(row_0 < 3U)
        {
        }
        else
        {

#line 111
            break;
        }
        uint o_3 = base_0 + 4U * row_0;
        r_3[row_0] = (as_type<float>((kernelContext_6->instances_0[o_3]))) * p_0.x + (as_type<float>((kernelContext_6->instances_0[o_3 + 1U]))) * p_0.y + (as_type<float>((kernelContext_6->instances_0[o_3 + 2U]))) * p_0.z + (as_type<float>((kernelContext_6->instances_0[o_3 + 3U])));

#line 111
        row_0 = row_0 + 1U;

#line 111
    }

#line 119
    return r_3;
}


#line 61
float3 vertexNormal_0(uint v_3, KernelContext_0 thread* kernelContext_7)
{

#line 61
    uint _S38 = 3U * v_3;

#line 61
    return float3(kernelContext_7->vnormals_0[_S38], kernelContext_7->vnormals_0[_S38 + 1U], kernelContext_7->vnormals_0[_S38 + 2U]);
}


#line 122
float3 transformNormal_0(uint base_1, float3 n_2, KernelContext_0 thread* kernelContext_8)
{
    float3 r0_0 = float3((as_type<float>((kernelContext_8->instances_0[base_1]))), (as_type<float>((kernelContext_8->instances_0[base_1 + 1U]))), (as_type<float>((kernelContext_8->instances_0[base_1 + 2U]))));
    float3 r1_0 = float3((as_type<float>((kernelContext_8->instances_0[base_1 + 4U]))), (as_type<float>((kernelContext_8->instances_0[base_1 + 5U]))), (as_type<float>((kernelContext_8->instances_0[base_1 + 6U]))));
    float3 r2_0 = float3((as_type<float>((kernelContext_8->instances_0[base_1 + 8U]))), (as_type<float>((kernelContext_8->instances_0[base_1 + 9U]))), (as_type<float>((kernelContext_8->instances_0[base_1 + 10U]))));
    float3 c0_0 = cross(r1_0, r2_0);

#line 127
    float s_2;
    if((dot(r0_0, c0_0)) < 0.0f)
    {

#line 128
        s_2 = -1.0f;

#line 128
    }
    else
    {

#line 128
        s_2 = 1.0f;

#line 128
    }
    return float3(s_2)  * float3(dot(c0_0, n_2), dot(cross(r2_0, r0_0), n_2), dot(cross(r0_0, r1_0), n_2));
}


#line 226
uint hashCell_0(float3 pos_0, float3 n_3, float3 camOrg_0, float baseCell_1, uint thread* sig_0)
{


    uint lod_0 = uint(clamp(floor(log2(max(length(pos_0 - camOrg_0) / max(baseCell_1 * 16.0f, 0.5f), 1.0f))), 0.0f, 6.0f));

    int3 _S39 = int3(floor(pos_0 / float3(max(baseCell_1 * exp2(float(lod_0)), 0.0010000000474974513f)) ));
    float3 an_0 = abs(n_3);
    float _S40 = an_0.x;

#line 234
    float _S41 = an_0.y;

#line 234
    bool _S42;

#line 234
    if(_S40 >= _S41)
    {

#line 234
        _S42 = _S40 >= (an_0.z);

#line 234
    }
    else
    {

#line 234
        _S42 = false;

#line 234
    }

#line 234
    uint nq_0;

#line 234
    if(_S42)
    {

#line 234
        if((n_3.x) >= 0.0f)
        {

#line 234
            nq_0 = 0U;

#line 234
        }
        else
        {

#line 234
            nq_0 = 1U;

#line 234
        }

#line 234
    }
    else
    {

#line 235
        if(_S41 >= (an_0.z))
        {

#line 235
            if((n_3.y) >= 0.0f)
            {

#line 235
                nq_0 = 2U;

#line 235
            }
            else
            {

#line 235
                nq_0 = 3U;

#line 235
            }

#line 235
        }
        else
        {

#line 236
            if((n_3.z) >= 0.0f)
            {

#line 236
                nq_0 = 4U;

#line 236
            }
            else
            {

#line 236
                nq_0 = 5U;

#line 236
            }

#line 235
        }

#line 234
    }


    uint _S43 = (as_type<uint>((_S39.x)));

#line 237
    uint _S44 = (as_type<uint>((_S39.y)));

#line 237
    uint _S45 = (as_type<uint>((_S39.z)));

#line 237
    uint h1_0 = pcgHash_0(((((_S43 * 73856093U) ^ (_S44 * 19349663U)) ^ (_S45 * 83492791U)) ^ (nq_0 * 2654435761U)) ^ (lod_0 * 40503U));



    *sig_0 = max(pcgHash_0(h1_0 ^ (_S43 * 2246822519U + _S44 * 3266489917U + _S45 * 668265263U + nq_0 * 374761393U + lod_0 * 97U)), 1U);
    return h1_0 & 262143U;
}

bool hashQuery_0(float3 pos_1, float3 n_4, float3 camOrg_1, float baseCell_2, float3 thread* outRad_1, KernelContext_0 thread* kernelContext_9)
{
    thread uint sig_1;
    uint _S46 = hashCell_0(pos_1, n_4, camOrg_1, baseCell_2, &sig_1);

#line 248
    uint probe_0 = 0U;
    for(;;)
    {

#line 249
        if(probe_0 < 4U)
        {
        }
        else
        {

#line 249
            break;
        }
        uint idx_0 = (_S46 + probe_0) & 262143U;
        uint device* _S47 = kernelContext_9->hashKeys_0+idx_0;

#line 252
        uint k_1 = *_S47;
        if((*_S47) == sig_1)
        {
            uint b_2 = idx_0 * 4U;
            if(kernelContext_9->hashRadiance_0[b_2 + 3U] > 0.05000000074505806f)
            {
                *outRad_1 = float3(kernelContext_9->hashRadiance_0[b_2], kernelContext_9->hashRadiance_0[b_2 + 1U], kernelContext_9->hashRadiance_0[b_2 + 2U]);
                return true;
            }
            *outRad_1 = float3(0.0f) ;
            return false;
        }
        if(k_1 == 0U)
        {
            *outRad_1 = float3(0.0f) ;
            return false;
        }

#line 249
        probe_0 = probe_0 + 1U;

#line 249
    }

#line 270
    *outRad_1 = float3(0.0f) ;
    return false;
}


#line 75
uint recvMask_0(uint inst_0, KernelContext_0 thread* kernelContext_10)
{

#line 75
    return kernelContext_10->lights_0[kernelContext_10->params_0[5U] * 16U + 5888U + 2U * inst_0];
}


#line 77
float iesFactor_0(uint po_0, float3 d_1, KernelContext_0 thread* kernelContext_11)
{
    uint n_5 = kernelContext_11->lights_0[po_0];
    if(n_5 == 0U)
    {

#line 81
        return 1.0f;
    }

#line 82
    float x_1 = clamp(acos(clamp(- d_1.y, -1.0f, 1.0f)) / 3.1415927410125732f, 0.0f, 1.0f) * float(n_5 - 1U);
    uint _S48 = min(uint(x_1), n_5 - 2U);

    return mix((as_type<float>((kernelContext_11->lights_0[po_0 + 1U + _S48]))), (as_type<float>((kernelContext_11->lights_0[po_0 + 2U + _S48]))), x_1 - float(_S48));
}


#line 20995 "hlsl.meta.slang"
struct RayDesc_0
{
    float3 Origin_0;
    float TMin_0;
    float3 Direction_0;
    float TMax_0;
};


#line 303 "shaders/aerion/gi_trace.slang"
bool occludedShadow_0(float3 o_4, float3 d_2, float tmax_0, KernelContext_0 thread* kernelContext_12)
{
    thread RayDesc_0 ray_0;
    (&ray_0)->Origin_0 = o_4;
    (&ray_0)->Direction_0 = d_2;
    (&ray_0)->TMin_0 = 0.0f;
    (&ray_0)->TMax_0 = tmax_0;
    thread raytracing::intersection_query<raytracing::triangle_data, raytracing::instancing> q_0;
    (&q_0)->reset({ (ray_0.Origin_0), (ray_0.Direction_0), (ray_0.TMin_0), (ray_0.TMax_0) }, (kernelContext_12->scene_0), (255U), _slang_ray_flags_to_intersection_params((5U)));
    for(;;)
    {

#line 312
        bool _S49 = ((&q_0)->next());

#line 312
        if(_S49)
        {
        }
        else
        {

#line 312
            break;
        }

#line 312
    }
    uint _S50 = (_slang_committed_intersection_type_to_uint((&q_0)->get_committed_intersection_type()));

#line 313
    return _S50 == 1U;
}


#line 100
uint sampleAlias_0(float device* table_0, uint base_2, uint n_6, float u_1)
{
    float x_2 = u_1 * float(n_6);
    uint _S51 = min(uint(x_2), n_6 - 1U);

    uint _S52 = base_2 + 2U * _S51;

#line 105
    uint _S53;

#line 105
    if((x_2 - float(_S51)) < table_0[_S52])
    {

#line 105
        _S53 = _S51;

#line 105
    }
    else
    {

#line 105
        _S53 = (as_type<uint>((table_0[_S52 + 1U])));

#line 105
    }

#line 105
    return _S53;
}


#line 364
float3 shadeOpaqueHitIndirect_0(uint instIdx_0, float3 hitP_0, float3 nOut_0, float3 hitN_0, float3 hitAlb_0, float3 hitEm_0, float hitMetal_0, float3 cachedIndirect_0, bool includeEmission_0, uint seed_1, KernelContext_0 thread* kernelContext_13)
{

#line 374
    bool _S54;

    float3 _S55 = float3(0.0f) ;
    float3 shOrg_0 = hitP_0 + nOut_0 * float3(9.9999997473787516e-05f) ;

#line 377
    uint _S56 = recvMask_0(instIdx_0, kernelContext_13);



    uint _S57 = kernelContext_13->params_0[5U];

#line 381
    uint li_0 = 0U;

#line 381
    float3 directIrrOverPi_0 = _S55;
    for(;;)
    {

#line 382
        if(li_0 < _S57)
        {
        }
        else
        {

#line 382
            break;
        }
        uint o_5 = li_0 * 16U;
        uint kind_0 = kernelContext_13->lights_0[o_5];
        if(kind_0 == 3U)
        {

#line 387
            li_0 = li_0 + 1U;

#line 382
            continue;
        }

#line 388
        if((kernelContext_13->lights_0[o_5 + 14U] & _S56) == 0U)
        {

#line 389
            li_0 = li_0 + 1U;

#line 382
            continue;
        }

#line 390
        float3 col_0 = float3((as_type<float>((kernelContext_13->lights_0[o_5 + 1U]))), (as_type<float>((kernelContext_13->lights_0[o_5 + 2U]))), (as_type<float>((kernelContext_13->lights_0[o_5 + 3U])))) * float3((as_type<float>((kernelContext_13->lights_0[o_5 + 4U])))) ;
        float3 vec_0 = float3((as_type<float>((kernelContext_13->lights_0[o_5 + 5U]))), (as_type<float>((kernelContext_13->lights_0[o_5 + 6U]))), (as_type<float>((kernelContext_13->lights_0[o_5 + 7U]))));

#line 391
        float3 wi_0;

#line 391
        float3 liRad_0;

#line 391
        float dist_0;



        if(kind_0 == 1U)
        {

#line 395
            wi_0 = - normalize(vec_0);

#line 395
            dist_0 = 1.00000001504746622e+30f;

#line 395
            liRad_0 = col_0;

#line 395
        }
        else
        {

#line 403
            float3 toL_0 = vec_0 - hitP_0;
            float _S58 = max(dot(toL_0, toL_0), 9.99999997475242708e-07f);
            float dist_1 = sqrt(_S58);
            float3 wi_1 = toL_0 / float3(dist_1) ;
            float3 liRad_1 = col_0 / float3(_S58) ;
            uint _S59 = o_5 + 15U;

#line 408
            if(kernelContext_13->lights_0[_S59] != 0U)
            {

#line 408
                float _S60 = iesFactor_0(kernelContext_13->lights_0[_S59] - 1U, - wi_1, kernelContext_13);

#line 408
                wi_0 = liRad_1 * float3(_S60) ;

#line 408
            }
            else
            {

#line 408
                wi_0 = liRad_1;

#line 408
            }

            if(kind_0 == 2U)
            {

                float att_0 = saturate(dot(float3((as_type<float>((kernelContext_13->lights_0[o_5 + 8U]))), (as_type<float>((kernelContext_13->lights_0[o_5 + 9U]))), (as_type<float>((kernelContext_13->lights_0[o_5 + 10U])))), - wi_1) * (as_type<float>((kernelContext_13->lights_0[o_5 + 11U]))) + (as_type<float>((kernelContext_13->lights_0[o_5 + 12U]))));

#line 413
                liRad_0 = wi_0 * float3((att_0 * att_0)) ;

#line 410
            }
            else
            {

#line 410
                liRad_0 = wi_0;

#line 410
            }

#line 410
            wi_0 = wi_1;

#line 410
            dist_0 = dist_1;

#line 395
        }

#line 417
        float c_0 = dot(hitN_0, wi_0);
        if(c_0 > 0.0f)
        {

#line 418
            bool _S61 = occludedShadow_0(shOrg_0, wi_0, dist_0 * 0.99900001287460327f, kernelContext_13);

#line 418
            _S54 = !_S61;

#line 418
        }
        else
        {

#line 418
            _S54 = false;

#line 418
        }

#line 418
        float3 directIrrOverPi_1;

#line 418
        if(_S54)
        {

#line 418
            directIrrOverPi_1 = directIrrOverPi_0 + liRad_0 * float3((c_0 / 3.1415927410125732f)) ;

#line 418
        }
        else
        {

#line 418
            directIrrOverPi_1 = directIrrOverPi_0;

#line 418
        }

#line 418
        directIrrOverPi_0 = directIrrOverPi_1;

#line 382
        li_0 = li_0 + 1U;

#line 382
    }

#line 423
    uint emitterCount_0 = kernelContext_13->params_0[6U];
    if(emitterCount_0 > 0U)
    {

        float u1_1 = hash01_0(seed_1 + 29U);
        float u2_1 = hash01_0(seed_1 + 53U);

        uint e_0 = sampleAlias_0(kernelContext_13->emitCdf_0, 0U, emitterCount_0, hash01_0(seed_1 + 11U)) * 16U;
        if(((as_type<uint>((kernelContext_13->emitters_0[e_0 + 14U]))) & _S56) != 0U)
        {
            float3 a_1 = float3(kernelContext_13->emitters_0[e_0], kernelContext_13->emitters_0[e_0 + 1U], kernelContext_13->emitters_0[e_0 + 2U]);
            float3 b_3 = float3(kernelContext_13->emitters_0[e_0 + 3U], kernelContext_13->emitters_0[e_0 + 4U], kernelContext_13->emitters_0[e_0 + 5U]);
            float3 cTri_0 = float3(kernelContext_13->emitters_0[e_0 + 6U], kernelContext_13->emitters_0[e_0 + 7U], kernelContext_13->emitters_0[e_0 + 8U]);
            float3 le_0 = float3(kernelContext_13->emitters_0[e_0 + 9U], kernelContext_13->emitters_0[e_0 + 10U], kernelContext_13->emitters_0[e_0 + 11U]);
            float area_0 = kernelContext_13->emitters_0[e_0 + 12U];
            float _S62 = max(kernelContext_13->emitters_0[e_0 + 13U], 9.99999993922529029e-09f);

            float su_0 = sqrt(u1_1);

            float3 toL_1 = a_1 * float3((1.0f - su_0))  + b_3 * float3((su_0 * (1.0f - u2_1)))  + cTri_0 * float3((su_0 * u2_1))  - hitP_0;
            float _S63 = max(dot(toL_1, toL_1), 9.9999997473787516e-06f);
            float dist_2 = sqrt(_S63);
            float3 wi_2 = toL_1 / float3(dist_2) ;
            float cosi_1 = dot(hitN_0, wi_2);
            float cosl_0 = abs(dot(normalize(cross(b_3 - a_1, cTri_0 - a_1)), wi_2));
            if(cosi_1 > 0.0f)
            {

#line 448
                _S54 = cosl_0 > 9.9999997473787516e-06f;

#line 448
            }
            else
            {

#line 448
                _S54 = false;

#line 448
            }

#line 448
            if(_S54)
            {

#line 448
                bool _S64 = occludedShadow_0(shOrg_0, wi_2, dist_2 * 0.99900001287460327f, kernelContext_13);

#line 448
                _S54 = !_S64;

#line 448
            }
            else
            {

#line 448
                _S54 = false;

#line 448
            }

#line 448
            if(_S54)
            {

#line 448
                directIrrOverPi_0 = directIrrOverPi_0 + le_0 * float3((area_0 * cosl_0 * cosi_1 / (_S63 * _S62 * 3.1415927410125732f))) ;

#line 448
            }

#line 431
        }

#line 424
    }

#line 454
    float3 diffuseOut_0 = hitAlb_0 * float3((1.0f - hitMetal_0))  * (directIrrOverPi_0 + cachedIndirect_0);
    if(includeEmission_0)
    {

#line 455
        directIrrOverPi_0 = hitEm_0;

#line 455
    }
    else
    {

#line 455
        directIrrOverPi_0 = _S55;

#line 455
    }

#line 455
    return directIrrOverPi_0 + diffuseOut_0;
}

float3 shadeOpaqueHit_0(uint instIdx_1, float3 hitP_1, float3 nOut_1, float3 hitN_1, float3 hitAlb_1, float3 hitEm_1, float hitMetal_1, float3 camOrg_2, float baseCell_3, bool useHashCache_0, bool includeEmission_1, uint seed_2, KernelContext_0 thread* kernelContext_14)
{

#line 472
    thread float3 cachedIndirect_1 = float3(0.0f) ;
    if(useHashCache_0)
    {

#line 473
        bool _S65 = hashQuery_0(hitP_1, hitN_1, camOrg_2, baseCell_3, &cachedIndirect_1, kernelContext_14);

#line 473
    }

#line 473
    float3 _S66 = shadeOpaqueHitIndirect_0(instIdx_1, hitP_1, nOut_1, hitN_1, hitAlb_1, hitEm_1, hitMetal_1, cachedIndirect_1, includeEmission_1, seed_2, kernelContext_14);

    return _S66;
}


#line 482
float3 traceRtBounce_0(float3 origin_1, float3 dir_1, float3 camOrg_3, float baseCell_4, bool useHashCache_1, bool includeEmission_2, uint seed_3, KernelContext_0 thread* kernelContext_15)
{

#line 491
    thread RayDesc_0 ray_1;
    (&ray_1)->Origin_0 = origin_1;
    (&ray_1)->Direction_0 = dir_1;
    (&ray_1)->TMin_0 = 0.0f;
    (&ray_1)->TMax_0 = 1.00000001504746622e+30f;
    thread raytracing::intersection_query<raytracing::triangle_data, raytracing::instancing> q_1;
    (&q_1)->reset({ (ray_1.Origin_0), (ray_1.Direction_0), (ray_1.TMin_0), (ray_1.TMax_0) }, (kernelContext_15->scene_0), (255U), _slang_ray_flags_to_intersection_params((1U)));
    for(;;)
    {

#line 498
        bool _S67 = ((&q_1)->next());

#line 498
        if(_S67)
        {
        }
        else
        {

#line 498
            break;
        }

#line 498
    }

    uint _S68 = (_slang_committed_intersection_type_to_uint((&q_1)->get_committed_intersection_type()));

#line 500
    float3 nOut_2;

#line 500
    if(_S68 != 1U)
    {

#line 500
        bool hasEnv_0;

        if(kernelContext_15->params_0[7U] > 0U)
        {

#line 502
            hasEnv_0 = kernelContext_15->params_0[8U] > 0U;

#line 502
        }
        else
        {

#line 502
            hasEnv_0 = false;

#line 502
        }
        if(hasEnv_0)
        {

#line 503
            float3 _S69 = envRadiance_0(dir_1, kernelContext_15);

#line 503
            nOut_2 = _S69;

#line 503
        }
        else
        {

#line 503
            float _S70 = pf_0(14U, kernelContext_15);

#line 503
            float _S71 = pf_0(15U, kernelContext_15);

#line 503
            float _S72 = pf_0(16U, kernelContext_15);

#line 503
            nOut_2 = float3(_S70, _S71, _S72);

#line 503
        }

#line 503
        return nOut_2;
    }

    uint instIdx_2 = ((&q_1)->get_committed_instance_id());
    uint prim_0 = ((&q_1)->get_committed_primitive_id());
    float2 bary_0 = ((&q_1)->get_committed_triangle_barycentric_coord());
    uint inst_1 = instIdx_2 * 16U;
    uint vo_0 = kernelContext_15->instances_0[inst_1];
    uint tri_0 = kernelContext_15->instances_0[inst_1 + 1U] + 3U * prim_0;
    uint mi_0 = kernelContext_15->instances_0[inst_1 + 2U] * 24U;

    uint i0_0 = kernelContext_15->indices_0[tri_0] + vo_0;
    uint i1_0 = kernelContext_15->indices_0[tri_0 + 1U] + vo_0;
    uint i2_0 = kernelContext_15->indices_0[tri_0 + 2U] + vo_0;
    uint _S73 = inst_1 + 4U;

#line 517
    float3 _S74 = vertexPos_0(i0_0, kernelContext_15);

#line 517
    float3 _S75 = transformPoint_0(_S73, _S74, kernelContext_15);

#line 517
    float3 _S76 = vertexPos_0(i1_0, kernelContext_15);

#line 517
    float3 _S77 = transformPoint_0(_S73, _S76, kernelContext_15);

#line 517
    float3 _S78 = vertexPos_0(i2_0, kernelContext_15);

#line 517
    float3 _S79 = transformPoint_0(_S73, _S78, kernelContext_15);


    float b1_0 = bary_0.x;
    float b2_0 = bary_0.y;
    float b0_0 = 1.0f - b1_0 - b2_0;

#line 522
    float3 _S80 = float3(b0_0) ;

#line 522
    float3 _S81 = float3(b1_0) ;

#line 522
    float3 _S82 = float3(b2_0) ;
    float3 hitP_2 = _S80 * _S75 + _S81 * _S77 + _S82 * _S79;

    float3 ng_0 = normalize(cross(_S77 - _S75, _S79 - _S75));
    bool outside_0 = (dot(ng_0, dir_1)) <= 0.0f;
    if(outside_0)
    {

#line 527
        nOut_2 = ng_0;

#line 527
    }
    else
    {

#line 527
        nOut_2 = - ng_0;

#line 527
    }

#line 527
    float3 _S83 = vertexNormal_0(i0_0, kernelContext_15);

    float3 _S84 = _S80 * _S83;

#line 529
    float3 _S85 = vertexNormal_0(i1_0, kernelContext_15);

#line 529
    float3 _S86 = _S84 + _S81 * _S85;

#line 529
    float3 _S87 = vertexNormal_0(i2_0, kernelContext_15);

#line 529
    float3 nsObj_0 = _S86 + _S82 * _S87;

#line 529
    float3 ns_0;
    if((dot(nsObj_0, nsObj_0)) > 9.999999960041972e-13f)
    {

#line 530
        float3 _S88 = transformNormal_0(_S73, nsObj_0, kernelContext_15);

        float3 ns_1 = normalize(_S88);
        if((dot(ns_1, ng_0)) < 0.0f)
        {

#line 533
            ns_0 = - ns_1;

#line 533
        }
        else
        {

#line 533
            ns_0 = ns_1;

#line 533
        }

#line 530
    }
    else
    {

#line 530
        ns_0 = ng_0;

#line 530
    }

#line 530
    float3 hitN_2;

#line 536
    if(outside_0)
    {

#line 536
        hitN_2 = ns_0;

#line 536
    }
    else
    {

#line 536
        hitN_2 = - ns_0;

#line 536
    }

    float3 hitAlb_2 = float3(kernelContext_15->materials_0[mi_0], kernelContext_15->materials_0[mi_0 + 1U], kernelContext_15->materials_0[mi_0 + 2U]);
    uint texBase_0 = uint(kernelContext_15->materials_0[mi_0 + 10U]);

#line 539
    float3 hitAlb_3;
    if(texBase_0 > 0U)
    {
        uint _S89 = 2U * i0_0;
        uint _S90 = 2U * i1_0;
        uint _S91 = 2U * i2_0;
        float2 uv_0 = float2(b0_0)  * float2(kernelContext_15->uvs_0[_S89], kernelContext_15->uvs_0[_S89 + 1U]) + float2(b1_0)  * float2(kernelContext_15->uvs_0[_S90], kernelContext_15->uvs_0[_S90 + 1U]) + float2(b2_0)  * float2(kernelContext_15->uvs_0[_S91], kernelContext_15->uvs_0[_S91 + 1U]);

#line 545
        hitAlb_3 = hitAlb_2 * (((&kernelContext_15->texHeap_0->textures_0)->data_0[texBase_0 - 1U]).sample((kernelContext_15->texHeap_0->linearSampler_0), (uv_0), level((2.0f)))).xyz;

#line 540
    }
    else
    {

#line 540
        hitAlb_3 = hitAlb_2;

#line 540
    }

#line 540
    float3 _S92 = shadeOpaqueHit_0(instIdx_2, hitP_2, nOut_2, hitN_2, hitAlb_3, float3(kernelContext_15->materials_0[mi_0 + 3U], kernelContext_15->materials_0[mi_0 + 4U], kernelContext_15->materials_0[mi_0 + 5U]), kernelContext_15->materials_0[mi_0 + 6U], camOrg_3, baseCell_4, useHashCache_1, includeEmission_2, seed_3, kernelContext_15);

#line 553
    return _S92;
}


#line 59
float lum_0(float3 c_1)
{

#line 59
    return dot(c_1, float3(0.2125999927520752f, 0.71520000696182251f, 0.072200000286102295f));
}


#line 729
float3 clampFirefly_0(float3 c_2, float maxRad_0)
{
    if(maxRad_0 <= 0.0f)
    {

#line 732
        return c_2;
    }

#line 733
    float l_0 = lum_0(c_2);

#line 733
    float3 _S93;
    if(l_0 > maxRad_0)
    {

#line 734
        _S93 = c_2 * float3((maxRad_0 / l_0)) ;

#line 734
    }
    else
    {

#line 734
        _S93 = c_2;

#line 734
    }

#line 734
    return _S93;
}


#line 274
void hashDeposit_0(float3 pos_2, float3 n_7, float3 camOrg_4, float baseCell_5, float3 rad_2, KernelContext_0 thread* kernelContext_16)
{

#line 274
    bool _S94;

    if(any(isnan(rad_2)))
    {

#line 276
        _S94 = true;

#line 276
    }
    else
    {

#line 276
        _S94 = any(isinf(rad_2));

#line 276
    }

#line 276
    if(_S94)
    {

#line 277
        return;
    }

#line 278
    thread uint sig_2;
    uint _S95 = hashCell_0(pos_2, n_7, camOrg_4, baseCell_5, &sig_2);

#line 279
    uint probe_1 = 0U;
    for(;;)
    {

#line 280
        if(probe_1 < 4U)
        {
        }
        else
        {

#line 280
            break;
        }
        uint idx_1 = (_S95 + probe_1) & 262143U;

        uint prev_0;
        {
        uint _metal_cas_comparand = 0U;
        atomic_compare_exchange_weak_explicit(((atomic_uint device*)(kernelContext_16->hashKeys_0+idx_1)), &_metal_cas_comparand, sig_2, memory_order_relaxed, memory_order_relaxed);
        prev_0 = _metal_cas_comparand;
        }

#line 285
        if(prev_0 == 0U)
        {

#line 285
            _S94 = true;

#line 285
        }
        else
        {

#line 285
            _S94 = prev_0 == sig_2;

#line 285
        }

#line 285
        if(_S94)
        {
            uint b_4 = idx_1 * 4U;
            uint _S96 = b_4 + 3U;
            if((*(kernelContext_16->hashAccum_0+_S96)) < 32768U)
            {
                float3 clamped_0 = clamp(rad_2, float3(0.0f) , float3(64.0f) );

                uint _S97 = atomic_fetch_add_explicit(((atomic_uint device*)(kernelContext_16->hashAccum_0+b_4)), uint(clamped_0.x * 1024.0f + 0.5f), memory_order_relaxed);
                uint _S98 = atomic_fetch_add_explicit(((atomic_uint device*)(kernelContext_16->hashAccum_0+(b_4 + 1U))), uint(clamped_0.y * 1024.0f + 0.5f), memory_order_relaxed);
                uint _S99 = atomic_fetch_add_explicit(((atomic_uint device*)(kernelContext_16->hashAccum_0+(b_4 + 2U))), uint(clamped_0.z * 1024.0f + 0.5f), memory_order_relaxed);
                uint _S100 = atomic_fetch_add_explicit(((atomic_uint device*)(kernelContext_16->hashAccum_0+_S96)), 1U, memory_order_relaxed);

#line 289
            }

#line 298
            return;
        }

#line 280
        probe_1 = probe_1 + 1U;

#line 280
    }

#line 301
    return;
}


#line 153
float3 sampleGgxHalf_0(float3 n_8, float alpha_0, float u1_2, float u2_2)
{
    thread float3 t_5;

#line 155
    thread float3 b_5;
    basis_0(n_8, &t_5, &b_5);

    float cosTheta_0 = sqrt(max((1.0f - u1_2) / max(1.0f + (alpha_0 * alpha_0 - 1.0f) * u1_2, 9.9999997473787516e-06f), 0.0f));
    float sinTheta_0 = sqrt(max(1.0f - cosTheta_0 * cosTheta_0, 0.0f));
    float phi_1 = 6.2831854820251465f * u2_2;
    return normalize(t_5 * float3((sinTheta_0 * cos(phi_1)))  + b_5 * float3((sinTheta_0 * sin(phi_1)))  + n_8 * float3(cosTheta_0) );
}

float3 sampleGgxReflection_0(float3 wo_0, float3 n_9, float alpha_1, float u1_3, float u2_3)
{

    return normalize(reflect(- wo_0, sampleGgxHalf_0(n_9, alpha_1, u1_3, u2_3)));
}


#line 181
float3 schlick_0(float3 f0_0, float c_3)
{
    float m_0 = 1.0f - c_3;
    float m2_0 = m_0 * m_0;
    return f0_0 + (float3(1.0f)  - f0_0) * float3((m2_0 * m2_0 * m_0)) ;
}


#line 560
float3 traceSpecularChain_0(float3 curOrg_0, float3 curDir_0, float3 thr_0, float3 camOrg_5, float baseCell_6, bool useHashCache_2, uint seed_4, KernelContext_0 thread* kernelContext_17)
{

#line 567
    bool cacheHit_0;

    if(kernelContext_17->params_0[7U] > 0U)
    {

#line 569
        cacheHit_0 = kernelContext_17->params_0[8U] > 0U;

#line 569
    }
    else
    {

#line 569
        cacheHit_0 = false;

#line 569
    }

#line 569
    float _S101 = pf_0(14U, kernelContext_17);

#line 569
    float _S102 = pf_0(15U, kernelContext_17);

#line 569
    float _S103 = pf_0(16U, kernelContext_17);
    float3 _S104 = float3(_S101, _S102, _S103);

#line 570
    float3 bgInc_0 = curOrg_0;

#line 570
    float3 _S105 = curDir_0;

#line 570
    uint bounce_0 = 0U;

#line 570
    float3 _S106 = thr_0;

    for(;;)
    {

#line 572
        if(bounce_0 < 8U)
        {
        }
        else
        {

#line 572
            break;
        }
        thread RayDesc_0 ray_2;
        (&ray_2)->Origin_0 = bgInc_0;
        (&ray_2)->Direction_0 = _S105;
        (&ray_2)->TMin_0 = 0.0f;
        (&ray_2)->TMax_0 = 1.00000001504746622e+30f;
        thread raytracing::intersection_query<raytracing::triangle_data, raytracing::instancing> q_2;
        (&q_2)->reset({ (ray_2.Origin_0), (ray_2.Direction_0), (ray_2.TMin_0), (ray_2.TMax_0) }, (kernelContext_17->scene_0), (255U), _slang_ray_flags_to_intersection_params((1U)));
        for(;;)
        {

#line 581
            bool _S107 = ((&q_2)->next());

#line 581
            if(_S107)
            {
            }
            else
            {

#line 581
                break;
            }

#line 581
        }

        uint _S108 = (_slang_committed_intersection_type_to_uint((&q_2)->get_committed_intersection_type()));

#line 583
        if(_S108 != 1U)
        {

#line 584
            if(cacheHit_0)
            {

#line 584
                float3 _S109 = envRadiance_0(_S105, kernelContext_17);

#line 584
                bgInc_0 = _S109;

#line 584
            }
            else
            {

#line 584
                bgInc_0 = _S104;

#line 584
            }

#line 584
            return _S106 * bgInc_0;
        }
        uint instIdx_3 = ((&q_2)->get_committed_instance_id());
        uint prim_1 = ((&q_2)->get_committed_primitive_id());
        float2 bary_1 = ((&q_2)->get_committed_triangle_barycentric_coord());
        uint inst_2 = instIdx_3 * 16U;
        uint vo_1 = kernelContext_17->instances_0[inst_2];
        uint tri_1 = kernelContext_17->instances_0[inst_2 + 1U] + 3U * prim_1;
        uint mi_1 = kernelContext_17->instances_0[inst_2 + 2U] * 24U;

        uint i0_1 = kernelContext_17->indices_0[tri_1] + vo_1;
        uint i1_1 = kernelContext_17->indices_0[tri_1 + 1U] + vo_1;
        uint i2_1 = kernelContext_17->indices_0[tri_1 + 2U] + vo_1;
        uint _S110 = inst_2 + 4U;

#line 597
        float3 _S111 = vertexPos_0(i0_1, kernelContext_17);

#line 597
        float3 _S112 = transformPoint_0(_S110, _S111, kernelContext_17);

#line 597
        float3 _S113 = vertexPos_0(i1_1, kernelContext_17);

#line 597
        float3 _S114 = transformPoint_0(_S110, _S113, kernelContext_17);

#line 597
        float3 _S115 = vertexPos_0(i2_1, kernelContext_17);

#line 597
        float3 _S116 = transformPoint_0(_S110, _S115, kernelContext_17);


        float b1_1 = bary_1.x;
        float b2_1 = bary_1.y;
        float b0_1 = 1.0f - b1_1 - b2_1;

#line 602
        float3 _S117 = float3(b0_1) ;

#line 602
        float3 _S118 = float3(b1_1) ;

#line 602
        float3 _S119 = float3(b2_1) ;
        float3 hitP_3 = _S117 * _S112 + _S118 * _S114 + _S119 * _S116;

        float3 ng_1 = normalize(cross(_S114 - _S112, _S116 - _S112));
        bool outside_1 = (dot(ng_1, _S105)) <= 0.0f;

#line 606
        float3 ngFace_0;
        if(outside_1)
        {

#line 607
            ngFace_0 = ng_1;

#line 607
        }
        else
        {

#line 607
            ngFace_0 = - ng_1;

#line 607
        }

#line 607
        float3 _S120 = vertexNormal_0(i0_1, kernelContext_17);

        float3 _S121 = _S117 * _S120;

#line 609
        float3 _S122 = vertexNormal_0(i1_1, kernelContext_17);

#line 609
        float3 _S123 = _S121 + _S118 * _S122;

#line 609
        float3 _S124 = vertexNormal_0(i2_1, kernelContext_17);

#line 609
        float3 nsObj_1 = _S123 + _S119 * _S124;

#line 609
        float3 ns_2;
        if((dot(nsObj_1, nsObj_1)) > 9.999999960041972e-13f)
        {

#line 610
            float3 _S125 = transformNormal_0(_S110, nsObj_1, kernelContext_17);

            float3 ns_3 = normalize(_S125);
            if((dot(ns_3, ng_1)) < 0.0f)
            {

#line 613
                ns_2 = - ns_3;

#line 613
            }
            else
            {

#line 613
                ns_2 = ns_3;

#line 613
            }

#line 610
        }
        else
        {

#line 610
            ns_2 = ng_1;

#line 610
        }

#line 610
        float3 nFace_0;

#line 616
        if(outside_1)
        {

#line 616
            nFace_0 = ns_2;

#line 616
        }
        else
        {

#line 616
            nFace_0 = - ns_2;

#line 616
        }

        float3 hitAlb_4 = float3(kernelContext_17->materials_0[mi_1], kernelContext_17->materials_0[mi_1 + 1U], kernelContext_17->materials_0[mi_1 + 2U]);
        uint texBase_1 = uint(kernelContext_17->materials_0[mi_1 + 10U]);

#line 619
        float3 hitAlb_5;
        if(texBase_1 > 0U)
        {
            uint _S126 = 2U * i0_1;
            uint _S127 = 2U * i1_1;
            uint _S128 = 2U * i2_1;
            float2 uv_1 = float2(b0_1)  * float2(kernelContext_17->uvs_0[_S126], kernelContext_17->uvs_0[_S126 + 1U]) + float2(b1_1)  * float2(kernelContext_17->uvs_0[_S127], kernelContext_17->uvs_0[_S127 + 1U]) + float2(b2_1)  * float2(kernelContext_17->uvs_0[_S128], kernelContext_17->uvs_0[_S128 + 1U]);

#line 625
            hitAlb_5 = hitAlb_4 * (((&kernelContext_17->texHeap_0->textures_0)->data_0[texBase_1 - 1U]).sample((kernelContext_17->texHeap_0->linearSampler_0), (uv_1), level((2.0f)))).xyz;

#line 620
        }
        else
        {

#line 620
            hitAlb_5 = hitAlb_4;

#line 620
        }

#line 630
        float3 hitEm_2 = float3(kernelContext_17->materials_0[mi_1 + 3U], kernelContext_17->materials_0[mi_1 + 4U], kernelContext_17->materials_0[mi_1 + 5U]);
        float hitMetal_2 = kernelContext_17->materials_0[mi_1 + 6U];
        float hitRough_0 = kernelContext_17->materials_0[mi_1 + 7U];
        float hitTrans_0 = kernelContext_17->materials_0[mi_1 + 8U];
        float _S129 = max(kernelContext_17->materials_0[mi_1 + 9U], 1.0010000467300415f);
        uint bSeed_0 = seed_4 + bounce_0 * 97U;

#line 635
        bool _S130;


        if(hitTrans_0 > 0.0099999997764825821f)
        {

#line 638
            _S130 = (hash01_0(bSeed_0 + 19U)) < (hitTrans_0 * (1.0f - hitMetal_2));

#line 638
        }
        else
        {

#line 638
            _S130 = false;

#line 638
        }

#line 638
        bool _S131;

#line 638
        float3 hHit_0;

#line 638
        float3 hHit_1;

#line 638
        if(_S130)
        {

#line 638
            float eta_1;

            if(outside_1)
            {

#line 640
                eta_1 = _S129;

#line 640
            }
            else
            {

#line 640
                eta_1 = 1.0f / _S129;

#line 640
            }
            float3 woHit_0 = - _S105;

            if(hitRough_0 > 0.019999999552965164f)
            {

#line 643
                hHit_0 = sampleGgxHalf_0(nFace_0, max(hitRough_0 * hitRough_0, 0.0010000000474974513f), hash01_0(bSeed_0 + 31U), hash01_0(bSeed_0 + 47U));

#line 643
            }
            else
            {

#line 643
                hHit_0 = nFace_0;

#line 643
            }

            if((dot(woHit_0, hHit_0)) <= 0.0f)
            {

#line 645
                hHit_1 = nFace_0;

#line 645
            }
            else
            {

#line 645
                hHit_1 = hHit_0;

#line 645
            }

            float _S132 = max(dot(woHit_0, hHit_1), 9.9999997473787516e-05f);
            float fHit_0 = fresnelDielectric_0(_S132, eta_1);
            float rHit_0 = 1.0f / eta_1;
            float _S133 = rHit_0 * rHit_0;

#line 650
            float kHit_0 = 1.0f - _S133 * (1.0f - _S132 * _S132);

            if(kHit_0 <= 0.0f)
            {

#line 652
                _S131 = true;

#line 652
            }
            else
            {

#line 652
                _S131 = (hash01_0(bSeed_0 + 67U)) < fHit_0;

#line 652
            }

#line 652
            float3 refl_0;

#line 652
            float3 _S134;

#line 652
            float3 _S135;

#line 652
            if(_S131)
            {
                float3 refl_1 = normalize(reflect(_S105, hHit_1));
                if((dot(refl_1, ngFace_0)) <= 0.0f)
                {

#line 655
                    refl_0 = normalize(reflect(_S105, ngFace_0));

#line 655
                }
                else
                {

#line 655
                    refl_0 = refl_1;

#line 655
                }

#line 654
                float3 _S136 = refl_0;

#line 654
                refl_0 = hitP_3 + ngFace_0 * float3(0.0010000000474974513f) ;

#line 654
                _S134 = _S136;

#line 654
                _S135 = _S106;

#line 652
            }
            else
            {

#line 662
                float3 _S137 = - woHit_0 * float3(rHit_0) ;

#line 662
                float3 refr_0 = normalize(_S137 + float3((rHit_0 * _S132 - sqrt(kHit_0)))  * hHit_1);
                if((dot(refr_0, ngFace_0)) >= 0.0f)
                {
                    float _S138 = max(dot(woHit_0, ngFace_0), 9.9999997473787516e-05f);
                    float kG_0 = 1.0f - _S133 * (1.0f - _S138 * _S138);
                    if(kG_0 <= 0.0f)
                    {
                        float3 _S139 = normalize(reflect(_S105, ngFace_0));

#line 669
                        bgInc_0 = hitP_3 + ngFace_0 * float3(0.0010000000474974513f) ;

#line 669
                        _S105 = _S139;

                        bounce_0 = bounce_0 + 1U;

#line 572
                        continue;
                    }

#line 572
                    refl_0 = normalize(_S137 + float3((rHit_0 * _S138 - sqrt(kG_0)))  * ngFace_0);

#line 663
                }
                else
                {

#line 663
                    refl_0 = refr_0;

#line 663
                }

#line 677
                float3 _S140 = _S106 * (hitAlb_5 * float3(_S133) );

#line 662
                float3 _S141 = refl_0;

#line 662
                refl_0 = hitP_3 - ngFace_0 * float3(0.0010000000474974513f) ;

#line 662
                _S134 = _S141;

#line 662
                _S135 = _S140;

#line 652
            }

#line 652
            bgInc_0 = refl_0;

#line 652
            _S105 = _S134;

#line 652
            _S106 = _S135;

#line 679
            bounce_0 = bounce_0 + 1U;

#line 572
            continue;
        }

#line 683
        if(hitMetal_2 > 0.69999998807907104f)
        {

#line 683
            _S131 = hitRough_0 < 0.34999999403953552f;

#line 683
        }
        else
        {

#line 683
            _S131 = false;

#line 683
        }

#line 683
        bool _S142;

#line 683
        if(_S131)
        {

#line 683
            _S142 = bounce_0 < 7U;

#line 683
        }
        else
        {

#line 683
            _S142 = false;

#line 683
        }

#line 683
        if(_S142)
        {
            float3 woHit_1 = - _S105;

            if(hitRough_0 > 0.019999999552965164f)
            {

#line 687
                hHit_0 = sampleGgxHalf_0(nFace_0, max(hitRough_0 * hitRough_0, 0.0010000000474974513f), hash01_0(bSeed_0 + 31U), hash01_0(bSeed_0 + 47U));

#line 687
            }
            else
            {

#line 687
                hHit_0 = nFace_0;

#line 687
            }

            float3 refl_2 = normalize(reflect(_S105, hHit_0));
            if((dot(refl_2, ngFace_0)) <= 0.0f)
            {

#line 690
                hHit_1 = normalize(reflect(_S105, ngFace_0));

#line 690
            }
            else
            {

#line 690
                hHit_1 = refl_2;

#line 690
            }

            float3 _S143 = _S106 * schlick_0(hitAlb_5, max(dot(woHit_1, hHit_0), 0.0f));

#line 692
            bgInc_0 = hitP_3 + ngFace_0 * float3(0.0010000000474974513f) ;

#line 692
            _S105 = hHit_1;

#line 692
            _S106 = _S143;


            bounce_0 = bounce_0 + 1U;

#line 572
            continue;
        }

#line 701
        float3 _S144 = float3(0.0f) ;

#line 701
        thread float3 cachedIndirect_2 = _S144;
        if(useHashCache_2)
        {

#line 702
            bool _S145 = hashQuery_0(hitP_3, nFace_0, camOrg_5, baseCell_6, &cachedIndirect_2, kernelContext_17);

#line 702
            cacheHit_0 = _S145;

#line 702
        }
        else
        {

#line 702
            cacheHit_0 = false;

#line 702
        }
        bool _S146 = !cacheHit_0;

#line 703
        if(_S146)
        {

#line 703
            cacheHit_0 = true;

#line 703
        }
        else
        {

#line 703
            if(useHashCache_2)
            {

#line 703
                cacheHit_0 = (hash01_0(bSeed_0 + 71U)) < 0.25f;

#line 703
            }
            else
            {

#line 703
                cacheHit_0 = false;

#line 703
            }

#line 703
        }

#line 703
        if(cacheHit_0)
        {

#line 703
            float3 _S147 = traceRtBounce_0(hitP_3 + ngFace_0 * float3(0.0010000000474974513f) , cosineHemisphere_0(hash01_0(bSeed_0 + 79U), hash01_0(bSeed_0 + 83U), nFace_0), camOrg_5, baseCell_6, useHashCache_2, false, bSeed_0 + 89U, kernelContext_17);

#line 703
            float _S148 = pf_0(54U, kernelContext_17);

#line 709
            if(_S148 > 0.0f)
            {
                float l_1 = lum_0(_S147);
                if(l_1 > _S148)
                {

#line 712
                    bgInc_0 = _S147 * float3((_S148 / l_1)) ;

#line 712
                }
                else
                {

#line 712
                    bgInc_0 = _S147;

#line 712
                }

#line 709
            }
            else
            {

#line 709
                bgInc_0 = _S147;

#line 709
            }

#line 715
            float3 _S149 = max(bgInc_0, _S144);
            if(useHashCache_2)
            {

#line 716
                hashDeposit_0(hitP_3, nFace_0, camOrg_5, baseCell_6, _S149, kernelContext_17);

#line 716
            }

            if(_S146)
            {

#line 719
                cachedIndirect_2 = _S149;

#line 718
            }

#line 703
        }

#line 703
        float3 _S150 = shadeOpaqueHitIndirect_0(instIdx_3, hitP_3, ngFace_0, nFace_0, hitAlb_5, hitEm_2, hitMetal_2, cachedIndirect_2, true, bSeed_0 + 13U, kernelContext_17);

#line 721
        return _S106 * _S150;
    }



    return float3(0.0f) ;
}


#line 739
[[kernel]] void gi_trace(uint3 tid_0 [[thread_position_in_grid]], uint device* params_1 [[buffer(13)]], texture2d<uint, access::sample> curIds_1 [[texture(1)]], texture2d<float, access::sample> curGuide_1 [[texture(0)]], float device* albedoDepth_1 [[buffer(12)]], float device* materials_1 [[buffer(5)]], texture2d<float, access::sample> prevDirect_1 [[texture(2)]], texture2d<float, access::sample> prevIndirect_1 [[texture(3)]], texture2d<float, access::sample> prevSpec_1 [[texture(4)]], texture2d<float, access::sample> prevEmissive_1 [[texture(5)]], metal::raytracing::acceleration_structure<metal::raytracing::instancing> scene_1 [[buffer(1)]], float device* envPixels_1 [[buffer(9)]], uint device* instances_1 [[buffer(4)]], uint device* indices_1 [[buffer(3)]], float device* positions_1 [[buffer(2)]], float device* vnormals_1 [[buffer(11)]], float device* uvs_1 [[buffer(10)]], TexHeap_default_0 constant* texHeap_1 [[buffer(0)]], uint device* hashKeys_1 [[buffer(14)]], float device* hashRadiance_1 [[buffer(16)]], uint device* lights_1 [[buffer(6)]], float device* emitCdf_1 [[buffer(8)]], float device* emitters_1 [[buffer(7)]], uint device* hashAccum_1 [[buffer(15)]], texture2d<float, access::read_write> texIndirectOut_1 [[texture(6)]], texture2d<float, access::read_write> texSpecOut_1 [[texture(7)]], float device* beautyOut_1 [[buffer(17)]], float device* lightingOut_1 [[buffer(18)]])
{

#line 739
    thread KernelContext_0 kernelContext_18;

#line 739
    (&kernelContext_18)->params_0 = params_1;

#line 739
    (&kernelContext_18)->curIds_0 = curIds_1;

#line 739
    (&kernelContext_18)->curGuide_0 = curGuide_1;

#line 739
    (&kernelContext_18)->albedoDepth_0 = albedoDepth_1;

#line 739
    (&kernelContext_18)->materials_0 = materials_1;

#line 739
    (&kernelContext_18)->prevDirect_0 = prevDirect_1;

#line 739
    (&kernelContext_18)->prevIndirect_0 = prevIndirect_1;

#line 739
    (&kernelContext_18)->prevSpec_0 = prevSpec_1;

#line 739
    (&kernelContext_18)->prevEmissive_0 = prevEmissive_1;

#line 739
    (&kernelContext_18)->scene_0 = scene_1;

#line 739
    (&kernelContext_18)->envPixels_0 = envPixels_1;

#line 739
    (&kernelContext_18)->instances_0 = instances_1;

#line 739
    (&kernelContext_18)->indices_0 = indices_1;

#line 739
    (&kernelContext_18)->positions_0 = positions_1;

#line 739
    (&kernelContext_18)->vnormals_0 = vnormals_1;

#line 739
    (&kernelContext_18)->uvs_0 = uvs_1;

#line 739
    (&kernelContext_18)->texHeap_0 = texHeap_1;

#line 739
    (&kernelContext_18)->hashKeys_0 = hashKeys_1;

#line 739
    (&kernelContext_18)->hashRadiance_0 = hashRadiance_1;

#line 739
    (&kernelContext_18)->lights_0 = lights_1;

#line 739
    (&kernelContext_18)->emitCdf_0 = emitCdf_1;

#line 739
    (&kernelContext_18)->emitters_0 = emitters_1;

#line 739
    (&kernelContext_18)->hashAccum_0 = hashAccum_1;

#line 739
    (&kernelContext_18)->texIndirectOut_0 = texIndirectOut_1;

#line 739
    (&kernelContext_18)->texSpecOut_0 = texSpecOut_1;

#line 739
    (&kernelContext_18)->beautyOut_0 = beautyOut_1;

#line 739
    (&kernelContext_18)->lightingOut_0 = lightingOut_1;

    uint w_4 = params_1[0U];
    uint h_4 = params_1[1U];
    uint _S151 = tid_0.x;

#line 743
    bool useSS_0;

#line 743
    if(_S151 >= w_4)
    {

#line 743
        useSS_0 = true;

#line 743
    }
    else
    {

#line 743
        useSS_0 = (tid_0.y) >= h_4;

#line 743
    }

#line 743
    if(useSS_0)
    {

#line 744
        return;
    }
    uint2 _S152 = tid_0.xy;

#line 746
    int2 _S153 = int2(_S152);
    int3 _S154 = int3(_S153, int(0));

#line 747
    uint2 hid_0 = (((&kernelContext_18)->curIds_0).read(vec<uint,2>(((_S154)).xy), uint(((_S154)).z)).xy);
    if((hid_0.x) == 0U)
    {

#line 749
        return;
    }
    uint _S155 = tid_0.y;

#line 751
    uint pixel_0 = _S155 * w_4 + _S151;
    float4 guide_0 = (((&kernelContext_18)->curGuide_0).read(vec<uint,2>(((_S154)).xy), uint(((_S154)).z)));


    uint _S156 = 4U * pixel_0;

#line 755
    float depth_0 = (&kernelContext_18)->albedoDepth_0[_S156 + 3U];
    if(depth_0 <= 9.9999997473787516e-06f)
    {

#line 757
        return;
    }
    uint _S157 = max((&kernelContext_18)->params_0[48U], 1U);
    uint _S158 = max((&kernelContext_18)->params_0[49U], 1U);

#line 760
    float _S159 = pf_0(2U, &kernelContext_18);

    float aspect_3 = float(_S157) / float(_S158);

#line 762
    float _S160 = pf_0(50U, &kernelContext_18);

#line 762
    float _S161 = pf_0(51U, &kernelContext_18);

    if(_S157 == w_4)
    {

#line 764
        useSS_0 = _S158 == h_4;

#line 764
    }
    else
    {

#line 764
        useSS_0 = false;

#line 764
    }

#line 764
    uint2 vbufCoord_0;
    if(useSS_0)
    {

#line 765
        vbufCoord_0 = _S152;

#line 765
    }
    else
    {

#line 767
        uint _S162 = (_S151 * 2U + 1U) * _S157 / (2U * w_4);

#line 767
        uint _S163 = min(_S162, _S157 - 1U);
        uint _S164 = (_S155 * 2U + 1U) * _S158 / (2U * h_4);

#line 768
        vbufCoord_0 = uint2(_S163, min(_S164, _S158 - 1U));

#line 765
    }



    float2 pxRay_0 = float2(float(vbufCoord_0.x) + 0.5f - _S160, float(vbufCoord_0.y) + 0.5f - _S161);

#line 769
    float _S165 = pf_0(24U, &kernelContext_18);

#line 769
    float _S166 = pf_0(28U, &kernelContext_18);

#line 769
    float _S167 = pf_0(32U, &kernelContext_18);
    float3 camOrg_6 = float3(_S165, _S166, _S167);
    thread float3 camDir_1;

#line 771
    float3 _S168 = pixelRayDir_0(pxRay_0, _S157, _S158, _S159, aspect_3, &camDir_1, &kernelContext_18);


    float3 p_1 = camOrg_6 + _S168 * float3((depth_0 / max(- camDir_1.z, 9.9999997473787516e-05f))) ;
    float3 wo_1 = - _S168;
    float3 n_10 = normalize(guide_0.xyz);

#line 776
    float3 n_11;
    if((dot(wo_1, n_10)) < 0.0f)
    {

#line 777
        n_11 = - n_10;

#line 777
    }
    else
    {

#line 777
        n_11 = n_10;

#line 777
    }


    float3 albedo_0 = float3((&kernelContext_18)->albedoDepth_0[_S156], (&kernelContext_18)->albedoDepth_0[_S156 + 1U], (&kernelContext_18)->albedoDepth_0[_S156 + 2U]);

    uint mi_2 = (hid_0.y - 1U) * 24U;
    float metallic_0 = (&kernelContext_18)->materials_0[mi_2 + 6U];
    float rough_0 = (&kernelContext_18)->materials_0[mi_2 + 7U];
    float transmission_0 = (&kernelContext_18)->materials_0[mi_2 + 8U];
    float _S169 = max((&kernelContext_18)->materials_0[mi_2 + 9U], 1.0010000467300415f);
    float coat_0 = (&kernelContext_18)->materials_0[mi_2 + 15U];

    uint giFlags_0 = (&kernelContext_18)->params_0[52U];
    if((giFlags_0 & 1U) != 0U)
    {

#line 790
        useSS_0 = (&kernelContext_18)->params_0[55U] != 0U;

#line 790
    }
    else
    {

#line 790
        useSS_0 = false;

#line 790
    }
    bool useSpec_0 = (giFlags_0 & 2U) != 0U;
    bool useCache_0 = (giFlags_0 & 4U) != 0U;

#line 792
    float _S170 = pf_0(53U, &kernelContext_18);
    float _S171 = max(_S170, 0.019999999552965164f);

#line 793
    float _S172 = pf_0(54U, &kernelContext_18);


    uint seed_5 = ((pixel_0 * 747796405U) ^ ((&kernelContext_18)->params_0[4U] * 2654435761U)) ^ 1337U;
    float3 giOrigin_0 = p_1 + n_11 * float3(max(_S171 * 0.05000000074505806f, 0.0020000000949949026f)) ;

    float _S173 = max(dot(wo_1, n_11), 9.9999997473787516e-05f);
    float fSel_0 = fresnelDielectric_0(_S173, _S169);
    float _S174 = 1.0f - metallic_0;

#line 801
    float kD_0 = _S174 * (1.0f - transmission_0) * (1.0f - fSel_0);



    float3 _S175 = float3(0.0f) ;

#line 805
    bool ssrHit_0;

#line 805
    float3 indirectDiffuse_0;
    if(kD_0 > 0.0010000000474974513f)
    {


        float3 wiDiff_0 = cosineHemisphere_0(hash01_0(seed_5 + 1U), hash01_0(seed_5 + 7U), n_11);

        thread float3 incomingDiff_0 = _S175;

        if(useSS_0)
        {

#line 814
            bool _S176 = screenSpaceTrace_0(giOrigin_0, wiDiff_0, float(w_4), float(h_4), aspect_3, _S159, _S171, false, hash01_0(seed_5 + 3U), &incomingDiff_0, &kernelContext_18);

#line 814
            ssrHit_0 = _S176;

#line 814
        }
        else
        {

#line 814
            ssrHit_0 = false;

#line 814
        }

#line 819
        if(!ssrHit_0)
        {

#line 819
            float3 _S177 = traceRtBounce_0(giOrigin_0, wiDiff_0, camOrg_6, _S171, useCache_0, false, seed_5 + 17U, &kernelContext_18);

            incomingDiff_0 = _S177;

#line 819
        }



        incomingDiff_0 = clampFirefly_0(max(incomingDiff_0, _S175), _S172);



        if(useCache_0)
        {

#line 827
            hashDeposit_0(p_1, n_11, camOrg_6, _S171, incomingDiff_0, &kernelContext_18);

#line 827
        }

#line 827
        indirectDiffuse_0 = float3(kD_0)  * albedo_0 * incomingDiff_0;

#line 806
    }
    else
    {

#line 806
        indirectDiffuse_0 = _S175;

#line 806
    }

#line 832
    (&kernelContext_18)->texIndirectOut_0.write(float4(indirectDiffuse_0, 0.0f),_S152);



    float _S178 = max(rough_0 * rough_0, 0.0010000000474974513f);
    if(useSpec_0)
    {

#line 837
        if(rough_0 < 0.44999998807907104f)
        {

#line 837
            ssrHit_0 = true;

#line 837
        }
        else
        {

#line 837
            ssrHit_0 = metallic_0 > 0.25f;

#line 837
        }

#line 837
        if(ssrHit_0)
        {

#line 837
            ssrHit_0 = true;

#line 837
        }
        else
        {

#line 837
            ssrHit_0 = coat_0 > 0.10000000149011612f;

#line 837
        }

#line 837
        if(ssrHit_0)
        {

#line 837
            ssrHit_0 = true;

#line 837
        }
        else
        {

#line 837
            ssrHit_0 = transmission_0 > 0.0099999997764825821f;

#line 837
        }

#line 837
    }
    else
    {

#line 837
        ssrHit_0 = false;

#line 837
    }

#line 837
    float3 hT_0;

#line 837
    float3 addedSpec_0;

#line 837
    if(ssrHit_0)
    {

        if(rough_0 < 0.019999999552965164f)
        {

#line 840
            hT_0 = normalize(reflect(- wo_1, n_11));

#line 840
        }
        else
        {

#line 840
            hT_0 = sampleGgxReflection_0(wo_1, n_11, _S178, hash01_0(seed_5 + 41U), hash01_0(seed_5 + 73U));

#line 840
        }

        if((dot(hT_0, n_11)) > 0.0f)
        {
            thread float3 specRad_0 = _S175;

            if(useSS_0)
            {

#line 846
                useSS_0 = transmission_0 < 0.05000000074505806f;

#line 846
            }
            else
            {

#line 846
                useSS_0 = false;

#line 846
            }

#line 846
            if(useSS_0)
            {

#line 846
                bool _S179 = screenSpaceTrace_0(giOrigin_0, hT_0, float(w_4), float(h_4), aspect_3, _S159, _S171, true, hash01_0(seed_5 + 59U), &specRad_0, &kernelContext_18);

#line 846
                ssrHit_0 = _S179;

#line 846
            }
            else
            {

#line 846
                ssrHit_0 = false;

#line 846
            }

#line 851
            if(!ssrHit_0)
            {

#line 851
                float3 _S180 = traceSpecularChain_0(giOrigin_0, hT_0, float3(1.0f) , camOrg_6, _S171, useCache_0, seed_5 + 89U, &kernelContext_18);

                specRad_0 = _S180;

#line 851
            }

#line 856
            float3 _S181 = clampFirefly_0(max(specRad_0, _S175), _S172);

#line 856
            specRad_0 = _S181;

#line 856
            addedSpec_0 = mix(float3(fSel_0) , schlick_0(albedo_0, _S173), float3(metallic_0) ) * _S181 * float3((1.0f - rough_0 * 0.44999998807907104f)) ;

#line 842
        }
        else
        {

#line 842
            addedSpec_0 = _S175;

#line 842
        }

#line 837
    }
    else
    {

#line 837
        addedSpec_0 = _S175;

#line 837
    }

#line 863
    if(transmission_0 > 0.0010000000474974513f)
    {

#line 863
        useSS_0 = metallic_0 < 0.99900001287460327f;

#line 863
    }
    else
    {

#line 863
        useSS_0 = false;

#line 863
    }

#line 863
    if(useSS_0)
    {

        if(rough_0 > 0.019999999552965164f)
        {

#line 866
            hT_0 = sampleGgxHalf_0(n_11, _S178, hash01_0(seed_5 + 101U), hash01_0(seed_5 + 137U));

#line 866
        }
        else
        {

#line 866
            hT_0 = n_11;

#line 866
        }

        if((dot(wo_1, hT_0)) <= 0.0f)
        {

#line 868
            hT_0 = n_11;

#line 868
        }

        float _S182 = max(dot(wo_1, hT_0), 9.9999997473787516e-05f);
        float fEntry_0 = fresnelDielectric_0(_S182, _S169);
        float r_4 = 1.0f / _S169;
        float _S183 = r_4 * r_4;

#line 873
        float k_2 = 1.0f - _S183 * (1.0f - _S182 * _S182);
        if(k_2 > 0.0f)
        {
            float3 _S184 = - wo_1 * float3(r_4) ;

#line 876
            float3 wiTrans_0 = normalize(_S184 + float3((r_4 * _S182 - sqrt(k_2)))  * hT_0);

#line 876
            float3 wiTrans_1;
            if((dot(wiTrans_0, n_11)) >= 0.0f)
            {

#line 877
                wiTrans_1 = normalize(_S184 + float3((r_4 * _S173 - sqrt(max(1.0f - _S183 * (1.0f - _S173 * _S173), 0.0f))))  * n_11);

#line 877
            }
            else
            {

#line 877
                wiTrans_1 = wiTrans_0;

#line 877
            }

#line 877
            float3 _S185 = traceSpecularChain_0(p_1 - n_11 * float3(max(_S171 * 0.019999999552965164f, 0.0020000000949949026f)) , wiTrans_1, albedo_0 * float3(_S174)  * float3(transmission_0)  * float3((1.0f - fEntry_0))  * float3(_S183) , camOrg_6, _S171, useCache_0, seed_5 + 193U, &kernelContext_18);

#line 877
            addedSpec_0 = addedSpec_0 + clampFirefly_0(max(_S185, _S175), _S172);

#line 874
        }

#line 863
    }

#line 891
    if(any(addedSpec_0 > _S175))
    {
        float4 _S186 = (((&kernelContext_18)->texSpecOut_0).read(vec<uint,2>(((_S153)).xy)));
        (&kernelContext_18)->texSpecOut_0.write(float4(_S186.xyz + addedSpec_0, _S186.w),_S152);

#line 891
    }

#line 898
    if((&kernelContext_18)->params_0[47U] == 0U)
    {
        uint _S187 = 3U * pixel_0;

#line 900
        float device* _S188 = (&kernelContext_18)->beautyOut_0+_S187;

#line 900
        float _S189 = indirectDiffuse_0.x;

#line 900
        float _S190 = addedSpec_0.x;

#line 900
        *_S188 = *_S188 + (_S189 + _S190);
        float device* _S191 = (&kernelContext_18)->beautyOut_0+(_S187 + 1U);

#line 901
        float _S192 = indirectDiffuse_0.y;

#line 901
        float _S193 = addedSpec_0.y;

#line 901
        *_S191 = *_S191 + (_S192 + _S193);
        float device* _S194 = (&kernelContext_18)->beautyOut_0+(_S187 + 2U);

#line 902
        float _S195 = indirectDiffuse_0.z;

#line 902
        float _S196 = addedSpec_0.z;

#line 902
        *_S194 = *_S194 + (_S195 + _S196);
        if((&kernelContext_18)->params_0[12U] != 0U)
        {
            uint lo_0 = 65U * pixel_0;
            *((&kernelContext_18)->lightingOut_0+(lo_0 + 3U)) = _S189;
            *((&kernelContext_18)->lightingOut_0+(lo_0 + 4U)) = _S192;
            *((&kernelContext_18)->lightingOut_0+(lo_0 + 5U)) = _S195;
            float device* _S197 = (&kernelContext_18)->lightingOut_0+(lo_0 + 6U);

#line 909
            *_S197 = *_S197 + _S190;
            float device* _S198 = (&kernelContext_18)->lightingOut_0+(lo_0 + 7U);

#line 910
            *_S198 = *_S198 + _S193;
            float device* _S199 = (&kernelContext_18)->lightingOut_0+(lo_0 + 8U);

#line 911
            *_S199 = *_S199 + _S196;

#line 903
        }

#line 898
    }

#line 914
    return;
}

