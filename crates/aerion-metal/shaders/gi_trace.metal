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
    texture2d<float, access::read_write> texIndirectOut_0;
    texture2d<float, access::sample> prevDirect_0;
    texture2d<float, access::sample> prevIndirect_0;
    texture2d<float, access::sample> prevSpec_0;
    texture2d<float, access::sample> prevEmissive_0;
    metal::raytracing::acceleration_structure<metal::raytracing::instancing> scene_0;
    uint device* instances_0;
    uint device* indices_0;
    float device* uvs_0;
    TexHeap_default_0 constant* texHeap_0;
    float device* envPixels_0;
    float device* positions_0;
    float device* vnormals_0;
    uint device* hashKeys_0;
    float device* hashRadiance_0;
    uint device* lights_0;
    float device* emitCdf_0;
    float device* emitters_0;
    uint device* hashAccum_0;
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


#line 360
bool screenSpaceTrace_0(float3 origin_0, float3 dir_0, float w_2, float h_2, float aspect_2, float tanHalf_1, float baseCell_0, bool includeEmissiveAndSpec_0, float jitter_0, float3 thread* outRad_0, KernelContext_0 thread* kernelContext_3)
{

#line 372
    *outRad_0 = float3(0.0f) ;
    float _S31 = max(baseCell_0 * 0.34999999403953552f, 0.019999999552965164f) * (0.5f + jitter_0);

#line 373
    uint s_1 = 0U;

#line 373
    float t_3 = _S31;

    for(;;)
    {

#line 375
        if(s_1 < 8U)
        {
        }
        else
        {

#line 375
            break;
        }

        thread float2 sp_0;
        thread float rayZ_0;

#line 379
        bool _S32 = projectCurScreen_0(origin_0 + dir_0 * float3(t_3) , w_2, h_2, aspect_2, tanHalf_1, &sp_0, &rayZ_0, kernelContext_3);
        if(!_S32)
        {

#line 381
            return false;
        }
        int3 _S33 = int3(int2(int(sp_0.x), int(sp_0.y)), int(0));
        if((((kernelContext_3->curIds_0).read(vec<uint,2>(((_S33)).xy), uint(((_S33)).z)).xy).x) != 0U)
        {
            float4 hG_0 = ((kernelContext_3->curGuide_0).read(vec<uint,2>(((_S33)).xy), uint(((_S33)).z)));

            float dz_0 = rayZ_0 - hG_0.w;
            float _S34 = max(t_3 * 0.34999999403953552f, baseCell_0 * 0.75f);

#line 389
            bool _S35;
            if(dz_0 > 0.0099999997764825821f)
            {

#line 390
                _S35 = dz_0 < _S34;

#line 390
            }
            else
            {

#line 390
                _S35 = false;

#line 390
            }

#line 390
            bool _S36;

#line 390
            if(_S35)
            {

#line 390
                _S36 = (dot(hG_0.xyz, dir_0)) < 0.15000000596046448f;

#line 390
            }
            else
            {

#line 390
                _S36 = false;

#line 390
            }

#line 390
            if(_S36)
            {
                float3 rad_0 = ((kernelContext_3->prevDirect_0).read(vec<uint,2>(((_S33)).xy), uint(((_S33)).z))).xyz + ((kernelContext_3->prevIndirect_0).read(vec<uint,2>(((_S33)).xy), uint(((_S33)).z))).xyz;

#line 392
                float3 rad_1;
                if(includeEmissiveAndSpec_0)
                {

#line 393
                    rad_1 = rad_0 + (((kernelContext_3->prevSpec_0).read(vec<uint,2>(((_S33)).xy), uint(((_S33)).z))).xyz + ((kernelContext_3->prevEmissive_0).read(vec<uint,2>(((_S33)).xy), uint(((_S33)).z))).xyz);

#line 393
                }
                else
                {

#line 393
                    rad_1 = rad_0;

#line 393
                }

                *outRad_0 = rad_1;
                return true;
            }

#line 384
        }

#line 399
        float t_4 = t_3 * 1.5499999523162842f;

#line 375
        s_1 = s_1 + 1U;

#line 375
        t_3 = t_4;

#line 375
    }

#line 401
    return false;
}


#line 303
float opacityAtGi_0(uint instIdx_0, uint prim_0, float2 bary_0, KernelContext_0 thread* kernelContext_4)
{
    uint inst_0 = instIdx_0 * 16U;
    uint mi_0 = kernelContext_4->instances_0[inst_0 + 2U] * 32U;
    float op_0 = kernelContext_4->materials_0[mi_0 + 22U];
    uint tex_0 = uint(kernelContext_4->materials_0[mi_0 + 23U]);

#line 308
    bool _S37;
    if(tex_0 > 0U)
    {

#line 309
        _S37 = op_0 > 0.0f;

#line 309
    }
    else
    {

#line 309
        _S37 = false;

#line 309
    }

#line 309
    float op_1;

#line 309
    if(_S37)
    {
        uint tri_0 = kernelContext_4->instances_0[inst_0 + 1U] + 3U * prim_0;
        uint vo_0 = kernelContext_4->instances_0[inst_0];



        uint _S38 = 2U * (kernelContext_4->indices_0[tri_0] + vo_0);

#line 316
        float2 uv0_0 = float2(kernelContext_4->uvs_0[_S38], kernelContext_4->uvs_0[_S38 + 1U]);
        uint _S39 = 2U * (kernelContext_4->indices_0[tri_0 + 1U] + vo_0);
        uint _S40 = 2U * (kernelContext_4->indices_0[tri_0 + 2U] + vo_0);
        float2 uv_0 = uv0_0 + float2(bary_0.x)  * (float2(kernelContext_4->uvs_0[_S39], kernelContext_4->uvs_0[_S39 + 1U]) - uv0_0) + float2(bary_0.y)  * (float2(kernelContext_4->uvs_0[_S40], kernelContext_4->uvs_0[_S40 + 1U]) - uv0_0);

#line 319
        op_1 = op_0 * (((&kernelContext_4->texHeap_0->textures_0)->data_0[tex_0 - 1U]).sample((kernelContext_4->texHeap_0->linearSampler_0), (uv_0), level((1.0f)))).x;

#line 309
    }
    else
    {

#line 309
        op_1 = op_0;

#line 309
    }

#line 324
    return clamp(op_1, 0.0f, 1.0f);
}


#line 88
float3 envRadiance_0(float3 d_0, KernelContext_0 thread* kernelContext_5)
{
    uint w_3 = kernelContext_5->params_0[7U];
    uint h_3 = kernelContext_5->params_0[8U];

#line 96
    uint o_2 = 3U * (min(uint(acos(clamp(d_0.y, -1.0f, 1.0f)) / 3.1415927410125732f * float(h_3)), h_3 - 1U) * w_3 + min(uint((atan2(d_0.x, - d_0.z) * 0.15915493667125702f + 0.5f) * float(w_3)), w_3 - 1U));
    return float3(kernelContext_5->envPixels_0[o_2], kernelContext_5->envPixels_0[o_2 + 1U], kernelContext_5->envPixels_0[o_2 + 2U]);
}


#line 60
float3 vertexPos_0(uint v_2, KernelContext_0 thread* kernelContext_6)
{

#line 60
    uint _S41 = 3U * v_2;

#line 60
    return float3(kernelContext_6->positions_0[_S41], kernelContext_6->positions_0[_S41 + 1U], kernelContext_6->positions_0[_S41 + 2U]);
}


#line 108
float3 transformPoint_0(uint base_0, float3 p_0, KernelContext_0 thread* kernelContext_7)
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
        r_3[row_0] = (as_type<float>((kernelContext_7->instances_0[o_3]))) * p_0.x + (as_type<float>((kernelContext_7->instances_0[o_3 + 1U]))) * p_0.y + (as_type<float>((kernelContext_7->instances_0[o_3 + 2U]))) * p_0.z + (as_type<float>((kernelContext_7->instances_0[o_3 + 3U])));

#line 111
        row_0 = row_0 + 1U;

#line 111
    }

#line 119
    return r_3;
}


#line 61
float3 vertexNormal_0(uint v_3, KernelContext_0 thread* kernelContext_8)
{

#line 61
    uint _S42 = 3U * v_3;

#line 61
    return float3(kernelContext_8->vnormals_0[_S42], kernelContext_8->vnormals_0[_S42 + 1U], kernelContext_8->vnormals_0[_S42 + 2U]);
}


#line 122
float3 transformNormal_0(uint base_1, float3 n_2, KernelContext_0 thread* kernelContext_9)
{
    float3 r0_0 = float3((as_type<float>((kernelContext_9->instances_0[base_1]))), (as_type<float>((kernelContext_9->instances_0[base_1 + 1U]))), (as_type<float>((kernelContext_9->instances_0[base_1 + 2U]))));
    float3 r1_0 = float3((as_type<float>((kernelContext_9->instances_0[base_1 + 4U]))), (as_type<float>((kernelContext_9->instances_0[base_1 + 5U]))), (as_type<float>((kernelContext_9->instances_0[base_1 + 6U]))));
    float3 r2_0 = float3((as_type<float>((kernelContext_9->instances_0[base_1 + 8U]))), (as_type<float>((kernelContext_9->instances_0[base_1 + 9U]))), (as_type<float>((kernelContext_9->instances_0[base_1 + 10U]))));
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

    int3 _S43 = int3(floor(pos_0 / float3(max(baseCell_1 * exp2(float(lod_0)), 0.0010000000474974513f)) ));
    float3 an_0 = abs(n_3);
    float _S44 = an_0.x;

#line 234
    float _S45 = an_0.y;

#line 234
    bool _S46;

#line 234
    if(_S44 >= _S45)
    {

#line 234
        _S46 = _S44 >= (an_0.z);

#line 234
    }
    else
    {

#line 234
        _S46 = false;

#line 234
    }

#line 234
    uint nq_0;

#line 234
    if(_S46)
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
        if(_S45 >= (an_0.z))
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


    uint _S47 = (as_type<uint>((_S43.x)));

#line 237
    uint _S48 = (as_type<uint>((_S43.y)));

#line 237
    uint _S49 = (as_type<uint>((_S43.z)));

#line 237
    uint h1_0 = pcgHash_0(((((_S47 * 73856093U) ^ (_S48 * 19349663U)) ^ (_S49 * 83492791U)) ^ (nq_0 * 2654435761U)) ^ (lod_0 * 40503U));



    *sig_0 = max(pcgHash_0(h1_0 ^ (_S47 * 2246822519U + _S48 * 3266489917U + _S49 * 668265263U + nq_0 * 374761393U + lod_0 * 97U)), 1U);
    return h1_0 & 262143U;
}

bool hashQuery_0(float3 pos_1, float3 n_4, float3 camOrg_1, float baseCell_2, float3 thread* outRad_1, KernelContext_0 thread* kernelContext_10)
{
    thread uint sig_1;
    uint _S50 = hashCell_0(pos_1, n_4, camOrg_1, baseCell_2, &sig_1);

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
        uint idx_0 = (_S50 + probe_0) & 262143U;
        uint device* _S51 = kernelContext_10->hashKeys_0+idx_0;

#line 252
        uint k_1 = *_S51;
        if((*_S51) == sig_1)
        {
            uint b_2 = idx_0 * 4U;
            if(kernelContext_10->hashRadiance_0[b_2 + 3U] > 0.05000000074505806f)
            {
                *outRad_1 = float3(kernelContext_10->hashRadiance_0[b_2], kernelContext_10->hashRadiance_0[b_2 + 1U], kernelContext_10->hashRadiance_0[b_2 + 2U]);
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
uint recvMask_0(uint inst_1, KernelContext_0 thread* kernelContext_11)
{

#line 75
    return kernelContext_11->lights_0[kernelContext_11->params_0[5U] * 16U + 5888U + 2U * inst_1];
}


#line 77
float iesFactor_0(uint po_0, float3 d_1, KernelContext_0 thread* kernelContext_12)
{
    uint n_5 = kernelContext_12->lights_0[po_0];
    if(n_5 == 0U)
    {

#line 81
        return 1.0f;
    }

#line 82
    float x_1 = clamp(acos(clamp(- d_1.y, -1.0f, 1.0f)) / 3.1415927410125732f, 0.0f, 1.0f) * float(n_5 - 1U);
    uint _S52 = min(uint(x_1), n_5 - 2U);

    return mix((as_type<float>((kernelContext_12->lights_0[po_0 + 1U + _S52]))), (as_type<float>((kernelContext_12->lights_0[po_0 + 2U + _S52]))), x_1 - float(_S52));
}


#line 20995 "hlsl.meta.slang"
struct RayDesc_0
{
    float3 Origin_0;
    float TMin_0;
    float3 Direction_0;
    float TMax_0;
};


#line 327 "shaders/aerion/gi_trace.slang"
float shadowTransmittanceGi_0(float3 o_4, float3 d_2, float tmax_0, KernelContext_0 thread* kernelContext_13)
{
    bool _S53 = kernelContext_13->params_0[9U] == 0U;

#line 329
    uint layer_0 = 0U;

#line 329
    float3 _S54 = o_4;

#line 329
    float _S55 = tmax_0;

#line 329
    float trans_0 = 1.0f;

    for(;;)
    {

#line 331
        if(layer_0 < 6U)
        {
        }
        else
        {

#line 331
            break;
        }
        thread RayDesc_0 ray_0;
        (&ray_0)->Origin_0 = _S54;
        (&ray_0)->Direction_0 = d_2;
        (&ray_0)->TMin_0 = 0.0f;
        (&ray_0)->TMax_0 = _S55;
        thread raytracing::intersection_query<raytracing::triangle_data, raytracing::instancing> q_0;
        (&q_0)->reset({ (ray_0.Origin_0), (ray_0.Direction_0), (ray_0.TMin_0), (ray_0.TMax_0) }, (kernelContext_13->scene_0), (255U), _slang_ray_flags_to_intersection_params((5U)));
        for(;;)
        {

#line 340
            bool _S56 = ((&q_0)->next());

#line 340
            if(_S56)
            {
            }
            else
            {

#line 340
                break;
            }

#line 340
        }
        uint _S57 = (_slang_committed_intersection_type_to_uint((&q_0)->get_committed_intersection_type()));

#line 341
        if(_S57 != 1U)
        {

#line 342
            return trans_0;
        }

#line 343
        if(_S53)
        {

#line 344
            return 0.0f;
        }

#line 345
        uint _S58 = ((&q_0)->get_committed_instance_id());

#line 345
        uint _S59 = ((&q_0)->get_committed_primitive_id());

#line 345
        float2 _S60 = ((&q_0)->get_committed_triangle_barycentric_coord());

#line 345
        float _S61 = opacityAtGi_0(_S58, _S59, _S60, kernelContext_13);
        float trans_1 = trans_0 * (1.0f - _S61);
        if(trans_1 < 0.0099999997764825821f)
        {

#line 348
            return 0.0f;
        }

#line 349
        float _S62 = ((&q_0)->get_committed_distance());

#line 349
        float adv_0 = _S62 + 9.9999997473787516e-05f;
        float3 _S63 = _S54 + d_2 * float3(adv_0) ;
        float _S64 = _S55 - adv_0;
        if(_S64 <= 0.0f)
        {

#line 353
            return trans_1;
        }

#line 331
        layer_0 = layer_0 + 1U;

#line 331
        _S54 = _S63;

#line 331
        _S55 = _S64;

#line 331
        trans_0 = trans_1;

#line 331
    }

#line 355
    return 0.0f;
}


#line 100
uint sampleAlias_0(float device* table_0, uint base_2, uint n_6, float u_1)
{
    float x_2 = u_1 * float(n_6);
    uint _S65 = min(uint(x_2), n_6 - 1U);

    uint _S66 = base_2 + 2U * _S65;

#line 105
    uint _S67;

#line 105
    if((x_2 - float(_S65)) < table_0[_S66])
    {

#line 105
        _S67 = _S65;

#line 105
    }
    else
    {

#line 105
        _S67 = (as_type<uint>((table_0[_S66 + 1U])));

#line 105
    }

#line 105
    return _S67;
}


#line 406
float3 shadeOpaqueHitIndirect_0(uint instIdx_1, float3 hitP_0, float3 nOut_0, float3 hitN_0, float3 hitAlb_0, float3 hitEm_0, float hitMetal_0, float3 cachedIndirect_0, bool includeEmission_0, uint seed_1, KernelContext_0 thread* kernelContext_14)
{

#line 418
    float3 _S68 = float3(0.0f) ;
    float3 shOrg_0 = hitP_0 + nOut_0 * float3(9.9999997473787516e-05f) ;

#line 419
    uint _S69 = recvMask_0(instIdx_1, kernelContext_14);



    uint _S70 = kernelContext_14->params_0[5U];

#line 423
    uint li_0 = 0U;

#line 423
    float3 directIrrOverPi_0 = _S68;
    for(;;)
    {

#line 424
        if(li_0 < _S70)
        {
        }
        else
        {

#line 424
            break;
        }
        uint o_5 = li_0 * 16U;
        uint kind_0 = kernelContext_14->lights_0[o_5];
        if(kind_0 == 3U)
        {

#line 429
            li_0 = li_0 + 1U;

#line 424
            continue;
        }

#line 430
        if((kernelContext_14->lights_0[o_5 + 14U] & _S69) == 0U)
        {

#line 431
            li_0 = li_0 + 1U;

#line 424
            continue;
        }

#line 432
        float3 col_0 = float3((as_type<float>((kernelContext_14->lights_0[o_5 + 1U]))), (as_type<float>((kernelContext_14->lights_0[o_5 + 2U]))), (as_type<float>((kernelContext_14->lights_0[o_5 + 3U])))) * float3((as_type<float>((kernelContext_14->lights_0[o_5 + 4U])))) ;
        float3 vec_0 = float3((as_type<float>((kernelContext_14->lights_0[o_5 + 5U]))), (as_type<float>((kernelContext_14->lights_0[o_5 + 6U]))), (as_type<float>((kernelContext_14->lights_0[o_5 + 7U]))));

#line 433
        float3 wi_0;

#line 433
        float3 liRad_0;

#line 433
        float dist_0;



        if(kind_0 == 1U)
        {

#line 437
            wi_0 = - normalize(vec_0);

#line 437
            dist_0 = 1.00000001504746622e+30f;

#line 437
            liRad_0 = col_0;

#line 437
        }
        else
        {

#line 445
            float3 toL_0 = vec_0 - hitP_0;
            float _S71 = max(dot(toL_0, toL_0), 9.99999997475242708e-07f);
            float dist_1 = sqrt(_S71);
            float3 wi_1 = toL_0 / float3(dist_1) ;
            float3 liRad_1 = col_0 / float3(_S71) ;
            uint _S72 = o_5 + 15U;

#line 450
            if(kernelContext_14->lights_0[_S72] != 0U)
            {

#line 450
                float _S73 = iesFactor_0(kernelContext_14->lights_0[_S72] - 1U, - wi_1, kernelContext_14);

#line 450
                wi_0 = liRad_1 * float3(_S73) ;

#line 450
            }
            else
            {

#line 450
                wi_0 = liRad_1;

#line 450
            }

            if(kind_0 == 2U)
            {

                float att_0 = saturate(dot(float3((as_type<float>((kernelContext_14->lights_0[o_5 + 8U]))), (as_type<float>((kernelContext_14->lights_0[o_5 + 9U]))), (as_type<float>((kernelContext_14->lights_0[o_5 + 10U])))), - wi_1) * (as_type<float>((kernelContext_14->lights_0[o_5 + 11U]))) + (as_type<float>((kernelContext_14->lights_0[o_5 + 12U]))));

#line 455
                liRad_0 = wi_0 * float3((att_0 * att_0)) ;

#line 452
            }
            else
            {

#line 452
                liRad_0 = wi_0;

#line 452
            }

#line 452
            wi_0 = wi_1;

#line 452
            dist_0 = dist_1;

#line 437
        }

#line 459
        float c_0 = dot(hitN_0, wi_0);

#line 459
        float3 directIrrOverPi_1;
        if(c_0 > 0.0f)
        {

#line 460
            float _S74 = shadowTransmittanceGi_0(shOrg_0, wi_0, dist_0 * 0.99900001287460327f, kernelContext_14);


            if(_S74 > 0.0f)
            {

#line 463
                directIrrOverPi_1 = directIrrOverPi_0 + liRad_0 * float3((c_0 * _S74 / 3.1415927410125732f)) ;

#line 463
            }
            else
            {

#line 463
                directIrrOverPi_1 = directIrrOverPi_0;

#line 463
            }

#line 460
        }
        else
        {

#line 460
            directIrrOverPi_1 = directIrrOverPi_0;

#line 460
        }

#line 460
        directIrrOverPi_0 = directIrrOverPi_1;

#line 424
        li_0 = li_0 + 1U;

#line 424
    }

#line 469
    uint emitterCount_0 = kernelContext_14->params_0[6U];
    if(emitterCount_0 > 0U)
    {

        float u1_1 = hash01_0(seed_1 + 29U);
        float u2_1 = hash01_0(seed_1 + 53U);

        uint e_0 = sampleAlias_0(kernelContext_14->emitCdf_0, 0U, emitterCount_0, hash01_0(seed_1 + 11U)) * 16U;
        if(((as_type<uint>((kernelContext_14->emitters_0[e_0 + 14U]))) & _S69) != 0U)
        {
            float3 a_1 = float3(kernelContext_14->emitters_0[e_0], kernelContext_14->emitters_0[e_0 + 1U], kernelContext_14->emitters_0[e_0 + 2U]);
            float3 b_3 = float3(kernelContext_14->emitters_0[e_0 + 3U], kernelContext_14->emitters_0[e_0 + 4U], kernelContext_14->emitters_0[e_0 + 5U]);
            float3 cTri_0 = float3(kernelContext_14->emitters_0[e_0 + 6U], kernelContext_14->emitters_0[e_0 + 7U], kernelContext_14->emitters_0[e_0 + 8U]);
            float3 le_0 = float3(kernelContext_14->emitters_0[e_0 + 9U], kernelContext_14->emitters_0[e_0 + 10U], kernelContext_14->emitters_0[e_0 + 11U]);
            float area_0 = kernelContext_14->emitters_0[e_0 + 12U];
            float _S75 = max(kernelContext_14->emitters_0[e_0 + 13U], 9.99999993922529029e-09f);

            float su_0 = sqrt(u1_1);

            float3 toL_1 = a_1 * float3((1.0f - su_0))  + b_3 * float3((su_0 * (1.0f - u2_1)))  + cTri_0 * float3((su_0 * u2_1))  - hitP_0;
            float _S76 = max(dot(toL_1, toL_1), 9.9999997473787516e-06f);
            float dist_2 = sqrt(_S76);
            float3 wi_2 = toL_1 / float3(dist_2) ;
            float cosi_1 = dot(hitN_0, wi_2);
            float cosl_0 = abs(dot(normalize(cross(b_3 - a_1, cTri_0 - a_1)), wi_2));

#line 493
            bool _S77;
            if(cosi_1 > 0.0f)
            {

#line 494
                _S77 = cosl_0 > 9.9999997473787516e-06f;

#line 494
            }
            else
            {

#line 494
                _S77 = false;

#line 494
            }

#line 494
            if(_S77)
            {

#line 494
                float _S78 = shadowTransmittanceGi_0(shOrg_0, wi_2, dist_2 * 0.99900001287460327f, kernelContext_14);


                if(_S78 > 0.0f)
                {

#line 497
                    directIrrOverPi_0 = directIrrOverPi_0 + le_0 * float3((area_0 * cosl_0 * cosi_1 * _S78 / (_S76 * _S75 * 3.1415927410125732f))) ;

#line 497
                }

#line 494
            }

#line 477
        }

#line 470
    }

#line 504
    float3 diffuseOut_0 = hitAlb_0 * float3((1.0f - hitMetal_0))  * (directIrrOverPi_0 + cachedIndirect_0);
    if(includeEmission_0)
    {

#line 505
        directIrrOverPi_0 = hitEm_0;

#line 505
    }
    else
    {

#line 505
        directIrrOverPi_0 = _S68;

#line 505
    }

#line 505
    return directIrrOverPi_0 + diffuseOut_0;
}

float3 shadeOpaqueHit_0(uint instIdx_2, float3 hitP_1, float3 nOut_1, float3 hitN_1, float3 hitAlb_1, float3 hitEm_1, float hitMetal_1, float3 camOrg_2, float baseCell_3, bool useHashCache_0, bool includeEmission_1, uint seed_2, KernelContext_0 thread* kernelContext_15)
{

#line 522
    thread float3 cachedIndirect_1 = float3(0.0f) ;
    if(useHashCache_0)
    {

#line 523
        bool _S79 = hashQuery_0(hitP_1, hitN_1, camOrg_2, baseCell_3, &cachedIndirect_1, kernelContext_15);

#line 523
    }

#line 523
    float3 _S80 = shadeOpaqueHitIndirect_0(instIdx_2, hitP_1, nOut_1, hitN_1, hitAlb_1, hitEm_1, hitMetal_1, cachedIndirect_1, includeEmission_1, seed_2, kernelContext_15);

    return _S80;
}


#line 532
float3 traceRtBounce_0(float3 origin_1, float3 dir_1, float3 camOrg_3, float baseCell_4, bool useHashCache_1, bool includeEmission_2, uint seed_3, KernelContext_0 thread* kernelContext_16)
{

#line 539
    bool hit_0;

    bool _S81 = kernelContext_16->params_0[9U] != 0U;



    float2 _S82 = float2(0.0f) ;

#line 545
    uint instIdx_3 = 0U;

#line 545
    uint prim_1 = 0U;

#line 545
    float2 bary_1 = _S82;

#line 545
    uint skip_0 = 0U;

#line 545
    float3 curO_0 = origin_1;

    for(;;)
    {

#line 547
        if(skip_0 < 6U)
        {
        }
        else
        {

#line 547
            hit_0 = false;

#line 547
            break;
        }
        thread RayDesc_0 ray_1;
        (&ray_1)->Origin_0 = curO_0;
        (&ray_1)->Direction_0 = dir_1;
        (&ray_1)->TMin_0 = 0.0f;
        (&ray_1)->TMax_0 = 1.00000001504746622e+30f;
        thread raytracing::intersection_query<raytracing::triangle_data, raytracing::instancing> q_1;
        (&q_1)->reset({ (ray_1.Origin_0), (ray_1.Direction_0), (ray_1.TMin_0), (ray_1.TMax_0) }, (kernelContext_16->scene_0), (255U), _slang_ray_flags_to_intersection_params((1U)));
        for(;;)
        {

#line 556
            bool _S83 = ((&q_1)->next());

#line 556
            if(_S83)
            {
            }
            else
            {

#line 556
                break;
            }

#line 556
        }
        uint _S84 = (_slang_committed_intersection_type_to_uint((&q_1)->get_committed_intersection_type()));

#line 557
        if(_S84 != 1U)
        {

#line 557
            hit_0 = false;
            break;
        }

#line 559
        uint instIdx_4 = ((&q_1)->get_committed_instance_id());
        uint prim_2 = ((&q_1)->get_committed_primitive_id());
        float2 bary_2 = ((&q_1)->get_committed_triangle_barycentric_coord());
        if(_S81)
        {

#line 562
            float _S85 = opacityAtGi_0(instIdx_4, prim_2, bary_2, kernelContext_16);


            if(_S85 < 0.05000000074505806f)
            {

#line 565
                hit_0 = true;

#line 565
            }
            else
            {

#line 565
                if(_S85 < 0.99000000953674316f)
                {

#line 565
                    hit_0 = (hash01_0(seed_3 + 311U + skip_0 * 37U)) > _S85;

#line 565
                }
                else
                {

#line 565
                    hit_0 = false;

#line 565
                }

#line 565
            }

#line 565
            if(hit_0)
            {
                float _S86 = ((&q_1)->get_committed_distance());

#line 567
                float3 curO_1 = curO_0 + dir_1 * float3((_S86 + 0.0010000000474974513f)) ;

#line 547
                uint _S87 = skip_0 + 1U;

#line 547
                instIdx_3 = instIdx_4;

#line 547
                prim_1 = prim_2;

#line 547
                bary_1 = bary_2;

#line 547
                skip_0 = _S87;

#line 547
                curO_0 = curO_1;

#line 547
                continue;
            }

#line 562
        }

#line 562
        hit_0 = true;

#line 562
        instIdx_3 = instIdx_4;

#line 562
        prim_1 = prim_2;

#line 562
        bary_1 = bary_2;

#line 572
        break;
    }

    if(!hit_0)
    {

#line 575
        bool hasEnv_0;

        if(kernelContext_16->params_0[7U] > 0U)
        {

#line 577
            hasEnv_0 = kernelContext_16->params_0[8U] > 0U;

#line 577
        }
        else
        {

#line 577
            hasEnv_0 = false;

#line 577
        }
        if(hasEnv_0)
        {

#line 578
            float3 _S88 = envRadiance_0(dir_1, kernelContext_16);

#line 578
            curO_0 = _S88;

#line 578
        }
        else
        {

#line 578
            float _S89 = pf_0(14U, kernelContext_16);

#line 578
            float _S90 = pf_0(15U, kernelContext_16);

#line 578
            float _S91 = pf_0(16U, kernelContext_16);

#line 578
            curO_0 = float3(_S89, _S90, _S91);

#line 578
        }

#line 578
        return curO_0;
    }
    uint inst_2 = instIdx_3 * 16U;
    uint vo_1 = kernelContext_16->instances_0[inst_2];
    uint tri_1 = kernelContext_16->instances_0[inst_2 + 1U] + 3U * prim_1;
    uint mi_1 = kernelContext_16->instances_0[inst_2 + 2U] * 32U;

    uint i0_0 = kernelContext_16->indices_0[tri_1] + vo_1;
    uint i1_0 = kernelContext_16->indices_0[tri_1 + 1U] + vo_1;
    uint i2_0 = kernelContext_16->indices_0[tri_1 + 2U] + vo_1;
    uint _S92 = inst_2 + 4U;

#line 588
    float3 _S93 = vertexPos_0(i0_0, kernelContext_16);

#line 588
    float3 _S94 = transformPoint_0(_S92, _S93, kernelContext_16);

#line 588
    float3 _S95 = vertexPos_0(i1_0, kernelContext_16);

#line 588
    float3 _S96 = transformPoint_0(_S92, _S95, kernelContext_16);

#line 588
    float3 _S97 = vertexPos_0(i2_0, kernelContext_16);

#line 588
    float3 _S98 = transformPoint_0(_S92, _S97, kernelContext_16);


    float b1_0 = bary_1.x;
    float b2_0 = bary_1.y;
    float b0_0 = 1.0f - b1_0 - b2_0;

#line 593
    float3 _S99 = float3(b0_0) ;

#line 593
    float3 _S100 = float3(b1_0) ;

#line 593
    float3 _S101 = float3(b2_0) ;
    float3 hitP_2 = _S99 * _S94 + _S100 * _S96 + _S101 * _S98;

    float3 ng_0 = normalize(cross(_S96 - _S94, _S98 - _S94));
    bool outside_0 = (dot(ng_0, dir_1)) <= 0.0f;

#line 597
    float3 nOut_2;
    if(outside_0)
    {

#line 598
        nOut_2 = ng_0;

#line 598
    }
    else
    {

#line 598
        nOut_2 = - ng_0;

#line 598
    }

#line 598
    float3 _S102 = vertexNormal_0(i0_0, kernelContext_16);

    float3 _S103 = _S99 * _S102;

#line 600
    float3 _S104 = vertexNormal_0(i1_0, kernelContext_16);

#line 600
    float3 _S105 = _S103 + _S100 * _S104;

#line 600
    float3 _S106 = vertexNormal_0(i2_0, kernelContext_16);

#line 600
    float3 nsObj_0 = _S105 + _S101 * _S106;

#line 600
    float3 ns_0;
    if((dot(nsObj_0, nsObj_0)) > 9.999999960041972e-13f)
    {

#line 601
        float3 _S107 = transformNormal_0(_S92, nsObj_0, kernelContext_16);

        float3 ns_1 = normalize(_S107);
        if((dot(ns_1, ng_0)) < 0.0f)
        {

#line 604
            ns_0 = - ns_1;

#line 604
        }
        else
        {

#line 604
            ns_0 = ns_1;

#line 604
        }

#line 601
    }
    else
    {

#line 601
        ns_0 = ng_0;

#line 601
    }

#line 601
    float3 hitN_2;

#line 607
    if(outside_0)
    {

#line 607
        hitN_2 = ns_0;

#line 607
    }
    else
    {

#line 607
        hitN_2 = - ns_0;

#line 607
    }

    float3 hitAlb_2 = float3(kernelContext_16->materials_0[mi_1], kernelContext_16->materials_0[mi_1 + 1U], kernelContext_16->materials_0[mi_1 + 2U]);
    uint texBase_0 = uint(kernelContext_16->materials_0[mi_1 + 10U]);

#line 610
    float3 hitAlb_3;
    if(texBase_0 > 0U)
    {
        uint _S108 = 2U * i0_0;
        uint _S109 = 2U * i1_0;
        uint _S110 = 2U * i2_0;
        float2 uv_1 = float2(b0_0)  * float2(kernelContext_16->uvs_0[_S108], kernelContext_16->uvs_0[_S108 + 1U]) + float2(b1_0)  * float2(kernelContext_16->uvs_0[_S109], kernelContext_16->uvs_0[_S109 + 1U]) + float2(b2_0)  * float2(kernelContext_16->uvs_0[_S110], kernelContext_16->uvs_0[_S110 + 1U]);

#line 616
        hitAlb_3 = hitAlb_2 * (((&kernelContext_16->texHeap_0->textures_0)->data_0[texBase_0 - 1U]).sample((kernelContext_16->texHeap_0->linearSampler_0), (uv_1), level((2.0f)))).xyz;

#line 611
    }
    else
    {

#line 611
        hitAlb_3 = hitAlb_2;

#line 611
    }

#line 611
    float3 _S111 = shadeOpaqueHit_0(instIdx_3, hitP_2, nOut_2, hitN_2, hitAlb_3, float3(kernelContext_16->materials_0[mi_1 + 3U], kernelContext_16->materials_0[mi_1 + 4U], kernelContext_16->materials_0[mi_1 + 5U]), kernelContext_16->materials_0[mi_1 + 6U], camOrg_3, baseCell_4, useHashCache_1, includeEmission_2, seed_3, kernelContext_16);

#line 624
    return _S111;
}


#line 59
float lum_0(float3 c_1)
{

#line 59
    return dot(c_1, float3(0.2125999927520752f, 0.71520000696182251f, 0.072200000286102295f));
}


#line 810
float3 clampFirefly_0(float3 c_2, float maxRad_0)
{
    if(maxRad_0 <= 0.0f)
    {

#line 813
        return c_2;
    }

#line 814
    float l_0 = lum_0(c_2);

#line 814
    float3 _S112;
    if(l_0 > maxRad_0)
    {

#line 815
        _S112 = c_2 * float3((maxRad_0 / l_0)) ;

#line 815
    }
    else
    {

#line 815
        _S112 = c_2;

#line 815
    }

#line 815
    return _S112;
}


#line 274
void hashDeposit_0(float3 pos_2, float3 n_7, float3 camOrg_4, float baseCell_5, float3 rad_2, KernelContext_0 thread* kernelContext_17)
{

#line 274
    bool _S113;

    if(any(isnan(rad_2)))
    {

#line 276
        _S113 = true;

#line 276
    }
    else
    {

#line 276
        _S113 = any(isinf(rad_2));

#line 276
    }

#line 276
    if(_S113)
    {

#line 277
        return;
    }

#line 278
    thread uint sig_2;
    uint _S114 = hashCell_0(pos_2, n_7, camOrg_4, baseCell_5, &sig_2);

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
        uint idx_1 = (_S114 + probe_1) & 262143U;

        uint prev_0;
        {
        uint _metal_cas_comparand = 0U;
        atomic_compare_exchange_weak_explicit(((atomic_uint device*)(kernelContext_17->hashKeys_0+idx_1)), &_metal_cas_comparand, sig_2, memory_order_relaxed, memory_order_relaxed);
        prev_0 = _metal_cas_comparand;
        }

#line 285
        if(prev_0 == 0U)
        {

#line 285
            _S113 = true;

#line 285
        }
        else
        {

#line 285
            _S113 = prev_0 == sig_2;

#line 285
        }

#line 285
        if(_S113)
        {
            uint b_4 = idx_1 * 4U;
            uint _S115 = b_4 + 3U;
            if((*(kernelContext_17->hashAccum_0+_S115)) < 32768U)
            {
                float3 clamped_0 = clamp(rad_2, float3(0.0f) , float3(64.0f) );

                uint _S116 = atomic_fetch_add_explicit(((atomic_uint device*)(kernelContext_17->hashAccum_0+b_4)), uint(clamped_0.x * 1024.0f + 0.5f), memory_order_relaxed);
                uint _S117 = atomic_fetch_add_explicit(((atomic_uint device*)(kernelContext_17->hashAccum_0+(b_4 + 1U))), uint(clamped_0.y * 1024.0f + 0.5f), memory_order_relaxed);
                uint _S118 = atomic_fetch_add_explicit(((atomic_uint device*)(kernelContext_17->hashAccum_0+(b_4 + 2U))), uint(clamped_0.z * 1024.0f + 0.5f), memory_order_relaxed);
                uint _S119 = atomic_fetch_add_explicit(((atomic_uint device*)(kernelContext_17->hashAccum_0+_S115)), 1U, memory_order_relaxed);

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


#line 631
float3 traceSpecularChain_0(float3 curOrg_0, float3 curDir_0, float3 thr_0, float3 camOrg_5, float baseCell_6, bool useHashCache_2, uint seed_4, KernelContext_0 thread* kernelContext_18)
{

#line 638
    bool cacheHit_0;

    if(kernelContext_18->params_0[7U] > 0U)
    {

#line 640
        cacheHit_0 = kernelContext_18->params_0[8U] > 0U;

#line 640
    }
    else
    {

#line 640
        cacheHit_0 = false;

#line 640
    }

#line 640
    float _S120 = pf_0(14U, kernelContext_18);

#line 640
    float _S121 = pf_0(15U, kernelContext_18);

#line 640
    float _S122 = pf_0(16U, kernelContext_18);
    float3 _S123 = float3(_S120, _S121, _S122);

    bool _S124 = kernelContext_18->params_0[9U] != 0U;

#line 643
    float3 bgInc_0 = curDir_0;

#line 643
    uint bounce_0 = 0U;

#line 643
    float3 _S125 = curOrg_0;

#line 643
    float3 _S126 = thr_0;
    for(;;)
    {

#line 644
        if(bounce_0 < 8U)
        {
        }
        else
        {

#line 644
            break;
        }
        thread RayDesc_0 ray_2;
        (&ray_2)->Origin_0 = _S125;
        (&ray_2)->Direction_0 = bgInc_0;
        (&ray_2)->TMin_0 = 0.0f;
        (&ray_2)->TMax_0 = 1.00000001504746622e+30f;
        thread raytracing::intersection_query<raytracing::triangle_data, raytracing::instancing> q_2;
        (&q_2)->reset({ (ray_2.Origin_0), (ray_2.Direction_0), (ray_2.TMin_0), (ray_2.TMax_0) }, (kernelContext_18->scene_0), (255U), _slang_ray_flags_to_intersection_params((1U)));
        for(;;)
        {

#line 653
            bool _S127 = ((&q_2)->next());

#line 653
            if(_S127)
            {
            }
            else
            {

#line 653
                break;
            }

#line 653
        }

        uint _S128 = (_slang_committed_intersection_type_to_uint((&q_2)->get_committed_intersection_type()));

#line 655
        if(_S128 != 1U)
        {

#line 656
            if(cacheHit_0)
            {

#line 656
                float3 _S129 = envRadiance_0(bgInc_0, kernelContext_18);

#line 656
                bgInc_0 = _S129;

#line 656
            }
            else
            {

#line 656
                bgInc_0 = _S123;

#line 656
            }

#line 656
            return _S126 * bgInc_0;
        }
        uint instIdx_5 = ((&q_2)->get_committed_instance_id());
        uint prim_3 = ((&q_2)->get_committed_primitive_id());
        float2 bary_3 = ((&q_2)->get_committed_triangle_barycentric_coord());

#line 660
        bool _S130;
        if(_S124)
        {

#line 661
            float _S131 = opacityAtGi_0(instIdx_5, prim_3, bary_3, kernelContext_18);


            if(_S131 < 0.05000000074505806f)
            {

#line 664
                _S130 = true;

#line 664
            }
            else
            {

#line 664
                if(_S131 < 0.99000000953674316f)
                {

#line 664
                    _S130 = (hash01_0(seed_4 + 401U + bounce_0 * 53U)) > _S131;

#line 664
                }
                else
                {

#line 664
                    _S130 = false;

#line 664
                }

#line 664
            }

#line 664
            if(_S130)
            {
                float _S132 = ((&q_2)->get_committed_distance());

#line 666
                _S125 = _S125 + bgInc_0 * float3((_S132 + 0.0010000000474974513f)) ;
                bounce_0 = bounce_0 + 1U;

#line 644
                continue;
            }

#line 661
        }

#line 670
        uint inst_3 = instIdx_5 * 16U;
        uint vo_2 = kernelContext_18->instances_0[inst_3];
        uint tri_2 = kernelContext_18->instances_0[inst_3 + 1U] + 3U * prim_3;
        uint mi_2 = kernelContext_18->instances_0[inst_3 + 2U] * 32U;

        uint i0_1 = kernelContext_18->indices_0[tri_2] + vo_2;
        uint i1_1 = kernelContext_18->indices_0[tri_2 + 1U] + vo_2;
        uint i2_1 = kernelContext_18->indices_0[tri_2 + 2U] + vo_2;
        uint _S133 = inst_3 + 4U;

#line 678
        float3 _S134 = vertexPos_0(i0_1, kernelContext_18);

#line 678
        float3 _S135 = transformPoint_0(_S133, _S134, kernelContext_18);

#line 678
        float3 _S136 = vertexPos_0(i1_1, kernelContext_18);

#line 678
        float3 _S137 = transformPoint_0(_S133, _S136, kernelContext_18);

#line 678
        float3 _S138 = vertexPos_0(i2_1, kernelContext_18);

#line 678
        float3 _S139 = transformPoint_0(_S133, _S138, kernelContext_18);


        float b1_1 = bary_3.x;
        float b2_1 = bary_3.y;
        float b0_1 = 1.0f - b1_1 - b2_1;

#line 683
        float3 _S140 = float3(b0_1) ;

#line 683
        float3 _S141 = float3(b1_1) ;

#line 683
        float3 _S142 = float3(b2_1) ;
        float3 hitP_3 = _S140 * _S135 + _S141 * _S137 + _S142 * _S139;

        float3 ng_1 = normalize(cross(_S137 - _S135, _S139 - _S135));
        bool outside_1 = (dot(ng_1, bgInc_0)) <= 0.0f;

#line 687
        float3 ngFace_0;
        if(outside_1)
        {

#line 688
            ngFace_0 = ng_1;

#line 688
        }
        else
        {

#line 688
            ngFace_0 = - ng_1;

#line 688
        }

#line 688
        float3 _S143 = vertexNormal_0(i0_1, kernelContext_18);

        float3 _S144 = _S140 * _S143;

#line 690
        float3 _S145 = vertexNormal_0(i1_1, kernelContext_18);

#line 690
        float3 _S146 = _S144 + _S141 * _S145;

#line 690
        float3 _S147 = vertexNormal_0(i2_1, kernelContext_18);

#line 690
        float3 nsObj_1 = _S146 + _S142 * _S147;

#line 690
        float3 ns_2;
        if((dot(nsObj_1, nsObj_1)) > 9.999999960041972e-13f)
        {

#line 691
            float3 _S148 = transformNormal_0(_S133, nsObj_1, kernelContext_18);

            float3 ns_3 = normalize(_S148);
            if((dot(ns_3, ng_1)) < 0.0f)
            {

#line 694
                ns_2 = - ns_3;

#line 694
            }
            else
            {

#line 694
                ns_2 = ns_3;

#line 694
            }

#line 691
        }
        else
        {

#line 691
            ns_2 = ng_1;

#line 691
        }

#line 691
        float3 nFace_0;

#line 697
        if(outside_1)
        {

#line 697
            nFace_0 = ns_2;

#line 697
        }
        else
        {

#line 697
            nFace_0 = - ns_2;

#line 697
        }

        float3 hitAlb_4 = float3(kernelContext_18->materials_0[mi_2], kernelContext_18->materials_0[mi_2 + 1U], kernelContext_18->materials_0[mi_2 + 2U]);
        uint texBase_1 = uint(kernelContext_18->materials_0[mi_2 + 10U]);

#line 700
        float3 hitAlb_5;
        if(texBase_1 > 0U)
        {
            uint _S149 = 2U * i0_1;
            uint _S150 = 2U * i1_1;
            uint _S151 = 2U * i2_1;
            float2 uv_2 = float2(b0_1)  * float2(kernelContext_18->uvs_0[_S149], kernelContext_18->uvs_0[_S149 + 1U]) + float2(b1_1)  * float2(kernelContext_18->uvs_0[_S150], kernelContext_18->uvs_0[_S150 + 1U]) + float2(b2_1)  * float2(kernelContext_18->uvs_0[_S151], kernelContext_18->uvs_0[_S151 + 1U]);

#line 706
            hitAlb_5 = hitAlb_4 * (((&kernelContext_18->texHeap_0->textures_0)->data_0[texBase_1 - 1U]).sample((kernelContext_18->texHeap_0->linearSampler_0), (uv_2), level((2.0f)))).xyz;

#line 701
        }
        else
        {

#line 701
            hitAlb_5 = hitAlb_4;

#line 701
        }

#line 711
        float3 hitEm_2 = float3(kernelContext_18->materials_0[mi_2 + 3U], kernelContext_18->materials_0[mi_2 + 4U], kernelContext_18->materials_0[mi_2 + 5U]);
        float hitMetal_2 = kernelContext_18->materials_0[mi_2 + 6U];
        float hitRough_0 = kernelContext_18->materials_0[mi_2 + 7U];
        float hitTrans_0 = kernelContext_18->materials_0[mi_2 + 8U];
        float _S152 = max(kernelContext_18->materials_0[mi_2 + 9U], 1.0010000467300415f);
        uint bSeed_0 = seed_4 + bounce_0 * 97U;


        if(hitTrans_0 > 0.0099999997764825821f)
        {

#line 719
            _S130 = (hash01_0(bSeed_0 + 19U)) < (hitTrans_0 * (1.0f - hitMetal_2));

#line 719
        }
        else
        {

#line 719
            _S130 = false;

#line 719
        }

#line 719
        bool _S153;

#line 719
        float3 hHit_0;

#line 719
        float3 hHit_1;

#line 719
        if(_S130)
        {

#line 719
            float eta_1;

            if(outside_1)
            {

#line 721
                eta_1 = _S152;

#line 721
            }
            else
            {

#line 721
                eta_1 = 1.0f / _S152;

#line 721
            }
            float3 woHit_0 = - bgInc_0;

            if(hitRough_0 > 0.019999999552965164f)
            {

#line 724
                hHit_0 = sampleGgxHalf_0(nFace_0, max(hitRough_0 * hitRough_0, 0.0010000000474974513f), hash01_0(bSeed_0 + 31U), hash01_0(bSeed_0 + 47U));

#line 724
            }
            else
            {

#line 724
                hHit_0 = nFace_0;

#line 724
            }

            if((dot(woHit_0, hHit_0)) <= 0.0f)
            {

#line 726
                hHit_1 = nFace_0;

#line 726
            }
            else
            {

#line 726
                hHit_1 = hHit_0;

#line 726
            }

            float _S154 = max(dot(woHit_0, hHit_1), 9.9999997473787516e-05f);
            float fHit_0 = fresnelDielectric_0(_S154, eta_1);
            float rHit_0 = 1.0f / eta_1;
            float _S155 = rHit_0 * rHit_0;

#line 731
            float kHit_0 = 1.0f - _S155 * (1.0f - _S154 * _S154);

            if(kHit_0 <= 0.0f)
            {

#line 733
                _S153 = true;

#line 733
            }
            else
            {

#line 733
                _S153 = (hash01_0(bSeed_0 + 67U)) < fHit_0;

#line 733
            }

#line 733
            float3 refl_0;

#line 733
            float3 _S156;

#line 733
            float3 _S157;

#line 733
            if(_S153)
            {
                float3 refl_1 = normalize(reflect(bgInc_0, hHit_1));
                if((dot(refl_1, ngFace_0)) <= 0.0f)
                {

#line 736
                    refl_0 = normalize(reflect(bgInc_0, ngFace_0));

#line 736
                }
                else
                {

#line 736
                    refl_0 = refl_1;

#line 736
                }

#line 736
                _S156 = hitP_3 + ngFace_0 * float3(0.0010000000474974513f) ;

#line 736
                _S157 = _S126;

#line 733
            }
            else
            {

#line 743
                float3 _S158 = - woHit_0 * float3(rHit_0) ;

#line 743
                float3 refr_0 = normalize(_S158 + float3((rHit_0 * _S154 - sqrt(kHit_0)))  * hHit_1);
                if((dot(refr_0, ngFace_0)) >= 0.0f)
                {
                    float _S159 = max(dot(woHit_0, ngFace_0), 9.9999997473787516e-05f);
                    float kG_0 = 1.0f - _S155 * (1.0f - _S159 * _S159);
                    if(kG_0 <= 0.0f)
                    {

                        float3 _S160 = hitP_3 + ngFace_0 * float3(0.0010000000474974513f) ;

#line 751
                        bgInc_0 = normalize(reflect(bgInc_0, ngFace_0));

#line 751
                        _S125 = _S160;
                        bounce_0 = bounce_0 + 1U;

#line 644
                        continue;
                    }

#line 644
                    refl_0 = normalize(_S158 + float3((rHit_0 * _S159 - sqrt(kG_0)))  * ngFace_0);

#line 744
                }
                else
                {

#line 744
                    refl_0 = refr_0;

#line 744
                }

#line 758
                float3 _S161 = _S126 * (hitAlb_5 * float3(_S155) );

#line 758
                _S156 = hitP_3 - ngFace_0 * float3(0.0010000000474974513f) ;

#line 758
                _S157 = _S161;

#line 733
            }

#line 733
            bgInc_0 = refl_0;

#line 733
            _S125 = _S156;

#line 733
            _S126 = _S157;

#line 760
            bounce_0 = bounce_0 + 1U;

#line 644
            continue;
        }

#line 764
        if(hitMetal_2 > 0.69999998807907104f)
        {

#line 764
            _S153 = hitRough_0 < 0.34999999403953552f;

#line 764
        }
        else
        {

#line 764
            _S153 = false;

#line 764
        }

#line 764
        bool _S162;

#line 764
        if(_S153)
        {

#line 764
            _S162 = bounce_0 < 7U;

#line 764
        }
        else
        {

#line 764
            _S162 = false;

#line 764
        }

#line 764
        if(_S162)
        {
            float3 woHit_1 = - bgInc_0;

            if(hitRough_0 > 0.019999999552965164f)
            {

#line 768
                hHit_0 = sampleGgxHalf_0(nFace_0, max(hitRough_0 * hitRough_0, 0.0010000000474974513f), hash01_0(bSeed_0 + 31U), hash01_0(bSeed_0 + 47U));

#line 768
            }
            else
            {

#line 768
                hHit_0 = nFace_0;

#line 768
            }

            float3 refl_2 = normalize(reflect(bgInc_0, hHit_0));
            if((dot(refl_2, ngFace_0)) <= 0.0f)
            {

#line 771
                hHit_1 = normalize(reflect(bgInc_0, ngFace_0));

#line 771
            }
            else
            {

#line 771
                hHit_1 = refl_2;

#line 771
            }

            float3 _S163 = _S126 * schlick_0(hitAlb_5, max(dot(woHit_1, hHit_0), 0.0f));

            float3 _S164 = hitP_3 + ngFace_0 * float3(0.0010000000474974513f) ;

#line 775
            bgInc_0 = hHit_1;

#line 775
            _S125 = _S164;

#line 775
            _S126 = _S163;
            bounce_0 = bounce_0 + 1U;

#line 644
            continue;
        }

#line 782
        float3 _S165 = float3(0.0f) ;

#line 782
        thread float3 cachedIndirect_2 = _S165;
        if(useHashCache_2)
        {

#line 783
            bool _S166 = hashQuery_0(hitP_3, nFace_0, camOrg_5, baseCell_6, &cachedIndirect_2, kernelContext_18);

#line 783
            cacheHit_0 = _S166;

#line 783
        }
        else
        {

#line 783
            cacheHit_0 = false;

#line 783
        }
        bool _S167 = !cacheHit_0;

#line 784
        if(_S167)
        {

#line 784
            cacheHit_0 = true;

#line 784
        }
        else
        {

#line 784
            if(useHashCache_2)
            {

#line 784
                cacheHit_0 = (hash01_0(bSeed_0 + 71U)) < 0.25f;

#line 784
            }
            else
            {

#line 784
                cacheHit_0 = false;

#line 784
            }

#line 784
        }

#line 784
        if(cacheHit_0)
        {

#line 784
            float3 _S168 = traceRtBounce_0(hitP_3 + ngFace_0 * float3(0.0010000000474974513f) , cosineHemisphere_0(hash01_0(bSeed_0 + 79U), hash01_0(bSeed_0 + 83U), nFace_0), camOrg_5, baseCell_6, useHashCache_2, false, bSeed_0 + 89U, kernelContext_18);

#line 784
            float _S169 = pf_0(54U, kernelContext_18);

#line 790
            if(_S169 > 0.0f)
            {
                float l_1 = lum_0(_S168);
                if(l_1 > _S169)
                {

#line 793
                    bgInc_0 = _S168 * float3((_S169 / l_1)) ;

#line 793
                }
                else
                {

#line 793
                    bgInc_0 = _S168;

#line 793
                }

#line 790
            }
            else
            {

#line 790
                bgInc_0 = _S168;

#line 790
            }

#line 796
            float3 _S170 = max(bgInc_0, _S165);
            if(useHashCache_2)
            {

#line 797
                hashDeposit_0(hitP_3, nFace_0, camOrg_5, baseCell_6, _S170, kernelContext_18);

#line 797
            }

            if(_S167)
            {

#line 800
                cachedIndirect_2 = _S170;

#line 799
            }

#line 784
        }

#line 784
        float3 _S171 = shadeOpaqueHitIndirect_0(instIdx_5, hitP_3, ngFace_0, nFace_0, hitAlb_5, hitEm_2, hitMetal_2, cachedIndirect_2, true, bSeed_0 + 13U, kernelContext_18);

#line 802
        return _S126 * _S171;
    }



    return float3(0.0f) ;
}


#line 820
[[kernel]] void gi_trace(uint3 tid_0 [[thread_position_in_grid]], uint device* params_1 [[buffer(13)]], texture2d<uint, access::sample> curIds_1 [[texture(1)]], texture2d<float, access::sample> curGuide_1 [[texture(0)]], float device* albedoDepth_1 [[buffer(12)]], float device* materials_1 [[buffer(5)]], texture2d<float, access::read_write> texIndirectOut_1 [[texture(6)]], texture2d<float, access::sample> prevDirect_1 [[texture(2)]], texture2d<float, access::sample> prevIndirect_1 [[texture(3)]], texture2d<float, access::sample> prevSpec_1 [[texture(4)]], texture2d<float, access::sample> prevEmissive_1 [[texture(5)]], metal::raytracing::acceleration_structure<metal::raytracing::instancing> scene_1 [[buffer(1)]], uint device* instances_1 [[buffer(4)]], uint device* indices_1 [[buffer(3)]], float device* uvs_1 [[buffer(10)]], TexHeap_default_0 constant* texHeap_1 [[buffer(0)]], float device* envPixels_1 [[buffer(9)]], float device* positions_1 [[buffer(2)]], float device* vnormals_1 [[buffer(11)]], uint device* hashKeys_1 [[buffer(14)]], float device* hashRadiance_1 [[buffer(16)]], uint device* lights_1 [[buffer(6)]], float device* emitCdf_1 [[buffer(8)]], float device* emitters_1 [[buffer(7)]], uint device* hashAccum_1 [[buffer(15)]], texture2d<float, access::read_write> texSpecOut_1 [[texture(7)]], float device* beautyOut_1 [[buffer(17)]], float device* lightingOut_1 [[buffer(18)]])
{

#line 820
    thread KernelContext_0 kernelContext_19;

#line 820
    (&kernelContext_19)->params_0 = params_1;

#line 820
    (&kernelContext_19)->curIds_0 = curIds_1;

#line 820
    (&kernelContext_19)->curGuide_0 = curGuide_1;

#line 820
    (&kernelContext_19)->albedoDepth_0 = albedoDepth_1;

#line 820
    (&kernelContext_19)->materials_0 = materials_1;

#line 820
    (&kernelContext_19)->texIndirectOut_0 = texIndirectOut_1;

#line 820
    (&kernelContext_19)->prevDirect_0 = prevDirect_1;

#line 820
    (&kernelContext_19)->prevIndirect_0 = prevIndirect_1;

#line 820
    (&kernelContext_19)->prevSpec_0 = prevSpec_1;

#line 820
    (&kernelContext_19)->prevEmissive_0 = prevEmissive_1;

#line 820
    (&kernelContext_19)->scene_0 = scene_1;

#line 820
    (&kernelContext_19)->instances_0 = instances_1;

#line 820
    (&kernelContext_19)->indices_0 = indices_1;

#line 820
    (&kernelContext_19)->uvs_0 = uvs_1;

#line 820
    (&kernelContext_19)->texHeap_0 = texHeap_1;

#line 820
    (&kernelContext_19)->envPixels_0 = envPixels_1;

#line 820
    (&kernelContext_19)->positions_0 = positions_1;

#line 820
    (&kernelContext_19)->vnormals_0 = vnormals_1;

#line 820
    (&kernelContext_19)->hashKeys_0 = hashKeys_1;

#line 820
    (&kernelContext_19)->hashRadiance_0 = hashRadiance_1;

#line 820
    (&kernelContext_19)->lights_0 = lights_1;

#line 820
    (&kernelContext_19)->emitCdf_0 = emitCdf_1;

#line 820
    (&kernelContext_19)->emitters_0 = emitters_1;

#line 820
    (&kernelContext_19)->hashAccum_0 = hashAccum_1;

#line 820
    (&kernelContext_19)->texSpecOut_0 = texSpecOut_1;

#line 820
    (&kernelContext_19)->beautyOut_0 = beautyOut_1;

#line 820
    (&kernelContext_19)->lightingOut_0 = lightingOut_1;

    uint w_4 = params_1[0U];
    uint h_4 = params_1[1U];
    uint _S172 = tid_0.x;

#line 824
    bool useSS_0;

#line 824
    if(_S172 >= w_4)
    {

#line 824
        useSS_0 = true;

#line 824
    }
    else
    {

#line 824
        useSS_0 = (tid_0.y) >= h_4;

#line 824
    }

#line 824
    if(useSS_0)
    {

#line 825
        return;
    }
    uint2 _S173 = tid_0.xy;

#line 827
    int2 _S174 = int2(_S173);
    int3 _S175 = int3(_S174, int(0));

#line 828
    uint2 hid_0 = (((&kernelContext_19)->curIds_0).read(vec<uint,2>(((_S175)).xy), uint(((_S175)).z)).xy);
    if((hid_0.x) == 0U)
    {

#line 830
        return;
    }
    uint _S176 = tid_0.y;

#line 832
    uint pixel_0 = _S176 * w_4 + _S172;
    float4 guide_0 = (((&kernelContext_19)->curGuide_0).read(vec<uint,2>(((_S175)).xy), uint(((_S175)).z)));


    uint _S177 = 4U * pixel_0;

#line 836
    float depth_0 = (&kernelContext_19)->albedoDepth_0[_S177 + 3U];
    if(depth_0 <= 9.9999997473787516e-06f)
    {

#line 838
        return;
    }
    uint _S178 = max((&kernelContext_19)->params_0[48U], 1U);
    uint _S179 = max((&kernelContext_19)->params_0[49U], 1U);

#line 841
    float _S180 = pf_0(2U, &kernelContext_19);

    float aspect_3 = float(_S178) / float(_S179);

#line 843
    float _S181 = pf_0(50U, &kernelContext_19);

#line 843
    float _S182 = pf_0(51U, &kernelContext_19);

    if(_S178 == w_4)
    {

#line 845
        useSS_0 = _S179 == h_4;

#line 845
    }
    else
    {

#line 845
        useSS_0 = false;

#line 845
    }

#line 845
    uint2 vbufCoord_0;
    if(useSS_0)
    {

#line 846
        vbufCoord_0 = _S173;

#line 846
    }
    else
    {

#line 848
        uint _S183 = (_S172 * 2U + 1U) * _S178 / (2U * w_4);

#line 848
        uint _S184 = min(_S183, _S178 - 1U);
        uint _S185 = (_S176 * 2U + 1U) * _S179 / (2U * h_4);

#line 849
        vbufCoord_0 = uint2(_S184, min(_S185, _S179 - 1U));

#line 846
    }



    float2 pxRay_0 = float2(float(vbufCoord_0.x) + 0.5f - _S181, float(vbufCoord_0.y) + 0.5f - _S182);

#line 850
    float _S186 = pf_0(24U, &kernelContext_19);

#line 850
    float _S187 = pf_0(28U, &kernelContext_19);

#line 850
    float _S188 = pf_0(32U, &kernelContext_19);
    float3 camOrg_6 = float3(_S186, _S187, _S188);
    thread float3 camDir_1;

#line 852
    float3 _S189 = pixelRayDir_0(pxRay_0, _S178, _S179, _S180, aspect_3, &camDir_1, &kernelContext_19);


    float3 p_1 = camOrg_6 + _S189 * float3((depth_0 / max(- camDir_1.z, 9.9999997473787516e-05f))) ;
    float3 wo_1 = - _S189;
    float3 n_10 = normalize(guide_0.xyz);

#line 857
    float3 n_11;
    if((dot(wo_1, n_10)) < 0.0f)
    {

#line 858
        n_11 = - n_10;

#line 858
    }
    else
    {

#line 858
        n_11 = n_10;

#line 858
    }


    float3 albedo_0 = float3((&kernelContext_19)->albedoDepth_0[_S177], (&kernelContext_19)->albedoDepth_0[_S177 + 1U], (&kernelContext_19)->albedoDepth_0[_S177 + 2U]);

    uint mi_3 = (hid_0.y - 1U) * 32U;
    float metallic_0 = (&kernelContext_19)->materials_0[mi_3 + 6U];
    float rough_0 = (&kernelContext_19)->materials_0[mi_3 + 7U];
    float transmission_0 = (&kernelContext_19)->materials_0[mi_3 + 8U];
    float _S190 = max((&kernelContext_19)->materials_0[mi_3 + 9U], 1.0010000467300415f);
    float coat_0 = (&kernelContext_19)->materials_0[mi_3 + 15U];
    float volDensity_0 = (&kernelContext_19)->materials_0[mi_3 + 31U];
    float4 _S191 = (((&kernelContext_19)->texIndirectOut_0).read(vec<uint,2>(((_S174)).xy)));
    float giW_0 = _S191.w;

    uint giFlags_0 = (&kernelContext_19)->params_0[52U];
    if((giFlags_0 & 1U) != 0U)
    {

#line 874
        useSS_0 = (&kernelContext_19)->params_0[55U] != 0U;

#line 874
    }
    else
    {

#line 874
        useSS_0 = false;

#line 874
    }
    bool useSpec_0 = (giFlags_0 & 2U) != 0U;
    bool useCache_0 = (giFlags_0 & 4U) != 0U;

#line 876
    float _S192 = pf_0(53U, &kernelContext_19);
    float _S193 = max(_S192, 0.019999999552965164f);

#line 877
    float _S194 = pf_0(54U, &kernelContext_19);


    uint seed_5 = ((pixel_0 * 747796405U) ^ ((&kernelContext_19)->params_0[4U] * 2654435761U)) ^ 1337U;
    float3 giOrigin_0 = p_1 + n_11 * float3(max(_S193 * 0.05000000074505806f, 0.0020000000949949026f)) ;

    float _S195 = max(dot(wo_1, n_11), 9.9999997473787516e-05f);
    float fSel_0 = fresnelDielectric_0(_S195, _S190);
    float _S196 = 1.0f - metallic_0;

#line 885
    float kD_0 = _S196 * (1.0f - transmission_0) * (1.0f - fSel_0);



    float3 _S197 = float3(0.0f) ;

#line 889
    bool ssrHit_0;
    if(kD_0 > 0.0010000000474974513f)
    {

#line 890
        ssrHit_0 = giW_0 > 0.0010000000474974513f;

#line 890
    }
    else
    {

#line 890
        ssrHit_0 = false;

#line 890
    }

#line 890
    if(ssrHit_0)
    {

#line 890
        ssrHit_0 = volDensity_0 <= 0.0f;

#line 890
    }
    else
    {

#line 890
        ssrHit_0 = false;

#line 890
    }

#line 890
    float3 indirectDiffuse_0;

#line 890
    if(ssrHit_0)
    {


        float3 wiDiff_0 = cosineHemisphere_0(hash01_0(seed_5 + 1U), hash01_0(seed_5 + 7U), n_11);

        thread float3 incomingDiff_0 = _S197;

        if(useSS_0)
        {

#line 898
            bool _S198 = screenSpaceTrace_0(giOrigin_0, wiDiff_0, float(w_4), float(h_4), aspect_3, _S180, _S193, false, hash01_0(seed_5 + 3U), &incomingDiff_0, &kernelContext_19);

#line 898
            ssrHit_0 = _S198;

#line 898
        }
        else
        {

#line 898
            ssrHit_0 = false;

#line 898
        }

#line 903
        if(!ssrHit_0)
        {

#line 903
            float3 _S199 = traceRtBounce_0(giOrigin_0, wiDiff_0, camOrg_6, _S193, useCache_0, false, seed_5 + 17U, &kernelContext_19);

            incomingDiff_0 = _S199;

#line 903
        }



        incomingDiff_0 = clampFirefly_0(max(incomingDiff_0, _S197), _S194);



        if(useCache_0)
        {

#line 911
            hashDeposit_0(p_1, n_11, camOrg_6, _S193, incomingDiff_0, &kernelContext_19);

#line 911
        }

#line 911
        indirectDiffuse_0 = float3(kD_0)  * albedo_0 * incomingDiff_0;

#line 890
    }
    else
    {

#line 890
        indirectDiffuse_0 = _S197;

#line 890
    }

#line 890
    float3 _S200 = float3(giW_0) ;

#line 916
    float3 finalInd_0 = _S191.xyz + _S200 * indirectDiffuse_0;
    (&kernelContext_19)->texIndirectOut_0.write(float4(finalInd_0, 0.0f),_S173);



    float coatRough_0 = (&kernelContext_19)->materials_0[mi_3 + 16U];

#line 921
    float effRough_0;
    if(coat_0 > 0.34999999403953552f)
    {

#line 922
        effRough_0 = min(rough_0, coatRough_0);

#line 922
    }
    else
    {

#line 922
        effRough_0 = rough_0;

#line 922
    }
    float _S201 = max(effRough_0 * effRough_0, 0.0010000000474974513f);
    if(useSpec_0)
    {

#line 924
        if(rough_0 < 0.44999998807907104f)
        {

#line 924
            ssrHit_0 = true;

#line 924
        }
        else
        {

#line 924
            ssrHit_0 = metallic_0 > 0.25f;

#line 924
        }

#line 924
        if(ssrHit_0)
        {

#line 924
            ssrHit_0 = true;

#line 924
        }
        else
        {

#line 924
            ssrHit_0 = coat_0 > 0.10000000149011612f;

#line 924
        }

#line 924
        if(ssrHit_0)
        {

#line 924
            ssrHit_0 = true;

#line 924
        }
        else
        {

#line 924
            ssrHit_0 = transmission_0 > 0.0099999997764825821f;

#line 924
        }

#line 924
    }
    else
    {

#line 924
        ssrHit_0 = false;

#line 924
    }

#line 924
    float3 hT_0;

#line 924
    float3 addedSpec_0;

#line 924
    if(ssrHit_0)
    {

        if(effRough_0 < 0.02500000037252903f)
        {

#line 927
            hT_0 = normalize(reflect(- wo_1, n_11));

#line 927
        }
        else
        {

#line 927
            hT_0 = sampleGgxReflection_0(wo_1, n_11, _S201, hash01_0(seed_5 + 41U), hash01_0(seed_5 + 73U));

#line 927
        }

        if((dot(hT_0, n_11)) > 0.0f)
        {
            thread float3 specRad_0 = _S197;

            if(useSS_0)
            {

#line 933
                useSS_0 = transmission_0 < 0.05000000074505806f;

#line 933
            }
            else
            {

#line 933
                useSS_0 = false;

#line 933
            }

#line 933
            if(useSS_0)
            {

#line 933
                bool _S202 = screenSpaceTrace_0(giOrigin_0, hT_0, float(w_4), float(h_4), aspect_3, _S180, _S193, true, hash01_0(seed_5 + 59U), &specRad_0, &kernelContext_19);

#line 933
                ssrHit_0 = _S202;

#line 933
            }
            else
            {

#line 933
                ssrHit_0 = false;

#line 933
            }

#line 938
            if(!ssrHit_0)
            {

#line 938
                float3 _S203 = traceSpecularChain_0(giOrigin_0, hT_0, float3(1.0f) , camOrg_6, _S193, useCache_0, seed_5 + 89U, &kernelContext_19);

                specRad_0 = _S203;

#line 938
            }

#line 943
            float3 _S204 = clampFirefly_0(max(specRad_0, _S197), _S194);

#line 943
            specRad_0 = _S204;

#line 943
            addedSpec_0 = clamp(mix(float3(fSel_0) , schlick_0(albedo_0, _S195), float3(metallic_0) ) * float3((1.0f - rough_0 * 0.44999998807907104f))  + float3((coat_0 * fresnelDielectric_0(_S195, 1.5f) * (1.0f - coatRough_0 * 0.44999998807907104f))) , _S197, float3(1.0f) ) * _S204;

#line 929
        }
        else
        {

#line 929
            addedSpec_0 = _S197;

#line 929
        }

#line 924
    }
    else
    {

#line 924
        addedSpec_0 = _S197;

#line 924
    }

#line 952
    if(transmission_0 > 0.0010000000474974513f)
    {

#line 952
        useSS_0 = metallic_0 < 0.99900001287460327f;

#line 952
    }
    else
    {

#line 952
        useSS_0 = false;

#line 952
    }

#line 952
    if(useSS_0)
    {

        if(rough_0 > 0.019999999552965164f)
        {

#line 955
            hT_0 = sampleGgxHalf_0(n_11, _S201, hash01_0(seed_5 + 101U), hash01_0(seed_5 + 137U));

#line 955
        }
        else
        {

#line 955
            hT_0 = n_11;

#line 955
        }

        if((dot(wo_1, hT_0)) <= 0.0f)
        {

#line 957
            hT_0 = n_11;

#line 957
        }

        float _S205 = max(dot(wo_1, hT_0), 9.9999997473787516e-05f);
        float fEntry_0 = fresnelDielectric_0(_S205, _S190);
        float r_4 = 1.0f / _S190;
        float _S206 = r_4 * r_4;

#line 962
        float k_2 = 1.0f - _S206 * (1.0f - _S205 * _S205);
        if(k_2 > 0.0f)
        {
            float3 _S207 = - wo_1 * float3(r_4) ;

#line 965
            float3 wiTrans_0 = normalize(_S207 + float3((r_4 * _S205 - sqrt(k_2)))  * hT_0);

#line 965
            float3 wiTrans_1;
            if((dot(wiTrans_0, n_11)) >= 0.0f)
            {

#line 966
                wiTrans_1 = normalize(_S207 + float3((r_4 * _S195 - sqrt(max(1.0f - _S206 * (1.0f - _S195 * _S195), 0.0f))))  * n_11);

#line 966
            }
            else
            {

#line 966
                wiTrans_1 = wiTrans_0;

#line 966
            }

#line 966
            float3 _S208 = traceSpecularChain_0(p_1 - n_11 * float3(max(_S193 * 0.019999999552965164f, 0.0020000000949949026f)) , wiTrans_1, albedo_0 * float3(_S196)  * float3(transmission_0)  * float3((1.0f - fEntry_0))  * float3(_S206) , camOrg_6, _S193, useCache_0, seed_5 + 193U, &kernelContext_19);

#line 966
            addedSpec_0 = addedSpec_0 + clampFirefly_0(max(_S208, _S197), _S194);

#line 963
        }

#line 952
    }

#line 980
    float3 finalSpecAdd_0 = _S200 * addedSpec_0;
    if(any(finalSpecAdd_0 > _S197))
    {
        float4 _S209 = (((&kernelContext_19)->texSpecOut_0).read(vec<uint,2>(((_S174)).xy)));
        (&kernelContext_19)->texSpecOut_0.write(float4(_S209.xyz + finalSpecAdd_0, _S209.w),_S173);

#line 981
    }

#line 988
    if((&kernelContext_19)->params_0[47U] == 0U)
    {
        uint _S210 = 3U * pixel_0;

#line 990
        float device* _S211 = (&kernelContext_19)->beautyOut_0+_S210;

#line 990
        float _S212 = finalSpecAdd_0.x;

#line 990
        *_S211 = *_S211 + (giW_0 * indirectDiffuse_0.x + _S212);
        float device* _S213 = (&kernelContext_19)->beautyOut_0+(_S210 + 1U);

#line 991
        float _S214 = finalSpecAdd_0.y;

#line 991
        *_S213 = *_S213 + (giW_0 * indirectDiffuse_0.y + _S214);
        float device* _S215 = (&kernelContext_19)->beautyOut_0+(_S210 + 2U);

#line 992
        float _S216 = finalSpecAdd_0.z;

#line 992
        *_S215 = *_S215 + (giW_0 * indirectDiffuse_0.z + _S216);
        if((&kernelContext_19)->params_0[12U] != 0U)
        {
            uint lo_0 = 65U * pixel_0;
            *((&kernelContext_19)->lightingOut_0+(lo_0 + 3U)) = finalInd_0.x;
            *((&kernelContext_19)->lightingOut_0+(lo_0 + 4U)) = finalInd_0.y;
            *((&kernelContext_19)->lightingOut_0+(lo_0 + 5U)) = finalInd_0.z;
            float device* _S217 = (&kernelContext_19)->lightingOut_0+(lo_0 + 6U);

#line 999
            *_S217 = *_S217 + _S212;
            float device* _S218 = (&kernelContext_19)->lightingOut_0+(lo_0 + 7U);

#line 1000
            *_S218 = *_S218 + _S214;
            float device* _S219 = (&kernelContext_19)->lightingOut_0+(lo_0 + 8U);

#line 1001
            *_S219 = *_S219 + _S216;

#line 993
        }

#line 988
    }

#line 1004
    return;
}

