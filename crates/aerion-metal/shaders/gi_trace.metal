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
            

#line 857 "shaders/aerion/gi_trace.slang"
constant array<float, int(3)> STEP_FRACS_0 = { { 0.2199999988079071f, 0.55000001192092896f, 1.0f } };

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


#line 59 "shaders/aerion/gi_trace.slang"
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


#line 61
float pf_0(uint i_0, KernelContext_0 thread* kernelContext_0)
{

#line 61
    return (as_type<float>((kernelContext_0->params_0[i_0])));
}


#line 191
float3 pixelRayDir_0(float2 px_0, uint w_0, uint h_0, float t_0, float aspect_0, float3 thread* camDir_0, KernelContext_0 thread* kernelContext_1)
{
    float _S1 = 2.0f * px_0.x / float(w_0) - 1.0f;

#line 193
    float _S2 = pf_0(17U, kernelContext_1);

#line 193
    float u_0 = (_S1 + _S2) * aspect_0 * t_0;
    float _S3 = 1.0f - 2.0f * px_0.y / float(h_0);

#line 194
    float _S4 = pf_0(18U, kernelContext_1);
    *camDir_0 = normalize(float3(u_0, (_S3 + _S4) * t_0, -1.0f));
    thread float3 worldDir_0;

#line 196
    uint r_0 = 0U;
    for(;;)
    {

#line 197
        if(r_0 < 3U)
        {
        }
        else
        {

#line 197
            break;
        }
        uint o_0 = 21U + 4U * r_0;

#line 199
        uint _S5 = r_0;

#line 199
        float _S6 = pf_0(o_0, kernelContext_1);
        float _S7 = _S6 * (*camDir_0).x;

#line 200
        float _S8 = pf_0(o_0 + 1U, kernelContext_1);

#line 200
        float _S9 = _S7 + _S8 * (*camDir_0).y;

#line 200
        float _S10 = pf_0(o_0 + 2U, kernelContext_1);

#line 200
        worldDir_0[_S5] = _S9 + _S10 * (*camDir_0).z;

#line 197
        r_0 = r_0 + 1U;

#line 197
    }

#line 202
    return normalize(worldDir_0);
}


#line 173
float fresnelDielectric_0(float cosi_0, float eta_0)
{
    float s2_0 = (1.0f - cosi_0 * cosi_0) / (eta_0 * eta_0);
    if(s2_0 >= 1.0f)
    {

#line 177
        return 1.0f;
    }

#line 178
    float cost_0 = sqrt(max(1.0f - s2_0, 0.0f));
    float _S11 = eta_0 * cost_0;

#line 179
    float rs_0 = (cosi_0 - _S11) / (cosi_0 + _S11);
    float _S12 = eta_0 * cosi_0;

#line 180
    float rp_0 = (_S12 - cost_0) / (_S12 + cost_0);
    return 0.5f * (rs_0 * rs_0 + rp_0 * rp_0);
}


#line 66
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


#line 135
void basis_0(float3 n_0, float3 thread* t_1, float3 thread* b_0)
{
    float _S13 = n_0.z;

#line 137
    float s_0;

#line 137
    if(_S13 >= 0.0f)
    {

#line 137
        s_0 = 1.0f;

#line 137
    }
    else
    {

#line 137
        s_0 = -1.0f;

#line 137
    }
    float a_0 = -1.0f / (s_0 + _S13);
    float _S14 = n_0.x;

#line 139
    float _S15 = n_0.y;

#line 139
    float k_0 = _S14 * _S15 * a_0;
    *t_1 = float3(1.0f + s_0 * _S14 * _S14 * a_0, s_0 * k_0, - s_0 * _S14);
    *b_0 = float3(k_0, s_0 + _S15 * _S15 * a_0, - _S15);
    return;
}


#line 144
float3 cosineHemisphere_0(float u1_0, float u2_0, float3 n_1)
{
    float r_1 = sqrt(max(u1_0, 0.0f));
    float phi_0 = 6.2831854820251465f * u2_0;
    float x_0 = r_1 * cos(phi_0);
    float y_0 = r_1 * sin(phi_0);
    float z_0 = sqrt(max(1.0f - u1_0, 0.0f));
    thread float3 t_2;

#line 151
    thread float3 b_1;
    basis_0(n_1, &t_2, &b_1);
    return normalize(t_2 * float3(x_0)  + b_1 * float3(y_0)  + n_1 * float3(z_0) );
}


#line 206
bool projectCurScreen_0(float3 pWorld_0, float w_1, float h_1, float aspect_1, float tanHalf_0, float2 thread* px_1, float thread* linZ_0, KernelContext_0 thread* kernelContext_2)
{
    thread float3 pc_0;

#line 208
    uint r_2 = 0U;
    for(;;)
    {

#line 209
        if(r_2 < 3U)
        {
        }
        else
        {

#line 209
            break;
        }
        uint o_1 = 33U + 4U * r_2;

#line 211
        uint _S16 = r_2;

#line 211
        float _S17 = pf_0(o_1, kernelContext_2);
        float _S18 = _S17 * pWorld_0.x;

#line 212
        float _S19 = pf_0(o_1 + 1U, kernelContext_2);

#line 212
        float _S20 = _S18 + _S19 * pWorld_0.y;

#line 212
        float _S21 = pf_0(o_1 + 2U, kernelContext_2);

#line 212
        float _S22 = _S20 + _S21 * pWorld_0.z;

#line 212
        float _S23 = pf_0(o_1 + 3U, kernelContext_2);

#line 212
        pc_0[_S16] = _S22 + _S23;

#line 209
        r_2 = r_2 + 1U;

#line 209
    }

#line 214
    float _S24 = - pc_0.z;

#line 214
    *linZ_0 = _S24;
    if(_S24 <= 9.9999997473787516e-05f)
    {
        *px_1 = float2(-1.0f) ;
        return false;
    }

    float v_1 = pc_0.y / *linZ_0;
    float _S25 = pc_0.x / *linZ_0 / (aspect_1 * tanHalf_0);

#line 222
    float _S26 = pf_0(17U, kernelContext_2);

#line 222
    float ndcX_0 = _S25 - _S26;
    float _S27 = v_1 / tanHalf_0;

#line 223
    float _S28 = pf_0(18U, kernelContext_2);
    float _S29 = 0.5f * (ndcX_0 + 1.0f) * w_1;

#line 224
    *px_1 = float2(_S29, 0.5f * (1.0f - (_S27 - _S28)) * h_1);

#line 224
    bool _S30;
    if(_S29 >= 0.0f)
    {

#line 225
        _S30 = ((*px_1).x) < w_1;

#line 225
    }
    else
    {

#line 225
        _S30 = false;

#line 225
    }

#line 225
    if(_S30)
    {

#line 225
        _S30 = ((*px_1).y) >= 0.0f;

#line 225
    }
    else
    {

#line 225
        _S30 = false;

#line 225
    }

#line 225
    if(_S30)
    {

#line 225
        _S30 = ((*px_1).y) < h_1;

#line 225
    }
    else
    {

#line 225
        _S30 = false;

#line 225
    }

#line 225
    return _S30;
}


#line 363
bool screenSpaceTrace_0(float3 origin_0, float3 dir_0, float w_2, float h_2, float aspect_2, float tanHalf_1, float baseCell_0, bool includeEmissiveAndSpec_0, float jitter_0, float3 thread* outRad_0, KernelContext_0 thread* kernelContext_3)
{

#line 375
    *outRad_0 = float3(0.0f) ;
    float _S31 = max(baseCell_0 * 0.34999999403953552f, 0.019999999552965164f) * (0.5f + jitter_0);

#line 376
    uint s_1 = 0U;

#line 376
    float t_3 = _S31;

    for(;;)
    {

#line 378
        if(s_1 < 8U)
        {
        }
        else
        {

#line 378
            break;
        }

        thread float2 sp_0;
        thread float rayZ_0;

#line 382
        bool _S32 = projectCurScreen_0(origin_0 + dir_0 * float3(t_3) , w_2, h_2, aspect_2, tanHalf_1, &sp_0, &rayZ_0, kernelContext_3);
        if(!_S32)
        {

#line 384
            return false;
        }
        int3 _S33 = int3(int2(int(sp_0.x), int(sp_0.y)), int(0));
        if((((kernelContext_3->curIds_0).read(vec<uint,2>(((_S33)).xy), uint(((_S33)).z)).xy).x) != 0U)
        {
            float4 hG_0 = ((kernelContext_3->curGuide_0).read(vec<uint,2>(((_S33)).xy), uint(((_S33)).z)));

            float dz_0 = rayZ_0 - hG_0.w;
            float _S34 = max(t_3 * 0.34999999403953552f, baseCell_0 * 0.75f);

#line 392
            bool _S35;
            if(dz_0 > 0.0099999997764825821f)
            {

#line 393
                _S35 = dz_0 < _S34;

#line 393
            }
            else
            {

#line 393
                _S35 = false;

#line 393
            }

#line 393
            bool _S36;

#line 393
            if(_S35)
            {

#line 393
                _S36 = (dot(hG_0.xyz, dir_0)) < 0.15000000596046448f;

#line 393
            }
            else
            {

#line 393
                _S36 = false;

#line 393
            }

#line 393
            if(_S36)
            {
                float3 rad_0 = ((kernelContext_3->prevDirect_0).read(vec<uint,2>(((_S33)).xy), uint(((_S33)).z))).xyz + ((kernelContext_3->prevIndirect_0).read(vec<uint,2>(((_S33)).xy), uint(((_S33)).z))).xyz;

#line 395
                float3 rad_1;
                if(includeEmissiveAndSpec_0)
                {

#line 396
                    rad_1 = rad_0 + (((kernelContext_3->prevSpec_0).read(vec<uint,2>(((_S33)).xy), uint(((_S33)).z))).xyz + ((kernelContext_3->prevEmissive_0).read(vec<uint,2>(((_S33)).xy), uint(((_S33)).z))).xyz);

#line 396
                }
                else
                {

#line 396
                    rad_1 = rad_0;

#line 396
                }

                *outRad_0 = rad_1;
                return true;
            }

#line 387
        }

#line 402
        float t_4 = t_3 * 1.5499999523162842f;

#line 378
        s_1 = s_1 + 1U;

#line 378
        t_3 = t_4;

#line 378
    }

#line 404
    return false;
}


#line 306
float opacityAtGi_0(uint instIdx_0, uint prim_0, float2 bary_0, KernelContext_0 thread* kernelContext_4)
{
    uint inst_0 = instIdx_0 * 16U;
    uint mi_0 = kernelContext_4->instances_0[inst_0 + 2U] * 32U;
    float op_0 = kernelContext_4->materials_0[mi_0 + 22U];
    uint tex_0 = uint(kernelContext_4->materials_0[mi_0 + 23U]);

#line 311
    bool _S37;
    if(tex_0 > 0U)
    {

#line 312
        _S37 = op_0 > 0.0f;

#line 312
    }
    else
    {

#line 312
        _S37 = false;

#line 312
    }

#line 312
    float op_1;

#line 312
    if(_S37)
    {
        uint tri_0 = kernelContext_4->instances_0[inst_0 + 1U] + 3U * prim_0;
        uint vo_0 = kernelContext_4->instances_0[inst_0];



        uint _S38 = 2U * (kernelContext_4->indices_0[tri_0] + vo_0);

#line 319
        float2 uv0_0 = float2(kernelContext_4->uvs_0[_S38], kernelContext_4->uvs_0[_S38 + 1U]);
        uint _S39 = 2U * (kernelContext_4->indices_0[tri_0 + 1U] + vo_0);
        uint _S40 = 2U * (kernelContext_4->indices_0[tri_0 + 2U] + vo_0);
        float2 uv_0 = uv0_0 + float2(bary_0.x)  * (float2(kernelContext_4->uvs_0[_S39], kernelContext_4->uvs_0[_S39 + 1U]) - uv0_0) + float2(bary_0.y)  * (float2(kernelContext_4->uvs_0[_S40], kernelContext_4->uvs_0[_S40 + 1U]) - uv0_0);

#line 322
        op_1 = op_0 * (((&kernelContext_4->texHeap_0->textures_0)->data_0[tex_0 - 1U]).sample((kernelContext_4->texHeap_0->linearSampler_0), (uv_0), level((1.0f)))).x;

#line 312
    }
    else
    {

#line 312
        op_1 = op_0;

#line 312
    }

#line 327
    return clamp(op_1, 0.0f, 1.0f);
}


#line 91
float3 envRadiance_0(float3 d_0, KernelContext_0 thread* kernelContext_5)
{
    uint w_3 = kernelContext_5->params_0[7U];
    uint h_3 = kernelContext_5->params_0[8U];

#line 99
    uint o_2 = 3U * (min(uint(acos(clamp(d_0.y, -1.0f, 1.0f)) / 3.1415927410125732f * float(h_3)), h_3 - 1U) * w_3 + min(uint((atan2(d_0.x, - d_0.z) * 0.15915493667125702f + 0.5f) * float(w_3)), w_3 - 1U));
    return float3(kernelContext_5->envPixels_0[o_2], kernelContext_5->envPixels_0[o_2 + 1U], kernelContext_5->envPixels_0[o_2 + 2U]);
}


#line 63
float3 vertexPos_0(uint v_2, KernelContext_0 thread* kernelContext_6)
{

#line 63
    uint _S41 = 3U * v_2;

#line 63
    return float3(kernelContext_6->positions_0[_S41], kernelContext_6->positions_0[_S41 + 1U], kernelContext_6->positions_0[_S41 + 2U]);
}


#line 111
float3 transformPoint_0(uint base_0, float3 p_0, KernelContext_0 thread* kernelContext_7)
{
    thread float3 r_3;

#line 113
    uint row_0 = 0U;
    for(;;)
    {

#line 114
        if(row_0 < 3U)
        {
        }
        else
        {

#line 114
            break;
        }
        uint o_3 = base_0 + 4U * row_0;
        r_3[row_0] = (as_type<float>((kernelContext_7->instances_0[o_3]))) * p_0.x + (as_type<float>((kernelContext_7->instances_0[o_3 + 1U]))) * p_0.y + (as_type<float>((kernelContext_7->instances_0[o_3 + 2U]))) * p_0.z + (as_type<float>((kernelContext_7->instances_0[o_3 + 3U])));

#line 114
        row_0 = row_0 + 1U;

#line 114
    }

#line 122
    return r_3;
}


#line 64
float3 vertexNormal_0(uint v_3, KernelContext_0 thread* kernelContext_8)
{

#line 64
    uint _S42 = 3U * v_3;

#line 64
    return float3(kernelContext_8->vnormals_0[_S42], kernelContext_8->vnormals_0[_S42 + 1U], kernelContext_8->vnormals_0[_S42 + 2U]);
}


#line 125
float3 transformNormal_0(uint base_1, float3 n_2, KernelContext_0 thread* kernelContext_9)
{
    float3 r0_0 = float3((as_type<float>((kernelContext_9->instances_0[base_1]))), (as_type<float>((kernelContext_9->instances_0[base_1 + 1U]))), (as_type<float>((kernelContext_9->instances_0[base_1 + 2U]))));
    float3 r1_0 = float3((as_type<float>((kernelContext_9->instances_0[base_1 + 4U]))), (as_type<float>((kernelContext_9->instances_0[base_1 + 5U]))), (as_type<float>((kernelContext_9->instances_0[base_1 + 6U]))));
    float3 r2_0 = float3((as_type<float>((kernelContext_9->instances_0[base_1 + 8U]))), (as_type<float>((kernelContext_9->instances_0[base_1 + 9U]))), (as_type<float>((kernelContext_9->instances_0[base_1 + 10U]))));
    float3 c0_0 = cross(r1_0, r2_0);

#line 130
    float s_2;
    if((dot(r0_0, c0_0)) < 0.0f)
    {

#line 131
        s_2 = -1.0f;

#line 131
    }
    else
    {

#line 131
        s_2 = 1.0f;

#line 131
    }
    return float3(s_2)  * float3(dot(c0_0, n_2), dot(cross(r2_0, r0_0), n_2), dot(cross(r0_0, r1_0), n_2));
}


#line 229
uint hashCell_0(float3 pos_0, float3 n_3, float3 camOrg_0, float baseCell_1, uint thread* sig_0)
{


    uint lod_0 = uint(clamp(floor(log2(max(length(pos_0 - camOrg_0) / max(baseCell_1 * 16.0f, 0.5f), 1.0f))), 0.0f, 6.0f));

    int3 _S43 = int3(floor(pos_0 / float3(max(baseCell_1 * exp2(float(lod_0)), 0.0010000000474974513f)) ));
    float3 an_0 = abs(n_3);
    float _S44 = an_0.x;

#line 237
    float _S45 = an_0.y;

#line 237
    bool _S46;

#line 237
    if(_S44 >= _S45)
    {

#line 237
        _S46 = _S44 >= (an_0.z);

#line 237
    }
    else
    {

#line 237
        _S46 = false;

#line 237
    }

#line 237
    uint nq_0;

#line 237
    if(_S46)
    {

#line 237
        if((n_3.x) >= 0.0f)
        {

#line 237
            nq_0 = 0U;

#line 237
        }
        else
        {

#line 237
            nq_0 = 1U;

#line 237
        }

#line 237
    }
    else
    {

#line 238
        if(_S45 >= (an_0.z))
        {

#line 238
            if((n_3.y) >= 0.0f)
            {

#line 238
                nq_0 = 2U;

#line 238
            }
            else
            {

#line 238
                nq_0 = 3U;

#line 238
            }

#line 238
        }
        else
        {

#line 239
            if((n_3.z) >= 0.0f)
            {

#line 239
                nq_0 = 4U;

#line 239
            }
            else
            {

#line 239
                nq_0 = 5U;

#line 239
            }

#line 238
        }

#line 237
    }


    uint _S47 = (as_type<uint>((_S43.x)));

#line 240
    uint _S48 = (as_type<uint>((_S43.y)));

#line 240
    uint _S49 = (as_type<uint>((_S43.z)));

#line 240
    uint h1_0 = pcgHash_0(((((_S47 * 73856093U) ^ (_S48 * 19349663U)) ^ (_S49 * 83492791U)) ^ (nq_0 * 2654435761U)) ^ (lod_0 * 40503U));



    *sig_0 = max(pcgHash_0(h1_0 ^ (_S47 * 2246822519U + _S48 * 3266489917U + _S49 * 668265263U + nq_0 * 374761393U + lod_0 * 97U)), 1U);
    return h1_0 & 262143U;
}

bool hashQuery_0(float3 pos_1, float3 n_4, float3 camOrg_1, float baseCell_2, float3 thread* outRad_1, KernelContext_0 thread* kernelContext_10)
{
    thread uint sig_1;
    uint _S50 = hashCell_0(pos_1, n_4, camOrg_1, baseCell_2, &sig_1);

#line 251
    uint probe_0 = 0U;
    for(;;)
    {

#line 252
        if(probe_0 < 4U)
        {
        }
        else
        {

#line 252
            break;
        }
        uint idx_0 = (_S50 + probe_0) & 262143U;
        uint device* _S51 = kernelContext_10->hashKeys_0+idx_0;

#line 255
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

#line 252
        probe_0 = probe_0 + 1U;

#line 252
    }

#line 273
    *outRad_1 = float3(0.0f) ;
    return false;
}


#line 78
uint recvMask_0(uint inst_1, KernelContext_0 thread* kernelContext_11)
{

#line 78
    return kernelContext_11->lights_0[kernelContext_11->params_0[5U] * 16U + 5888U + 2U * inst_1];
}


#line 80
float iesFactor_0(uint po_0, float3 d_1, KernelContext_0 thread* kernelContext_12)
{
    uint n_5 = kernelContext_12->lights_0[po_0];
    if(n_5 == 0U)
    {

#line 84
        return 1.0f;
    }

#line 85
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


#line 330 "shaders/aerion/gi_trace.slang"
float shadowTransmittanceGi_0(float3 o_4, float3 d_2, float tmax_0, KernelContext_0 thread* kernelContext_13)
{
    bool _S53 = kernelContext_13->params_0[9U] == 0U;

#line 332
    uint layer_0 = 0U;

#line 332
    float3 _S54 = o_4;

#line 332
    float _S55 = tmax_0;

#line 332
    float trans_0 = 1.0f;

    for(;;)
    {

#line 334
        if(layer_0 < 6U)
        {
        }
        else
        {

#line 334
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

#line 343
            bool _S56 = ((&q_0)->next());

#line 343
            if(_S56)
            {
            }
            else
            {

#line 343
                break;
            }

#line 343
        }
        uint _S57 = (_slang_committed_intersection_type_to_uint((&q_0)->get_committed_intersection_type()));

#line 344
        if(_S57 != 1U)
        {

#line 345
            return trans_0;
        }

#line 346
        if(_S53)
        {

#line 347
            return 0.0f;
        }

#line 348
        uint _S58 = ((&q_0)->get_committed_instance_id());

#line 348
        uint _S59 = ((&q_0)->get_committed_primitive_id());

#line 348
        float2 _S60 = ((&q_0)->get_committed_triangle_barycentric_coord());

#line 348
        float _S61 = opacityAtGi_0(_S58, _S59, _S60, kernelContext_13);
        float trans_1 = trans_0 * (1.0f - _S61);
        if(trans_1 < 0.0099999997764825821f)
        {

#line 351
            return 0.0f;
        }

#line 352
        float _S62 = ((&q_0)->get_committed_distance());

#line 352
        float adv_0 = _S62 + 9.9999997473787516e-05f;
        float3 _S63 = _S54 + d_2 * float3(adv_0) ;
        float _S64 = _S55 - adv_0;
        if(_S64 <= 0.0f)
        {

#line 356
            return trans_1;
        }

#line 334
        layer_0 = layer_0 + 1U;

#line 334
        _S54 = _S63;

#line 334
        _S55 = _S64;

#line 334
        trans_0 = trans_1;

#line 334
    }

#line 358
    return 0.0f;
}


#line 103
uint sampleAlias_0(float device* table_0, uint base_2, uint n_6, float u_1)
{
    float x_2 = u_1 * float(n_6);
    uint _S65 = min(uint(x_2), n_6 - 1U);

    uint _S66 = base_2 + 2U * _S65;

#line 108
    uint _S67;

#line 108
    if((x_2 - float(_S65)) < table_0[_S66])
    {

#line 108
        _S67 = _S65;

#line 108
    }
    else
    {

#line 108
        _S67 = (as_type<uint>((table_0[_S66 + 1U])));

#line 108
    }

#line 108
    return _S67;
}


#line 409
float3 shadeOpaqueHitIndirect_0(uint instIdx_1, float3 hitP_0, float3 nOut_0, float3 hitN_0, float3 hitAlb_0, float3 hitEm_0, float hitMetal_0, float3 cachedIndirect_0, bool includeEmission_0, uint seed_1, KernelContext_0 thread* kernelContext_14)
{

#line 421
    float3 _S68 = float3(0.0f) ;
    float3 shOrg_0 = hitP_0 + nOut_0 * float3(9.9999997473787516e-05f) ;

#line 422
    uint _S69 = recvMask_0(instIdx_1, kernelContext_14);



    uint _S70 = kernelContext_14->params_0[5U];

#line 426
    uint li_0 = 0U;

#line 426
    float3 directIrrOverPi_0 = _S68;
    for(;;)
    {

#line 427
        if(li_0 < _S70)
        {
        }
        else
        {

#line 427
            break;
        }
        uint o_5 = li_0 * 16U;
        uint kind_0 = kernelContext_14->lights_0[o_5];
        if(kind_0 == 3U)
        {

#line 432
            li_0 = li_0 + 1U;

#line 427
            continue;
        }

#line 433
        if((kernelContext_14->lights_0[o_5 + 14U] & _S69) == 0U)
        {

#line 434
            li_0 = li_0 + 1U;

#line 427
            continue;
        }

#line 435
        float3 col_0 = float3((as_type<float>((kernelContext_14->lights_0[o_5 + 1U]))), (as_type<float>((kernelContext_14->lights_0[o_5 + 2U]))), (as_type<float>((kernelContext_14->lights_0[o_5 + 3U])))) * float3((as_type<float>((kernelContext_14->lights_0[o_5 + 4U])))) ;
        float3 vec_0 = float3((as_type<float>((kernelContext_14->lights_0[o_5 + 5U]))), (as_type<float>((kernelContext_14->lights_0[o_5 + 6U]))), (as_type<float>((kernelContext_14->lights_0[o_5 + 7U]))));

#line 436
        float3 wi_0;

#line 436
        float3 liRad_0;

#line 436
        float dist_0;



        if(kind_0 == 1U)
        {

#line 440
            wi_0 = - normalize(vec_0);

#line 440
            dist_0 = 1.00000001504746622e+30f;

#line 440
            liRad_0 = col_0;

#line 440
        }
        else
        {

#line 448
            float3 toL_0 = vec_0 - hitP_0;
            float _S71 = max(dot(toL_0, toL_0), 9.99999997475242708e-07f);
            float dist_1 = sqrt(_S71);
            float3 wi_1 = toL_0 / float3(dist_1) ;
            float3 liRad_1 = col_0 / float3(_S71) ;
            uint _S72 = o_5 + 15U;

#line 453
            if(kernelContext_14->lights_0[_S72] != 0U)
            {

#line 453
                float _S73 = iesFactor_0(kernelContext_14->lights_0[_S72] - 1U, - wi_1, kernelContext_14);

#line 453
                wi_0 = liRad_1 * float3(_S73) ;

#line 453
            }
            else
            {

#line 453
                wi_0 = liRad_1;

#line 453
            }

            if(kind_0 == 2U)
            {

                float att_0 = saturate(dot(float3((as_type<float>((kernelContext_14->lights_0[o_5 + 8U]))), (as_type<float>((kernelContext_14->lights_0[o_5 + 9U]))), (as_type<float>((kernelContext_14->lights_0[o_5 + 10U])))), - wi_1) * (as_type<float>((kernelContext_14->lights_0[o_5 + 11U]))) + (as_type<float>((kernelContext_14->lights_0[o_5 + 12U]))));

#line 458
                liRad_0 = wi_0 * float3((att_0 * att_0)) ;

#line 455
            }
            else
            {

#line 455
                liRad_0 = wi_0;

#line 455
            }

#line 455
            wi_0 = wi_1;

#line 455
            dist_0 = dist_1;

#line 440
        }

#line 462
        float c_0 = dot(hitN_0, wi_0);

#line 462
        float3 directIrrOverPi_1;
        if(c_0 > 0.0f)
        {

#line 463
            float _S74 = shadowTransmittanceGi_0(shOrg_0, wi_0, dist_0 * 0.99900001287460327f, kernelContext_14);


            if(_S74 > 0.0f)
            {

#line 466
                directIrrOverPi_1 = directIrrOverPi_0 + liRad_0 * float3((c_0 * _S74 / 3.1415927410125732f)) ;

#line 466
            }
            else
            {

#line 466
                directIrrOverPi_1 = directIrrOverPi_0;

#line 466
            }

#line 463
        }
        else
        {

#line 463
            directIrrOverPi_1 = directIrrOverPi_0;

#line 463
        }

#line 463
        directIrrOverPi_0 = directIrrOverPi_1;

#line 427
        li_0 = li_0 + 1U;

#line 427
    }

#line 472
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

#line 496
            bool _S77;
            if(cosi_1 > 0.0f)
            {

#line 497
                _S77 = cosl_0 > 9.9999997473787516e-06f;

#line 497
            }
            else
            {

#line 497
                _S77 = false;

#line 497
            }

#line 497
            if(_S77)
            {

#line 497
                float _S78 = shadowTransmittanceGi_0(shOrg_0, wi_2, dist_2 * 0.99900001287460327f, kernelContext_14);


                if(_S78 > 0.0f)
                {

#line 500
                    directIrrOverPi_0 = directIrrOverPi_0 + le_0 * float3((area_0 * cosl_0 * cosi_1 * _S78 / (_S76 * _S75 * 3.1415927410125732f))) ;

#line 500
                }

#line 497
            }

#line 480
        }

#line 473
    }

#line 507
    float3 diffuseOut_0 = hitAlb_0 * float3((1.0f - hitMetal_0))  * (directIrrOverPi_0 + cachedIndirect_0);
    if(includeEmission_0)
    {

#line 508
        directIrrOverPi_0 = hitEm_0;

#line 508
    }
    else
    {

#line 508
        directIrrOverPi_0 = _S68;

#line 508
    }

#line 508
    return directIrrOverPi_0 + diffuseOut_0;
}

float3 shadeOpaqueHit_0(uint instIdx_2, float3 hitP_1, float3 nOut_1, float3 hitN_1, float3 hitAlb_1, float3 hitEm_1, float hitMetal_1, float3 camOrg_2, float baseCell_3, bool useHashCache_0, bool includeEmission_1, uint seed_2, KernelContext_0 thread* kernelContext_15)
{

#line 525
    thread float3 cachedIndirect_1 = float3(0.0f) ;
    if(useHashCache_0)
    {

#line 526
        bool _S79 = hashQuery_0(hitP_1, hitN_1, camOrg_2, baseCell_3, &cachedIndirect_1, kernelContext_15);

#line 526
    }

#line 526
    float3 _S80 = shadeOpaqueHitIndirect_0(instIdx_2, hitP_1, nOut_1, hitN_1, hitAlb_1, hitEm_1, hitMetal_1, cachedIndirect_1, includeEmission_1, seed_2, kernelContext_15);

    return _S80;
}


#line 535
float3 traceRtBounce_0(float3 origin_1, float3 dir_1, float3 camOrg_3, float baseCell_4, bool useHashCache_1, bool includeEmission_2, uint seed_3, KernelContext_0 thread* kernelContext_16)
{

#line 542
    bool hit_0;

    bool _S81 = kernelContext_16->params_0[9U] != 0U;



    float2 _S82 = float2(0.0f) ;

#line 548
    uint instIdx_3 = 0U;

#line 548
    uint prim_1 = 0U;

#line 548
    float2 bary_1 = _S82;

#line 548
    uint skip_0 = 0U;

#line 548
    float3 curO_0 = origin_1;

    for(;;)
    {

#line 550
        if(skip_0 < 6U)
        {
        }
        else
        {

#line 550
            hit_0 = false;

#line 550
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

#line 559
            bool _S83 = ((&q_1)->next());

#line 559
            if(_S83)
            {
            }
            else
            {

#line 559
                break;
            }

#line 559
        }
        uint _S84 = (_slang_committed_intersection_type_to_uint((&q_1)->get_committed_intersection_type()));

#line 560
        if(_S84 != 1U)
        {

#line 560
            hit_0 = false;
            break;
        }

#line 562
        uint instIdx_4 = ((&q_1)->get_committed_instance_id());
        uint prim_2 = ((&q_1)->get_committed_primitive_id());
        float2 bary_2 = ((&q_1)->get_committed_triangle_barycentric_coord());
        if(_S81)
        {

#line 565
            float _S85 = opacityAtGi_0(instIdx_4, prim_2, bary_2, kernelContext_16);


            if(_S85 < 0.05000000074505806f)
            {

#line 568
                hit_0 = true;

#line 568
            }
            else
            {

#line 568
                if(_S85 < 0.99000000953674316f)
                {

#line 568
                    hit_0 = (hash01_0(seed_3 + 311U + skip_0 * 37U)) > _S85;

#line 568
                }
                else
                {

#line 568
                    hit_0 = false;

#line 568
                }

#line 568
            }

#line 568
            if(hit_0)
            {
                float _S86 = ((&q_1)->get_committed_distance());

#line 570
                float3 curO_1 = curO_0 + dir_1 * float3((_S86 + 0.0010000000474974513f)) ;

#line 550
                uint _S87 = skip_0 + 1U;

#line 550
                instIdx_3 = instIdx_4;

#line 550
                prim_1 = prim_2;

#line 550
                bary_1 = bary_2;

#line 550
                skip_0 = _S87;

#line 550
                curO_0 = curO_1;

#line 550
                continue;
            }

#line 565
        }

#line 565
        hit_0 = true;

#line 565
        instIdx_3 = instIdx_4;

#line 565
        prim_1 = prim_2;

#line 565
        bary_1 = bary_2;

#line 575
        break;
    }

    if(!hit_0)
    {

#line 578
        bool hasEnv_0;

        if(kernelContext_16->params_0[7U] > 0U)
        {

#line 580
            hasEnv_0 = kernelContext_16->params_0[8U] > 0U;

#line 580
        }
        else
        {

#line 580
            hasEnv_0 = false;

#line 580
        }
        if(hasEnv_0)
        {

#line 581
            float3 _S88 = envRadiance_0(dir_1, kernelContext_16);

#line 581
            curO_0 = _S88;

#line 581
        }
        else
        {

#line 581
            float _S89 = pf_0(14U, kernelContext_16);

#line 581
            float _S90 = pf_0(15U, kernelContext_16);

#line 581
            float _S91 = pf_0(16U, kernelContext_16);

#line 581
            curO_0 = float3(_S89, _S90, _S91);

#line 581
        }

#line 581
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

#line 591
    float3 _S93 = vertexPos_0(i0_0, kernelContext_16);

#line 591
    float3 _S94 = transformPoint_0(_S92, _S93, kernelContext_16);

#line 591
    float3 _S95 = vertexPos_0(i1_0, kernelContext_16);

#line 591
    float3 _S96 = transformPoint_0(_S92, _S95, kernelContext_16);

#line 591
    float3 _S97 = vertexPos_0(i2_0, kernelContext_16);

#line 591
    float3 _S98 = transformPoint_0(_S92, _S97, kernelContext_16);


    float b1_0 = bary_1.x;
    float b2_0 = bary_1.y;
    float b0_0 = 1.0f - b1_0 - b2_0;

#line 596
    float3 _S99 = float3(b0_0) ;

#line 596
    float3 _S100 = float3(b1_0) ;

#line 596
    float3 _S101 = float3(b2_0) ;
    float3 hitP_2 = _S99 * _S94 + _S100 * _S96 + _S101 * _S98;

    float3 ng_0 = normalize(cross(_S96 - _S94, _S98 - _S94));
    bool outside_0 = (dot(ng_0, dir_1)) <= 0.0f;

#line 600
    float3 nOut_2;
    if(outside_0)
    {

#line 601
        nOut_2 = ng_0;

#line 601
    }
    else
    {

#line 601
        nOut_2 = - ng_0;

#line 601
    }

#line 601
    float3 _S102 = vertexNormal_0(i0_0, kernelContext_16);

    float3 _S103 = _S99 * _S102;

#line 603
    float3 _S104 = vertexNormal_0(i1_0, kernelContext_16);

#line 603
    float3 _S105 = _S103 + _S100 * _S104;

#line 603
    float3 _S106 = vertexNormal_0(i2_0, kernelContext_16);

#line 603
    float3 nsObj_0 = _S105 + _S101 * _S106;

#line 603
    float3 ns_0;
    if((dot(nsObj_0, nsObj_0)) > 9.999999960041972e-13f)
    {

#line 604
        float3 _S107 = transformNormal_0(_S92, nsObj_0, kernelContext_16);

        float3 ns_1 = normalize(_S107);
        if((dot(ns_1, ng_0)) < 0.0f)
        {

#line 607
            ns_0 = - ns_1;

#line 607
        }
        else
        {

#line 607
            ns_0 = ns_1;

#line 607
        }

#line 604
    }
    else
    {

#line 604
        ns_0 = ng_0;

#line 604
    }

#line 604
    float3 hitN_2;

#line 610
    if(outside_0)
    {

#line 610
        hitN_2 = ns_0;

#line 610
    }
    else
    {

#line 610
        hitN_2 = - ns_0;

#line 610
    }

    float3 hitAlb_2 = float3(kernelContext_16->materials_0[mi_1], kernelContext_16->materials_0[mi_1 + 1U], kernelContext_16->materials_0[mi_1 + 2U]);
    uint texBase_0 = uint(kernelContext_16->materials_0[mi_1 + 10U]);

#line 613
    float3 hitAlb_3;
    if(texBase_0 > 0U)
    {
        uint _S108 = 2U * i0_0;
        uint _S109 = 2U * i1_0;
        uint _S110 = 2U * i2_0;
        float2 uv_1 = float2(b0_0)  * float2(kernelContext_16->uvs_0[_S108], kernelContext_16->uvs_0[_S108 + 1U]) + float2(b1_0)  * float2(kernelContext_16->uvs_0[_S109], kernelContext_16->uvs_0[_S109 + 1U]) + float2(b2_0)  * float2(kernelContext_16->uvs_0[_S110], kernelContext_16->uvs_0[_S110 + 1U]);

#line 619
        hitAlb_3 = hitAlb_2 * (((&kernelContext_16->texHeap_0->textures_0)->data_0[texBase_0 - 1U]).sample((kernelContext_16->texHeap_0->linearSampler_0), (uv_1), level((2.0f)))).xyz;

#line 614
    }
    else
    {

#line 614
        hitAlb_3 = hitAlb_2;

#line 614
    }

#line 614
    float3 _S111 = shadeOpaqueHit_0(instIdx_3, hitP_2, nOut_2, hitN_2, hitAlb_3, float3(kernelContext_16->materials_0[mi_1 + 3U], kernelContext_16->materials_0[mi_1 + 4U], kernelContext_16->materials_0[mi_1 + 5U]), kernelContext_16->materials_0[mi_1 + 6U], camOrg_3, baseCell_4, useHashCache_1, includeEmission_2, seed_3, kernelContext_16);

#line 627
    return _S111;
}


#line 62
float lum_0(float3 c_1)
{

#line 62
    return dot(c_1, float3(0.2125999927520752f, 0.71520000696182251f, 0.072200000286102295f));
}


#line 813
float3 clampFirefly_0(float3 c_2, float maxRad_0)
{
    if(maxRad_0 <= 0.0f)
    {

#line 816
        return c_2;
    }

#line 817
    float l_0 = lum_0(c_2);

#line 817
    float3 _S112;
    if(l_0 > maxRad_0)
    {

#line 818
        _S112 = c_2 * float3((maxRad_0 / l_0)) ;

#line 818
    }
    else
    {

#line 818
        _S112 = c_2;

#line 818
    }

#line 818
    return _S112;
}


#line 277
void hashDeposit_0(float3 pos_2, float3 n_7, float3 camOrg_4, float baseCell_5, float3 rad_2, KernelContext_0 thread* kernelContext_17)
{

#line 277
    bool _S113;

    if(any(isnan(rad_2)))
    {

#line 279
        _S113 = true;

#line 279
    }
    else
    {

#line 279
        _S113 = any(isinf(rad_2));

#line 279
    }

#line 279
    if(_S113)
    {

#line 280
        return;
    }

#line 281
    thread uint sig_2;
    uint _S114 = hashCell_0(pos_2, n_7, camOrg_4, baseCell_5, &sig_2);

#line 282
    uint probe_1 = 0U;
    for(;;)
    {

#line 283
        if(probe_1 < 4U)
        {
        }
        else
        {

#line 283
            break;
        }
        uint idx_1 = (_S114 + probe_1) & 262143U;

        uint prev_0;
        {
        uint _metal_cas_comparand = 0U;
        atomic_compare_exchange_weak_explicit(((atomic_uint device*)(kernelContext_17->hashKeys_0+idx_1)), &_metal_cas_comparand, sig_2, memory_order_relaxed, memory_order_relaxed);
        prev_0 = _metal_cas_comparand;
        }

#line 288
        if(prev_0 == 0U)
        {

#line 288
            _S113 = true;

#line 288
        }
        else
        {

#line 288
            _S113 = prev_0 == sig_2;

#line 288
        }

#line 288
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

#line 292
            }

#line 301
            return;
        }

#line 283
        probe_1 = probe_1 + 1U;

#line 283
    }

#line 304
    return;
}


#line 832
float evalGtao_0(uint2 tid_0, float3 p_1, float3 n_8, float depth_0, uint w_4, uint h_4, float aspect_3, float tanHalf_2, float3 camOrg_5, float aoRadius_0, float aoStrength_0, uint seed_4, KernelContext_0 thread* kernelContext_18)
{

#line 844
    bool _S120;

    if(aoStrength_0 <= 9.9999997473787516e-05f)
    {

#line 846
        _S120 = true;

#line 846
    }
    else
    {

#line 846
        _S120 = aoRadius_0 <= 9.9999997473787516e-05f;

#line 846
    }

#line 846
    if(_S120)
    {

#line 847
        return 1.0f;
    }

#line 848
    float pxRadius_0 = clamp(aoRadius_0 * float(h_4) / max(2.0f * tanHalf_2 * depth_0, 9.9999997473787516e-05f), 1.5f, 28.0f);
    if(pxRadius_0 < 1.5f)
    {

#line 850
        return 1.0f;
    }
    float _S121 = 1.0f / (aoRadius_0 * aoRadius_0);
    float _S122 = hash01_0(seed_4 + 503U);
    float _S123 = 0.64999997615814209f + 0.34999999403953552f * hash01_0(seed_4 + 547U);

#line 854
    uint s_3 = 0U;

#line 854
    float occSum_0 = 0.0f;

#line 859
    for(;;)
    {

#line 859
        if(s_3 < 4U)
        {
        }
        else
        {

#line 859
            break;
        }
        float phi_1 = (float(s_3) + _S122) * 0.78539818525314331f;
        float2 _S124 = float2(cos(phi_1), sin(phi_1));

#line 862
        float maxOccPos_0 = 0.0f;

#line 862
        float maxOccNeg_0 = 0.0f;

#line 862
        uint k_2 = 0U;



        for(;;)
        {

#line 866
            if(k_2 < 3U)
            {
            }
            else
            {

#line 866
                break;
            }


            float2 _S125 = float2(tid_0);

#line 870
            float2 _S126 = _S124 * float2(max(pxRadius_0 * STEP_FRACS_0[k_2] * _S123, 1.0f)) ;

#line 870
            int2 _S127 = int2(round(_S125 + _S126));
            int _S128 = _S127.x;

#line 871
            if(_S128 >= int(0))
            {

#line 871
                _S120 = _S128 < int(w_4);

#line 871
            }
            else
            {

#line 871
                _S120 = false;

#line 871
            }

#line 871
            bool _S129;

#line 871
            if(_S120)
            {

#line 871
                _S129 = (_S127.y) >= int(0);

#line 871
            }
            else
            {

#line 871
                _S129 = false;

#line 871
            }

#line 871
            bool _S130;

#line 871
            if(_S129)
            {

#line 871
                _S130 = (_S127.y) < int(h_4);

#line 871
            }
            else
            {

#line 871
                _S130 = false;

#line 871
            }

#line 871
            bool _S131;

#line 871
            float maxOccPos_1;

#line 871
            if(_S130)
            {
                int3 _S132 = int3(_S127, int(0));

#line 873
                float qZ_0 = ((kernelContext_18->curGuide_0).read(vec<uint,2>(((_S132)).xy), uint(((_S132)).z))).w;
                if(qZ_0 > 9.9999997473787516e-06f)
                {
                    thread float3 qCamD_0;

#line 876
                    float3 _S133 = pixelRayDir_0(float2(float(_S128) + 0.5f, float(_S127.y) + 0.5f), w_4, h_4, tanHalf_2, aspect_3, &qCamD_0, kernelContext_18);


                    float3 d_3 = camOrg_5 + _S133 * float3((qZ_0 / max(- qCamD_0.z, 9.9999997473787516e-06f)))  - p_1;
                    float d2_0 = dot(d_3, d_3);
                    float falloff_0 = saturate(1.0f - d2_0 * _S121);
                    if(falloff_0 > 0.0f)
                    {

#line 882
                        _S131 = d2_0 > 9.99999993922529029e-09f;

#line 882
                    }
                    else
                    {

#line 882
                        _S131 = false;

#line 882
                    }

#line 882
                    if(_S131)
                    {

#line 882
                        maxOccPos_1 = max(maxOccPos_0, saturate(dot(d_3, n_8) * rsqrt(d2_0) - 0.05000000074505806f) * falloff_0);

#line 882
                    }
                    else
                    {

#line 882
                        maxOccPos_1 = maxOccPos_0;

#line 882
                    }

#line 874
                }
                else
                {

#line 874
                    maxOccPos_1 = maxOccPos_0;

#line 874
                }

#line 871
            }
            else
            {

#line 871
                maxOccPos_1 = maxOccPos_0;

#line 871
            }

#line 890
            int2 _S134 = int2(round(_S125 - _S126));
            int _S135 = _S134.x;

#line 891
            if(_S135 >= int(0))
            {

#line 891
                _S131 = _S135 < int(w_4);

#line 891
            }
            else
            {

#line 891
                _S131 = false;

#line 891
            }

#line 891
            bool _S136;

#line 891
            if(_S131)
            {

#line 891
                _S136 = (_S134.y) >= int(0);

#line 891
            }
            else
            {

#line 891
                _S136 = false;

#line 891
            }

#line 891
            bool _S137;

#line 891
            if(_S136)
            {

#line 891
                _S137 = (_S134.y) < int(h_4);

#line 891
            }
            else
            {

#line 891
                _S137 = false;

#line 891
            }

#line 891
            float maxOccNeg_1;

#line 891
            if(_S137)
            {
                int3 _S138 = int3(_S134, int(0));

#line 893
                float qZ_1 = ((kernelContext_18->curGuide_0).read(vec<uint,2>(((_S138)).xy), uint(((_S138)).z))).w;
                if(qZ_1 > 9.9999997473787516e-06f)
                {
                    thread float3 qCamD_1;

#line 896
                    float3 _S139 = pixelRayDir_0(float2(float(_S135) + 0.5f, float(_S134.y) + 0.5f), w_4, h_4, tanHalf_2, aspect_3, &qCamD_1, kernelContext_18);


                    float3 d_4 = camOrg_5 + _S139 * float3((qZ_1 / max(- qCamD_1.z, 9.9999997473787516e-06f)))  - p_1;
                    float d2_1 = dot(d_4, d_4);
                    float falloff_1 = saturate(1.0f - d2_1 * _S121);

#line 901
                    bool _S140;
                    if(falloff_1 > 0.0f)
                    {

#line 902
                        _S140 = d2_1 > 9.99999993922529029e-09f;

#line 902
                    }
                    else
                    {

#line 902
                        _S140 = false;

#line 902
                    }

#line 902
                    if(_S140)
                    {

#line 902
                        maxOccNeg_1 = max(maxOccNeg_0, saturate(dot(d_4, n_8) * rsqrt(d2_1) - 0.05000000074505806f) * falloff_1);

#line 902
                    }
                    else
                    {

#line 902
                        maxOccNeg_1 = maxOccNeg_0;

#line 902
                    }

#line 894
                }
                else
                {

#line 894
                    maxOccNeg_1 = maxOccNeg_0;

#line 894
                }

#line 891
            }
            else
            {

#line 891
                maxOccNeg_1 = maxOccNeg_0;

#line 891
            }

#line 866
            uint _S141 = k_2 + 1U;

#line 866
            maxOccPos_0 = maxOccPos_1;

#line 866
            maxOccNeg_0 = maxOccNeg_1;

#line 866
            k_2 = _S141;

#line 866
        }

#line 910
        float occSum_1 = occSum_0 + (maxOccPos_0 + maxOccNeg_0);

#line 859
        s_3 = s_3 + 1U;

#line 859
        occSum_0 = occSum_1;

#line 859
    }

#line 914
    return pow(saturate(1.0f - occSum_0 * 0.18999999761581421f), aoStrength_0);
}


#line 822
float3 gtaoMultiBounce_0(float ao_0, float3 albedo_0)
{



    float3 _S142 = float3(ao_0) ;

#line 827
    return max(_S142, ((_S142 * (float3(2.0404000282287598f)  * albedo_0 - float3(0.33239999413490295f) ) + (float3(-4.795100212097168f)  * albedo_0 + float3(0.64170002937316895f) )) * _S142 + (float3(2.7551999092102051f)  * albedo_0 + float3(0.69029998779296875f) )) * _S142);
}


#line 156
float3 sampleGgxHalf_0(float3 n_9, float alpha_0, float u1_2, float u2_2)
{
    thread float3 t_5;

#line 158
    thread float3 b_5;
    basis_0(n_9, &t_5, &b_5);

    float cosTheta_0 = sqrt(max((1.0f - u1_2) / max(1.0f + (alpha_0 * alpha_0 - 1.0f) * u1_2, 9.9999997473787516e-06f), 0.0f));
    float sinTheta_0 = sqrt(max(1.0f - cosTheta_0 * cosTheta_0, 0.0f));
    float phi_2 = 6.2831854820251465f * u2_2;
    return normalize(t_5 * float3((sinTheta_0 * cos(phi_2)))  + b_5 * float3((sinTheta_0 * sin(phi_2)))  + n_9 * float3(cosTheta_0) );
}

float3 sampleGgxReflection_0(float3 wo_0, float3 n_10, float alpha_1, float u1_3, float u2_3)
{

    return normalize(reflect(- wo_0, sampleGgxHalf_0(n_10, alpha_1, u1_3, u2_3)));
}


#line 184
float3 schlick_0(float3 f0_0, float c_3)
{
    float m_0 = 1.0f - c_3;
    float m2_0 = m_0 * m_0;
    return f0_0 + (float3(1.0f)  - f0_0) * float3((m2_0 * m2_0 * m_0)) ;
}


#line 634
float3 traceSpecularChain_0(float3 curOrg_0, float3 curDir_0, float3 thr_0, float3 camOrg_6, float baseCell_6, bool useHashCache_2, uint seed_5, KernelContext_0 thread* kernelContext_19)
{

#line 641
    bool cacheHit_0;

    if(kernelContext_19->params_0[7U] > 0U)
    {

#line 643
        cacheHit_0 = kernelContext_19->params_0[8U] > 0U;

#line 643
    }
    else
    {

#line 643
        cacheHit_0 = false;

#line 643
    }

#line 643
    float _S143 = pf_0(14U, kernelContext_19);

#line 643
    float _S144 = pf_0(15U, kernelContext_19);

#line 643
    float _S145 = pf_0(16U, kernelContext_19);
    float3 _S146 = float3(_S143, _S144, _S145);

    bool _S147 = kernelContext_19->params_0[9U] != 0U;

#line 646
    float3 bgInc_0 = curDir_0;

#line 646
    uint bounce_0 = 0U;

#line 646
    float3 _S148 = curOrg_0;

#line 646
    float3 _S149 = thr_0;
    for(;;)
    {

#line 647
        if(bounce_0 < 8U)
        {
        }
        else
        {

#line 647
            break;
        }
        thread RayDesc_0 ray_2;
        (&ray_2)->Origin_0 = _S148;
        (&ray_2)->Direction_0 = bgInc_0;
        (&ray_2)->TMin_0 = 0.0f;
        (&ray_2)->TMax_0 = 1.00000001504746622e+30f;
        thread raytracing::intersection_query<raytracing::triangle_data, raytracing::instancing> q_2;
        (&q_2)->reset({ (ray_2.Origin_0), (ray_2.Direction_0), (ray_2.TMin_0), (ray_2.TMax_0) }, (kernelContext_19->scene_0), (255U), _slang_ray_flags_to_intersection_params((1U)));
        for(;;)
        {

#line 656
            bool _S150 = ((&q_2)->next());

#line 656
            if(_S150)
            {
            }
            else
            {

#line 656
                break;
            }

#line 656
        }

        uint _S151 = (_slang_committed_intersection_type_to_uint((&q_2)->get_committed_intersection_type()));

#line 658
        if(_S151 != 1U)
        {

#line 659
            if(cacheHit_0)
            {

#line 659
                float3 _S152 = envRadiance_0(bgInc_0, kernelContext_19);

#line 659
                bgInc_0 = _S152;

#line 659
            }
            else
            {

#line 659
                bgInc_0 = _S146;

#line 659
            }

#line 659
            return _S149 * bgInc_0;
        }
        uint instIdx_5 = ((&q_2)->get_committed_instance_id());
        uint prim_3 = ((&q_2)->get_committed_primitive_id());
        float2 bary_3 = ((&q_2)->get_committed_triangle_barycentric_coord());

#line 663
        bool _S153;
        if(_S147)
        {

#line 664
            float _S154 = opacityAtGi_0(instIdx_5, prim_3, bary_3, kernelContext_19);


            if(_S154 < 0.05000000074505806f)
            {

#line 667
                _S153 = true;

#line 667
            }
            else
            {

#line 667
                if(_S154 < 0.99000000953674316f)
                {

#line 667
                    _S153 = (hash01_0(seed_5 + 401U + bounce_0 * 53U)) > _S154;

#line 667
                }
                else
                {

#line 667
                    _S153 = false;

#line 667
                }

#line 667
            }

#line 667
            if(_S153)
            {
                float _S155 = ((&q_2)->get_committed_distance());

#line 669
                _S148 = _S148 + bgInc_0 * float3((_S155 + 0.0010000000474974513f)) ;
                bounce_0 = bounce_0 + 1U;

#line 647
                continue;
            }

#line 664
        }

#line 673
        uint inst_3 = instIdx_5 * 16U;
        uint vo_2 = kernelContext_19->instances_0[inst_3];
        uint tri_2 = kernelContext_19->instances_0[inst_3 + 1U] + 3U * prim_3;
        uint mi_2 = kernelContext_19->instances_0[inst_3 + 2U] * 32U;

        uint i0_1 = kernelContext_19->indices_0[tri_2] + vo_2;
        uint i1_1 = kernelContext_19->indices_0[tri_2 + 1U] + vo_2;
        uint i2_1 = kernelContext_19->indices_0[tri_2 + 2U] + vo_2;
        uint _S156 = inst_3 + 4U;

#line 681
        float3 _S157 = vertexPos_0(i0_1, kernelContext_19);

#line 681
        float3 _S158 = transformPoint_0(_S156, _S157, kernelContext_19);

#line 681
        float3 _S159 = vertexPos_0(i1_1, kernelContext_19);

#line 681
        float3 _S160 = transformPoint_0(_S156, _S159, kernelContext_19);

#line 681
        float3 _S161 = vertexPos_0(i2_1, kernelContext_19);

#line 681
        float3 _S162 = transformPoint_0(_S156, _S161, kernelContext_19);


        float b1_1 = bary_3.x;
        float b2_1 = bary_3.y;
        float b0_1 = 1.0f - b1_1 - b2_1;

#line 686
        float3 _S163 = float3(b0_1) ;

#line 686
        float3 _S164 = float3(b1_1) ;

#line 686
        float3 _S165 = float3(b2_1) ;
        float3 hitP_3 = _S163 * _S158 + _S164 * _S160 + _S165 * _S162;

        float3 ng_1 = normalize(cross(_S160 - _S158, _S162 - _S158));
        bool outside_1 = (dot(ng_1, bgInc_0)) <= 0.0f;

#line 690
        float3 ngFace_0;
        if(outside_1)
        {

#line 691
            ngFace_0 = ng_1;

#line 691
        }
        else
        {

#line 691
            ngFace_0 = - ng_1;

#line 691
        }

#line 691
        float3 _S166 = vertexNormal_0(i0_1, kernelContext_19);

        float3 _S167 = _S163 * _S166;

#line 693
        float3 _S168 = vertexNormal_0(i1_1, kernelContext_19);

#line 693
        float3 _S169 = _S167 + _S164 * _S168;

#line 693
        float3 _S170 = vertexNormal_0(i2_1, kernelContext_19);

#line 693
        float3 nsObj_1 = _S169 + _S165 * _S170;

#line 693
        float3 ns_2;
        if((dot(nsObj_1, nsObj_1)) > 9.999999960041972e-13f)
        {

#line 694
            float3 _S171 = transformNormal_0(_S156, nsObj_1, kernelContext_19);

            float3 ns_3 = normalize(_S171);
            if((dot(ns_3, ng_1)) < 0.0f)
            {

#line 697
                ns_2 = - ns_3;

#line 697
            }
            else
            {

#line 697
                ns_2 = ns_3;

#line 697
            }

#line 694
        }
        else
        {

#line 694
            ns_2 = ng_1;

#line 694
        }

#line 694
        float3 nFace_0;

#line 700
        if(outside_1)
        {

#line 700
            nFace_0 = ns_2;

#line 700
        }
        else
        {

#line 700
            nFace_0 = - ns_2;

#line 700
        }

        float3 hitAlb_4 = float3(kernelContext_19->materials_0[mi_2], kernelContext_19->materials_0[mi_2 + 1U], kernelContext_19->materials_0[mi_2 + 2U]);
        uint texBase_1 = uint(kernelContext_19->materials_0[mi_2 + 10U]);

#line 703
        float3 hitAlb_5;
        if(texBase_1 > 0U)
        {
            uint _S172 = 2U * i0_1;
            uint _S173 = 2U * i1_1;
            uint _S174 = 2U * i2_1;
            float2 uv_2 = float2(b0_1)  * float2(kernelContext_19->uvs_0[_S172], kernelContext_19->uvs_0[_S172 + 1U]) + float2(b1_1)  * float2(kernelContext_19->uvs_0[_S173], kernelContext_19->uvs_0[_S173 + 1U]) + float2(b2_1)  * float2(kernelContext_19->uvs_0[_S174], kernelContext_19->uvs_0[_S174 + 1U]);

#line 709
            hitAlb_5 = hitAlb_4 * (((&kernelContext_19->texHeap_0->textures_0)->data_0[texBase_1 - 1U]).sample((kernelContext_19->texHeap_0->linearSampler_0), (uv_2), level((2.0f)))).xyz;

#line 704
        }
        else
        {

#line 704
            hitAlb_5 = hitAlb_4;

#line 704
        }

#line 714
        float3 hitEm_2 = float3(kernelContext_19->materials_0[mi_2 + 3U], kernelContext_19->materials_0[mi_2 + 4U], kernelContext_19->materials_0[mi_2 + 5U]);
        float hitMetal_2 = kernelContext_19->materials_0[mi_2 + 6U];
        float hitRough_0 = kernelContext_19->materials_0[mi_2 + 7U];
        float hitTrans_0 = kernelContext_19->materials_0[mi_2 + 8U];
        float _S175 = max(kernelContext_19->materials_0[mi_2 + 9U], 1.0010000467300415f);
        uint bSeed_0 = seed_5 + bounce_0 * 97U;


        if(hitTrans_0 > 0.0099999997764825821f)
        {

#line 722
            _S153 = (hash01_0(bSeed_0 + 19U)) < (hitTrans_0 * (1.0f - hitMetal_2));

#line 722
        }
        else
        {

#line 722
            _S153 = false;

#line 722
        }

#line 722
        bool _S176;

#line 722
        float3 hHit_0;

#line 722
        float3 hHit_1;

#line 722
        if(_S153)
        {

#line 722
            float eta_1;

            if(outside_1)
            {

#line 724
                eta_1 = _S175;

#line 724
            }
            else
            {

#line 724
                eta_1 = 1.0f / _S175;

#line 724
            }
            float3 woHit_0 = - bgInc_0;

            if(hitRough_0 > 0.019999999552965164f)
            {

#line 727
                hHit_0 = sampleGgxHalf_0(nFace_0, max(hitRough_0 * hitRough_0, 0.0010000000474974513f), hash01_0(bSeed_0 + 31U), hash01_0(bSeed_0 + 47U));

#line 727
            }
            else
            {

#line 727
                hHit_0 = nFace_0;

#line 727
            }

            if((dot(woHit_0, hHit_0)) <= 0.0f)
            {

#line 729
                hHit_1 = nFace_0;

#line 729
            }
            else
            {

#line 729
                hHit_1 = hHit_0;

#line 729
            }

            float _S177 = max(dot(woHit_0, hHit_1), 9.9999997473787516e-05f);
            float fHit_0 = fresnelDielectric_0(_S177, eta_1);
            float rHit_0 = 1.0f / eta_1;
            float _S178 = rHit_0 * rHit_0;

#line 734
            float kHit_0 = 1.0f - _S178 * (1.0f - _S177 * _S177);

            if(kHit_0 <= 0.0f)
            {

#line 736
                _S176 = true;

#line 736
            }
            else
            {

#line 736
                _S176 = (hash01_0(bSeed_0 + 67U)) < fHit_0;

#line 736
            }

#line 736
            float3 refl_0;

#line 736
            float3 _S179;

#line 736
            float3 _S180;

#line 736
            if(_S176)
            {
                float3 refl_1 = normalize(reflect(bgInc_0, hHit_1));
                if((dot(refl_1, ngFace_0)) <= 0.0f)
                {

#line 739
                    refl_0 = normalize(reflect(bgInc_0, ngFace_0));

#line 739
                }
                else
                {

#line 739
                    refl_0 = refl_1;

#line 739
                }

#line 739
                _S179 = hitP_3 + ngFace_0 * float3(0.0010000000474974513f) ;

#line 739
                _S180 = _S149;

#line 736
            }
            else
            {

#line 746
                float3 _S181 = - woHit_0 * float3(rHit_0) ;

#line 746
                float3 refr_0 = normalize(_S181 + float3((rHit_0 * _S177 - sqrt(kHit_0)))  * hHit_1);
                if((dot(refr_0, ngFace_0)) >= 0.0f)
                {
                    float _S182 = max(dot(woHit_0, ngFace_0), 9.9999997473787516e-05f);
                    float kG_0 = 1.0f - _S178 * (1.0f - _S182 * _S182);
                    if(kG_0 <= 0.0f)
                    {

                        float3 _S183 = hitP_3 + ngFace_0 * float3(0.0010000000474974513f) ;

#line 754
                        bgInc_0 = normalize(reflect(bgInc_0, ngFace_0));

#line 754
                        _S148 = _S183;
                        bounce_0 = bounce_0 + 1U;

#line 647
                        continue;
                    }

#line 647
                    refl_0 = normalize(_S181 + float3((rHit_0 * _S182 - sqrt(kG_0)))  * ngFace_0);

#line 747
                }
                else
                {

#line 747
                    refl_0 = refr_0;

#line 747
                }

#line 761
                float3 _S184 = _S149 * (hitAlb_5 * float3(_S178) );

#line 761
                _S179 = hitP_3 - ngFace_0 * float3(0.0010000000474974513f) ;

#line 761
                _S180 = _S184;

#line 736
            }

#line 736
            bgInc_0 = refl_0;

#line 736
            _S148 = _S179;

#line 736
            _S149 = _S180;

#line 763
            bounce_0 = bounce_0 + 1U;

#line 647
            continue;
        }

#line 767
        if(hitMetal_2 > 0.69999998807907104f)
        {

#line 767
            _S176 = hitRough_0 < 0.34999999403953552f;

#line 767
        }
        else
        {

#line 767
            _S176 = false;

#line 767
        }

#line 767
        bool _S185;

#line 767
        if(_S176)
        {

#line 767
            _S185 = bounce_0 < 7U;

#line 767
        }
        else
        {

#line 767
            _S185 = false;

#line 767
        }

#line 767
        if(_S185)
        {
            float3 woHit_1 = - bgInc_0;

            if(hitRough_0 > 0.019999999552965164f)
            {

#line 771
                hHit_0 = sampleGgxHalf_0(nFace_0, max(hitRough_0 * hitRough_0, 0.0010000000474974513f), hash01_0(bSeed_0 + 31U), hash01_0(bSeed_0 + 47U));

#line 771
            }
            else
            {

#line 771
                hHit_0 = nFace_0;

#line 771
            }

            float3 refl_2 = normalize(reflect(bgInc_0, hHit_0));
            if((dot(refl_2, ngFace_0)) <= 0.0f)
            {

#line 774
                hHit_1 = normalize(reflect(bgInc_0, ngFace_0));

#line 774
            }
            else
            {

#line 774
                hHit_1 = refl_2;

#line 774
            }

            float3 _S186 = _S149 * schlick_0(hitAlb_5, max(dot(woHit_1, hHit_0), 0.0f));

            float3 _S187 = hitP_3 + ngFace_0 * float3(0.0010000000474974513f) ;

#line 778
            bgInc_0 = hHit_1;

#line 778
            _S148 = _S187;

#line 778
            _S149 = _S186;
            bounce_0 = bounce_0 + 1U;

#line 647
            continue;
        }

#line 785
        float3 _S188 = float3(0.0f) ;

#line 785
        thread float3 cachedIndirect_2 = _S188;
        if(useHashCache_2)
        {

#line 786
            bool _S189 = hashQuery_0(hitP_3, nFace_0, camOrg_6, baseCell_6, &cachedIndirect_2, kernelContext_19);

#line 786
            cacheHit_0 = _S189;

#line 786
        }
        else
        {

#line 786
            cacheHit_0 = false;

#line 786
        }
        bool _S190 = !cacheHit_0;

#line 787
        if(_S190)
        {

#line 787
            cacheHit_0 = true;

#line 787
        }
        else
        {

#line 787
            if(useHashCache_2)
            {

#line 787
                cacheHit_0 = (hash01_0(bSeed_0 + 71U)) < 0.25f;

#line 787
            }
            else
            {

#line 787
                cacheHit_0 = false;

#line 787
            }

#line 787
        }

#line 787
        if(cacheHit_0)
        {

#line 787
            float3 _S191 = traceRtBounce_0(hitP_3 + ngFace_0 * float3(0.0010000000474974513f) , cosineHemisphere_0(hash01_0(bSeed_0 + 79U), hash01_0(bSeed_0 + 83U), nFace_0), camOrg_6, baseCell_6, useHashCache_2, false, bSeed_0 + 89U, kernelContext_19);

#line 787
            float _S192 = pf_0(54U, kernelContext_19);

#line 793
            if(_S192 > 0.0f)
            {
                float l_1 = lum_0(_S191);
                if(l_1 > _S192)
                {

#line 796
                    bgInc_0 = _S191 * float3((_S192 / l_1)) ;

#line 796
                }
                else
                {

#line 796
                    bgInc_0 = _S191;

#line 796
                }

#line 793
            }
            else
            {

#line 793
                bgInc_0 = _S191;

#line 793
            }

#line 799
            float3 _S193 = max(bgInc_0, _S188);
            if(useHashCache_2)
            {

#line 800
                hashDeposit_0(hitP_3, nFace_0, camOrg_6, baseCell_6, _S193, kernelContext_19);

#line 800
            }

            if(_S190)
            {

#line 803
                cachedIndirect_2 = _S193;

#line 802
            }

#line 787
        }

#line 787
        float3 _S194 = shadeOpaqueHitIndirect_0(instIdx_5, hitP_3, ngFace_0, nFace_0, hitAlb_5, hitEm_2, hitMetal_2, cachedIndirect_2, true, bSeed_0 + 13U, kernelContext_19);

#line 805
        return _S149 * _S194;
    }



    return float3(0.0f) ;
}


#line 919
[[kernel]] void gi_trace(uint3 tid_1 [[thread_position_in_grid]], uint device* params_1 [[buffer(13)]], texture2d<uint, access::sample> curIds_1 [[texture(1)]], texture2d<float, access::sample> curGuide_1 [[texture(0)]], float device* albedoDepth_1 [[buffer(12)]], float device* materials_1 [[buffer(5)]], texture2d<float, access::read_write> texIndirectOut_1 [[texture(6)]], texture2d<float, access::sample> prevDirect_1 [[texture(2)]], texture2d<float, access::sample> prevIndirect_1 [[texture(3)]], texture2d<float, access::sample> prevSpec_1 [[texture(4)]], texture2d<float, access::sample> prevEmissive_1 [[texture(5)]], metal::raytracing::acceleration_structure<metal::raytracing::instancing> scene_1 [[buffer(1)]], uint device* instances_1 [[buffer(4)]], uint device* indices_1 [[buffer(3)]], float device* uvs_1 [[buffer(10)]], TexHeap_default_0 constant* texHeap_1 [[buffer(0)]], float device* envPixels_1 [[buffer(9)]], float device* positions_1 [[buffer(2)]], float device* vnormals_1 [[buffer(11)]], uint device* hashKeys_1 [[buffer(14)]], float device* hashRadiance_1 [[buffer(16)]], uint device* lights_1 [[buffer(6)]], float device* emitCdf_1 [[buffer(8)]], float device* emitters_1 [[buffer(7)]], uint device* hashAccum_1 [[buffer(15)]], texture2d<float, access::read_write> texSpecOut_1 [[texture(7)]], float device* beautyOut_1 [[buffer(17)]], float device* lightingOut_1 [[buffer(18)]])
{

#line 919
    thread KernelContext_0 kernelContext_20;

#line 919
    (&kernelContext_20)->params_0 = params_1;

#line 919
    (&kernelContext_20)->curIds_0 = curIds_1;

#line 919
    (&kernelContext_20)->curGuide_0 = curGuide_1;

#line 919
    (&kernelContext_20)->albedoDepth_0 = albedoDepth_1;

#line 919
    (&kernelContext_20)->materials_0 = materials_1;

#line 919
    (&kernelContext_20)->texIndirectOut_0 = texIndirectOut_1;

#line 919
    (&kernelContext_20)->prevDirect_0 = prevDirect_1;

#line 919
    (&kernelContext_20)->prevIndirect_0 = prevIndirect_1;

#line 919
    (&kernelContext_20)->prevSpec_0 = prevSpec_1;

#line 919
    (&kernelContext_20)->prevEmissive_0 = prevEmissive_1;

#line 919
    (&kernelContext_20)->scene_0 = scene_1;

#line 919
    (&kernelContext_20)->instances_0 = instances_1;

#line 919
    (&kernelContext_20)->indices_0 = indices_1;

#line 919
    (&kernelContext_20)->uvs_0 = uvs_1;

#line 919
    (&kernelContext_20)->texHeap_0 = texHeap_1;

#line 919
    (&kernelContext_20)->envPixels_0 = envPixels_1;

#line 919
    (&kernelContext_20)->positions_0 = positions_1;

#line 919
    (&kernelContext_20)->vnormals_0 = vnormals_1;

#line 919
    (&kernelContext_20)->hashKeys_0 = hashKeys_1;

#line 919
    (&kernelContext_20)->hashRadiance_0 = hashRadiance_1;

#line 919
    (&kernelContext_20)->lights_0 = lights_1;

#line 919
    (&kernelContext_20)->emitCdf_0 = emitCdf_1;

#line 919
    (&kernelContext_20)->emitters_0 = emitters_1;

#line 919
    (&kernelContext_20)->hashAccum_0 = hashAccum_1;

#line 919
    (&kernelContext_20)->texSpecOut_0 = texSpecOut_1;

#line 919
    (&kernelContext_20)->beautyOut_0 = beautyOut_1;

#line 919
    (&kernelContext_20)->lightingOut_0 = lightingOut_1;

    uint w_5 = params_1[0U];
    uint h_5 = params_1[1U];
    uint _S195 = tid_1.x;

#line 923
    bool useSS_0;

#line 923
    if(_S195 >= w_5)
    {

#line 923
        useSS_0 = true;

#line 923
    }
    else
    {

#line 923
        useSS_0 = (tid_1.y) >= h_5;

#line 923
    }

#line 923
    if(useSS_0)
    {

#line 924
        return;
    }
    uint2 _S196 = tid_1.xy;

#line 926
    int2 _S197 = int2(_S196);
    int3 _S198 = int3(_S197, int(0));

#line 927
    uint2 hid_0 = (((&kernelContext_20)->curIds_0).read(vec<uint,2>(((_S198)).xy), uint(((_S198)).z)).xy);
    uint _S199 = hid_0.x;

#line 928
    if(_S199 == 0U)
    {

#line 929
        return;
    }
    uint _S200 = tid_1.y;

#line 931
    uint pixel_0 = _S200 * w_5 + _S195;
    float4 guide_0 = (((&kernelContext_20)->curGuide_0).read(vec<uint,2>(((_S198)).xy), uint(((_S198)).z)));


    uint _S201 = 4U * pixel_0;

#line 935
    float depth_1 = (&kernelContext_20)->albedoDepth_0[_S201 + 3U];
    if(depth_1 <= 9.9999997473787516e-06f)
    {

#line 937
        return;
    }
    uint _S202 = max((&kernelContext_20)->params_0[48U], 1U);
    uint _S203 = max((&kernelContext_20)->params_0[49U], 1U);

#line 940
    float _S204 = pf_0(2U, &kernelContext_20);

    float aspect_4 = float(_S202) / float(_S203);

#line 942
    float _S205 = pf_0(50U, &kernelContext_20);

#line 942
    float _S206 = pf_0(51U, &kernelContext_20);

    if(_S202 == w_5)
    {

#line 944
        useSS_0 = _S203 == h_5;

#line 944
    }
    else
    {

#line 944
        useSS_0 = false;

#line 944
    }

#line 944
    uint2 vbufCoord_0;
    if(useSS_0)
    {

#line 945
        vbufCoord_0 = _S196;

#line 945
    }
    else
    {

#line 947
        uint _S207 = (_S195 * 2U + 1U) * _S202 / (2U * w_5);

#line 947
        uint _S208 = min(_S207, _S202 - 1U);
        uint _S209 = (_S200 * 2U + 1U) * _S203 / (2U * h_5);

#line 948
        vbufCoord_0 = uint2(_S208, min(_S209, _S203 - 1U));

#line 945
    }



    float2 pxRay_0 = float2(float(vbufCoord_0.x) + 0.5f - _S205, float(vbufCoord_0.y) + 0.5f - _S206);

#line 949
    float _S210 = pf_0(24U, &kernelContext_20);

#line 949
    float _S211 = pf_0(28U, &kernelContext_20);

#line 949
    float _S212 = pf_0(32U, &kernelContext_20);
    float3 camOrg_7 = float3(_S210, _S211, _S212);
    thread float3 camDir_1;

#line 951
    float3 _S213 = pixelRayDir_0(pxRay_0, _S202, _S203, _S204, aspect_4, &camDir_1, &kernelContext_20);


    float3 p_2 = camOrg_7 + _S213 * float3((depth_1 / max(- camDir_1.z, 9.9999997473787516e-05f))) ;
    float3 wo_1 = - _S213;
    float3 n_11 = normalize(guide_0.xyz);

#line 956
    float3 n_12;
    if((dot(wo_1, n_11)) < 0.0f)
    {

#line 957
        n_12 = - n_11;

#line 957
    }
    else
    {

#line 957
        n_12 = n_11;

#line 957
    }


    float3 albedo_1 = float3((&kernelContext_20)->albedoDepth_0[_S201], (&kernelContext_20)->albedoDepth_0[_S201 + 1U], (&kernelContext_20)->albedoDepth_0[_S201 + 2U]);

    uint mi_3 = (hid_0.y - 1U) * 32U;
    float metallic_0 = (&kernelContext_20)->materials_0[mi_3 + 6U];
    float rough_0 = (&kernelContext_20)->materials_0[mi_3 + 7U];
    float transmission_0 = (&kernelContext_20)->materials_0[mi_3 + 8U];
    float _S214 = max((&kernelContext_20)->materials_0[mi_3 + 9U], 1.0010000467300415f);
    float coat_0 = (&kernelContext_20)->materials_0[mi_3 + 15U];
    float volDensity_0 = (&kernelContext_20)->materials_0[mi_3 + 31U];
    float4 _S215 = (((&kernelContext_20)->texIndirectOut_0).read(vec<uint,2>(((_S197)).xy)));
    float giW_0 = _S215.w;

    uint giFlags_0 = (&kernelContext_20)->params_0[52U];
    if((giFlags_0 & 1U) != 0U)
    {

#line 973
        useSS_0 = (&kernelContext_20)->params_0[55U] != 0U;

#line 973
    }
    else
    {

#line 973
        useSS_0 = false;

#line 973
    }
    bool useSpec_0 = (giFlags_0 & 2U) != 0U;
    bool useCache_0 = (giFlags_0 & 4U) != 0U;
    bool useAo_0 = (giFlags_0 & 8U) != 0U;

#line 976
    float _S216 = pf_0(53U, &kernelContext_20);
    float _S217 = max(_S216, 0.019999999552965164f);

#line 977
    float _S218 = pf_0(54U, &kernelContext_20);

#line 977
    float _S219 = pf_0(56U, &kernelContext_20);

    float _S220 = max(_S219, 0.05000000074505806f);

#line 979
    float _S221 = pf_0(57U, &kernelContext_20);
    float aoStrength_1 = clamp(_S221, 0.0f, 2.0f);

    uint seed_6 = ((pixel_0 * 747796405U) ^ ((&kernelContext_20)->params_0[4U] * 2654435761U)) ^ 1337U;
    float3 giOrigin_0 = p_2 + n_12 * float3(max(_S217 * 0.05000000074505806f, 0.0020000000949949026f)) ;

    float _S222 = max(dot(wo_1, n_12), 9.9999997473787516e-05f);
    float fSel_0 = fresnelDielectric_0(_S222, _S214);
    float _S223 = 1.0f - metallic_0;

#line 987
    float kD_0 = _S223 * (1.0f - transmission_0) * (1.0f - fSel_0);



    float3 _S224 = float3(0.0f) ;
    bool _S225 = kD_0 > 0.0010000000474974513f;

#line 992
    bool ssrHit_0;

#line 992
    if(_S225)
    {

#line 992
        ssrHit_0 = giW_0 > 0.0010000000474974513f;

#line 992
    }
    else
    {

#line 992
        ssrHit_0 = false;

#line 992
    }

#line 992
    if(ssrHit_0)
    {

#line 992
        ssrHit_0 = volDensity_0 <= 0.0f;

#line 992
    }
    else
    {

#line 992
        ssrHit_0 = false;

#line 992
    }

#line 992
    float3 indirectDiffuse_0;

#line 992
    if(ssrHit_0)
    {


        float3 wiDiff_0 = cosineHemisphere_0(hash01_0(seed_6 + 1U), hash01_0(seed_6 + 7U), n_12);

        thread float3 incomingDiff_0 = _S224;

        if(useSS_0)
        {

#line 1000
            bool _S226 = screenSpaceTrace_0(giOrigin_0, wiDiff_0, float(w_5), float(h_5), aspect_4, _S204, _S217, false, hash01_0(seed_6 + 3U), &incomingDiff_0, &kernelContext_20);

#line 1000
            ssrHit_0 = _S226;

#line 1000
        }
        else
        {

#line 1000
            ssrHit_0 = false;

#line 1000
        }

#line 1005
        if(!ssrHit_0)
        {

#line 1005
            float3 _S227 = traceRtBounce_0(giOrigin_0, wiDiff_0, camOrg_7, _S217, useCache_0, false, seed_6 + 17U, &kernelContext_20);

            incomingDiff_0 = _S227;

#line 1005
        }



        incomingDiff_0 = clampFirefly_0(max(incomingDiff_0, _S224), _S218);



        if(useCache_0)
        {

#line 1013
            hashDeposit_0(p_2, n_12, camOrg_7, _S217, incomingDiff_0, &kernelContext_20);

#line 1013
        }

#line 1013
        indirectDiffuse_0 = float3(kD_0)  * albedo_1 * incomingDiff_0;

#line 992
    }
    else
    {

#line 992
        indirectDiffuse_0 = _S224;

#line 992
    }

#line 1018
    float sssMat_0 = (&kernelContext_20)->materials_0[mi_3 + 24U];

    if(sssMat_0 > 0.0010000000474974513f)
    {

#line 1020
        ssrHit_0 = _S225;

#line 1020
    }
    else
    {

#line 1020
        ssrHit_0 = false;

#line 1020
    }

#line 1020
    if(ssrHit_0)
    {

#line 1020
        ssrHit_0 = giW_0 > 0.0010000000474974513f;

#line 1020
    }
    else
    {

#line 1020
        ssrHit_0 = false;

#line 1020
    }

#line 1020
    if(ssrHit_0)
    {

#line 1020
        ssrHit_0 = volDensity_0 <= 0.0f;

#line 1020
    }
    else
    {

#line 1020
        ssrHit_0 = false;

#line 1020
    }

#line 1020
    float3 hT_0;

#line 1020
    float3 addedSpec_0;

#line 1020
    float3 indirectDiffuse_1;

#line 1020
    float gtao_0;

#line 1020
    if(ssrHit_0)
    {

        float3 _S228 = float3(0.0010000000474974513f) ;

#line 1023
        float3 aSss_0 = clamp(albedo_1, _S228, float3(0.99900001287460327f) );

        float3 sssDiffLen_0 = float3((&kernelContext_20)->materials_0[mi_3 + 25U], (&kernelContext_20)->materials_0[mi_3 + 26U], (&kernelContext_20)->materials_0[mi_3 + 27U]) * rsqrt(max(float3(1.0f)  - (float3(1.0f)  - exp(aSss_0 * (float3(-5.094059944152832f)  + aSss_0 * (float3(2.6118800640106201f)  - aSss_0 * float3(4.3180499076843262f) )))), float3(0.014999999664723873f) )) * float3(1.1499999761581421f) ;
        float _S229 = max(sssDiffLen_0.x, max(sssDiffLen_0.y, sssDiffLen_0.z));
        if(_S229 > 9.9999997473787516e-05f)
        {
            uint targetInst_0 = _S199 - 1U;

#line 1029
            uint _S230 = recvMask_0(targetInst_0, &kernelContext_20);

            uint _S231 = (&kernelContext_20)->params_0[5U];

#line 1031
            uint li_1 = 0U;
            for(;;)
            {

#line 1032
                if(li_1 < _S231)
                {
                }
                else
                {

#line 1032
                    break;
                }
                uint o_6 = li_1 * 16U;
                uint kind_1 = (&kernelContext_20)->lights_0[o_6];
                if(kind_1 == 3U)
                {

#line 1036
                    ssrHit_0 = true;

#line 1036
                }
                else
                {

#line 1036
                    ssrHit_0 = ((&kernelContext_20)->lights_0[o_6 + 14U] & _S230) == 0U;

#line 1036
                }

#line 1036
                if(ssrHit_0)
                {

#line 1036
                    indirectDiffuse_1 = indirectDiffuse_0;
                    li_1 = li_1 + 1U;

#line 1037
                    indirectDiffuse_0 = indirectDiffuse_1;

#line 1032
                    continue;
                }

#line 1038
                float3 col_1 = float3((as_type<float>(((&kernelContext_20)->lights_0[o_6 + 1U]))), (as_type<float>(((&kernelContext_20)->lights_0[o_6 + 2U]))), (as_type<float>(((&kernelContext_20)->lights_0[o_6 + 3U])))) * float3((as_type<float>(((&kernelContext_20)->lights_0[o_6 + 4U])))) ;
                float3 vec_1 = float3((as_type<float>(((&kernelContext_20)->lights_0[o_6 + 5U]))), (as_type<float>(((&kernelContext_20)->lights_0[o_6 + 6U]))), (as_type<float>(((&kernelContext_20)->lights_0[o_6 + 7U]))));



                if(kind_1 == 1U)
                {

#line 1043
                    hT_0 = - normalize(vec_1);

#line 1043
                    gtao_0 = 1.00000001504746622e+30f;

#line 1043
                    addedSpec_0 = col_1;

#line 1043
                }
                else
                {

#line 1051
                    float3 toL_2 = vec_1 - p_2;
                    float d2_2 = dot(toL_2, toL_2);
                    float dist_3 = sqrt(d2_2);
                    float3 wi_3 = toL_2 / float3(max(dist_3, 9.9999997473787516e-06f)) ;
                    float3 liRad_2 = col_1 / float3(max(d2_2, 9.9999997473787516e-05f)) ;
                    if(kind_1 == 2U)
                    {

                        float att_1 = saturate(dot(float3((as_type<float>(((&kernelContext_20)->lights_0[o_6 + 8U]))), (as_type<float>(((&kernelContext_20)->lights_0[o_6 + 9U]))), (as_type<float>(((&kernelContext_20)->lights_0[o_6 + 10U])))), - wi_3) * (as_type<float>(((&kernelContext_20)->lights_0[o_6 + 11U]))) + (as_type<float>(((&kernelContext_20)->lights_0[o_6 + 12U]))));

#line 1059
                        hT_0 = liRad_2 * float3((att_1 * att_1)) ;

#line 1056
                    }
                    else
                    {

#line 1056
                        hT_0 = liRad_2;

#line 1056
                    }

#line 1042
                    float3 _S232 = hT_0;

#line 1042
                    hT_0 = wi_3;

#line 1042
                    gtao_0 = dist_3;

#line 1042
                    addedSpec_0 = _S232;
                }

#line 1063
                if((dot(n_12, hT_0)) < 0.05000000074505806f)
                {

                    thread RayDesc_0 sr_0;
                    (&sr_0)->Origin_0 = p_2 - n_12 * float3(0.0040000001899898052f) ;
                    (&sr_0)->Direction_0 = hT_0;
                    (&sr_0)->TMin_0 = 0.0f;
                    (&sr_0)->TMax_0 = _S229 * 3.0f;
                    thread raytracing::intersection_query<raytracing::triangle_data, raytracing::instancing> sq_0;
                    (&sq_0)->reset({ (sr_0.Origin_0), (sr_0.Direction_0), (sr_0.TMin_0), (sr_0.TMax_0) }, ((&kernelContext_20)->scene_0), (255U), _slang_ray_flags_to_intersection_params((1U)));
                    for(;;)
                    {

#line 1073
                        bool _S233 = ((&sq_0)->next());

#line 1073
                        if(_S233)
                        {
                        }
                        else
                        {

#line 1073
                            break;
                        }

#line 1073
                    }
                    uint _S234 = (_slang_committed_intersection_type_to_uint((&sq_0)->get_committed_intersection_type()));

#line 1074
                    bool _S235;

#line 1074
                    if(_S234 == 1U)
                    {

#line 1074
                        uint _S236 = ((&sq_0)->get_committed_instance_id());

#line 1074
                        _S235 = _S236 == targetInst_0;

#line 1074
                    }
                    else
                    {

#line 1074
                        _S235 = false;

#line 1074
                    }

#line 1074
                    if(_S235)
                    {
                        float thick_0 = ((&sq_0)->get_committed_distance());
                        if(thick_0 > 0.0040000001899898052f)
                        {
                            uint ei_0 = targetInst_0 * 16U;
                            uint _S237 = (&kernelContext_20)->instances_0[ei_0 + 1U];

#line 1080
                            uint _S238 = ((&sq_0)->get_committed_primitive_id());

#line 1080
                            uint etri_0 = _S237 + 3U * _S238;
                            uint evo_0 = (&kernelContext_20)->instances_0[ei_0];
                            uint _S239 = ei_0 + 4U;

#line 1082
                            float3 _S240 = vertexPos_0((&kernelContext_20)->indices_0[etri_0] + evo_0, &kernelContext_20);

#line 1082
                            float3 _S241 = transformPoint_0(_S239, _S240, &kernelContext_20);

#line 1082
                            float3 _S242 = vertexPos_0((&kernelContext_20)->indices_0[etri_0 + 1U] + evo_0, &kernelContext_20);

#line 1082
                            float3 _S243 = transformPoint_0(_S239, _S242, &kernelContext_20);

#line 1082
                            float3 _S244 = vertexPos_0((&kernelContext_20)->indices_0[etri_0 + 2U] + evo_0, &kernelContext_20);

#line 1082
                            float3 _S245 = transformPoint_0(_S239, _S244, &kernelContext_20);


                            float3 nExit_0 = normalize(cross(_S243 - _S241, _S245 - _S241));
                            if((dot(hT_0, nExit_0)) > 0.0f)
                            {

#line 1086
                                float _S246 = shadowTransmittanceGi_0((&sr_0)->Origin_0 + hT_0 * float3(thick_0)  + nExit_0 * float3(0.0030000000260770321f) , hT_0, gtao_0 * 0.99900001287460327f, &kernelContext_20);



                                if(_S246 > 0.0f)
                                {

#line 1090
                                    indirectDiffuse_1 = indirectDiffuse_0 + float3(kD_0)  * albedo_1 / float3(3.1415927410125732f)  * float3(sssMat_0)  * exp(float3(- thick_0)  / max(sssDiffLen_0, _S228)) * float3(_S246)  * float3((0.30000001192092896f + 0.69999998807907104f * saturate(dot(nExit_0, hT_0))))  * addedSpec_0;

#line 1090
                                }
                                else
                                {

#line 1090
                                    indirectDiffuse_1 = indirectDiffuse_0;

#line 1090
                                }

#line 1086
                            }
                            else
                            {

#line 1086
                                indirectDiffuse_1 = indirectDiffuse_0;

#line 1086
                            }

#line 1077
                        }
                        else
                        {

#line 1077
                            indirectDiffuse_1 = indirectDiffuse_0;

#line 1077
                        }

#line 1074
                    }
                    else
                    {

#line 1074
                        indirectDiffuse_1 = indirectDiffuse_0;

#line 1074
                    }

#line 1063
                }
                else
                {

#line 1063
                    indirectDiffuse_1 = indirectDiffuse_0;

#line 1063
                }

#line 1032
                li_1 = li_1 + 1U;

#line 1032
                indirectDiffuse_0 = indirectDiffuse_1;

#line 1032
            }

#line 1032
            indirectDiffuse_1 = indirectDiffuse_0;

#line 1027
        }
        else
        {

#line 1027
            indirectDiffuse_1 = indirectDiffuse_0;

#line 1027
        }

#line 1020
    }
    else
    {

#line 1020
        indirectDiffuse_1 = indirectDiffuse_0;

#line 1020
    }

#line 1103
    float effAoStrength_0 = aoStrength_1 * (1.0f - 0.55000001192092896f * clamp(sssMat_0, 0.0f, 1.0f));
    if(useAo_0)
    {

#line 1104
        ssrHit_0 = effAoStrength_0 > 0.0010000000474974513f;

#line 1104
    }
    else
    {

#line 1104
        ssrHit_0 = false;

#line 1104
    }

#line 1104
    if(ssrHit_0)
    {

#line 1104
        ssrHit_0 = giW_0 > 0.0010000000474974513f;

#line 1104
    }
    else
    {

#line 1104
        ssrHit_0 = false;

#line 1104
    }

#line 1104
    if(ssrHit_0)
    {

#line 1104
        ssrHit_0 = volDensity_0 <= 0.0f;

#line 1104
    }
    else
    {

#line 1104
        ssrHit_0 = false;

#line 1104
    }
    if(ssrHit_0)
    {

#line 1105
        float _S247 = evalGtao_0(_S196, p_2, n_12, depth_1, w_5, h_5, aspect_4, _S204, camOrg_7, _S220, effAoStrength_0, seed_6, &kernelContext_20);

#line 1105
        gtao_0 = _S247;

#line 1105
    }
    else
    {

#line 1105
        gtao_0 = 1.0f;

#line 1105
    }

    bool _S248 = gtao_0 < 0.99900001287460327f;

#line 1107
    if(_S248)
    {

#line 1107
        indirectDiffuse_1 = indirectDiffuse_1 * gtaoMultiBounce_0(gtao_0, albedo_1);

#line 1107
    }

#line 1107
    float3 _S249 = float3(giW_0) ;



    float3 finalInd_0 = _S215.xyz + _S249 * indirectDiffuse_1;
    (&kernelContext_20)->texIndirectOut_0.write(float4(finalInd_0, 0.0f),_S196);



    float coatRough_0 = (&kernelContext_20)->materials_0[mi_3 + 16U];

#line 1116
    float effRough_0;
    if(coat_0 > 0.34999999403953552f)
    {

#line 1117
        effRough_0 = min(rough_0, coatRough_0);

#line 1117
    }
    else
    {

#line 1117
        effRough_0 = rough_0;

#line 1117
    }
    float _S250 = max(effRough_0 * effRough_0, 0.0010000000474974513f);
    if(useSpec_0)
    {

#line 1119
        if(rough_0 < 0.44999998807907104f)
        {

#line 1119
            ssrHit_0 = true;

#line 1119
        }
        else
        {

#line 1119
            ssrHit_0 = metallic_0 > 0.25f;

#line 1119
        }

#line 1119
        if(ssrHit_0)
        {

#line 1119
            ssrHit_0 = true;

#line 1119
        }
        else
        {

#line 1119
            ssrHit_0 = coat_0 > 0.10000000149011612f;

#line 1119
        }

#line 1119
        if(ssrHit_0)
        {

#line 1119
            ssrHit_0 = true;

#line 1119
        }
        else
        {

#line 1119
            ssrHit_0 = transmission_0 > 0.0099999997764825821f;

#line 1119
        }

#line 1119
    }
    else
    {

#line 1119
        ssrHit_0 = false;

#line 1119
    }

#line 1119
    if(ssrHit_0)
    {

        if(effRough_0 < 0.02500000037252903f)
        {

#line 1122
            hT_0 = normalize(reflect(- wo_1, n_12));

#line 1122
        }
        else
        {

#line 1122
            hT_0 = sampleGgxReflection_0(wo_1, n_12, _S250, hash01_0(seed_6 + 41U), hash01_0(seed_6 + 73U));

#line 1122
        }

        if((dot(hT_0, n_12)) > 0.0f)
        {
            thread float3 specRad_0 = _S224;

            if(useSS_0)
            {

#line 1128
                useSS_0 = transmission_0 < 0.05000000074505806f;

#line 1128
            }
            else
            {

#line 1128
                useSS_0 = false;

#line 1128
            }

#line 1128
            if(useSS_0)
            {

#line 1128
                bool _S251 = screenSpaceTrace_0(giOrigin_0, hT_0, float(w_5), float(h_5), aspect_4, _S204, _S217, true, hash01_0(seed_6 + 59U), &specRad_0, &kernelContext_20);

#line 1128
                ssrHit_0 = _S251;

#line 1128
            }
            else
            {

#line 1128
                ssrHit_0 = false;

#line 1128
            }

#line 1133
            if(!ssrHit_0)
            {

#line 1133
                float3 _S252 = traceSpecularChain_0(giOrigin_0, hT_0, float3(1.0f) , camOrg_7, _S217, useCache_0, seed_6 + 89U, &kernelContext_20);

                specRad_0 = _S252;

#line 1133
            }

#line 1138
            specRad_0 = clampFirefly_0(max(specRad_0, _S224), _S218);


            float3 F_0 = clamp(mix(float3(fSel_0) , schlick_0(albedo_1, _S222), float3(metallic_0) ) * float3((1.0f - rough_0 * 0.44999998807907104f))  + float3((coat_0 * fresnelDielectric_0(_S222, 1.5f) * (1.0f - coatRough_0 * 0.44999998807907104f))) , _S224, float3(1.0f) );

#line 1141
            float specAo_0;


            if(_S248)
            {

#line 1144
                specAo_0 = mix(1.0f, saturate(pow(_S222 + gtao_0, exp2(-16.0f * effRough_0 - 1.0f)) - 1.0f + gtao_0), clamp(aoStrength_1 * 0.64999997615814209f, 0.0f, 1.0f));

#line 1144
            }
            else
            {

#line 1144
                specAo_0 = 1.0f;

#line 1144
            }

#line 1144
            addedSpec_0 = F_0 * specRad_0 * float3(specAo_0) ;

#line 1124
        }
        else
        {

#line 1124
            addedSpec_0 = _S224;

#line 1124
        }

#line 1119
    }
    else
    {

#line 1119
        addedSpec_0 = _S224;

#line 1119
    }

#line 1151
    if(transmission_0 > 0.0010000000474974513f)
    {

#line 1151
        useSS_0 = metallic_0 < 0.99900001287460327f;

#line 1151
    }
    else
    {

#line 1151
        useSS_0 = false;

#line 1151
    }

#line 1151
    if(useSS_0)
    {

        if(rough_0 > 0.019999999552965164f)
        {

#line 1154
            hT_0 = sampleGgxHalf_0(n_12, _S250, hash01_0(seed_6 + 101U), hash01_0(seed_6 + 137U));

#line 1154
        }
        else
        {

#line 1154
            hT_0 = n_12;

#line 1154
        }

        if((dot(wo_1, hT_0)) <= 0.0f)
        {

#line 1156
            hT_0 = n_12;

#line 1156
        }

        float _S253 = max(dot(wo_1, hT_0), 9.9999997473787516e-05f);
        float fEntry_0 = fresnelDielectric_0(_S253, _S214);
        float r_4 = 1.0f / _S214;
        float _S254 = r_4 * r_4;

#line 1161
        float k_3 = 1.0f - _S254 * (1.0f - _S253 * _S253);
        if(k_3 > 0.0f)
        {
            float3 _S255 = - wo_1 * float3(r_4) ;

#line 1164
            float3 wiTrans_0 = normalize(_S255 + float3((r_4 * _S253 - sqrt(k_3)))  * hT_0);

#line 1164
            float3 wiTrans_1;
            if((dot(wiTrans_0, n_12)) >= 0.0f)
            {

#line 1165
                wiTrans_1 = normalize(_S255 + float3((r_4 * _S222 - sqrt(max(1.0f - _S254 * (1.0f - _S222 * _S222), 0.0f))))  * n_12);

#line 1165
            }
            else
            {

#line 1165
                wiTrans_1 = wiTrans_0;

#line 1165
            }

#line 1165
            float3 _S256 = traceSpecularChain_0(p_2 - n_12 * float3(max(_S217 * 0.019999999552965164f, 0.0020000000949949026f)) , wiTrans_1, albedo_1 * float3(_S223)  * float3(transmission_0)  * float3((1.0f - fEntry_0))  * float3(_S254) , camOrg_7, _S217, useCache_0, seed_6 + 193U, &kernelContext_20);

#line 1165
            addedSpec_0 = addedSpec_0 + clampFirefly_0(max(_S256, _S224), _S218);

#line 1162
        }

#line 1151
    }

#line 1179
    float3 finalSpecAdd_0 = _S249 * addedSpec_0;
    if(any(finalSpecAdd_0 > _S224))
    {
        float4 _S257 = (((&kernelContext_20)->texSpecOut_0).read(vec<uint,2>(((_S197)).xy)));
        (&kernelContext_20)->texSpecOut_0.write(float4(_S257.xyz + finalSpecAdd_0, _S257.w),_S196);

#line 1180
    }

#line 1187
    if((&kernelContext_20)->params_0[47U] == 0U)
    {
        uint _S258 = 3U * pixel_0;

#line 1189
        float device* _S259 = (&kernelContext_20)->beautyOut_0+_S258;

#line 1189
        float _S260 = finalSpecAdd_0.x;

#line 1189
        *_S259 = *_S259 + (giW_0 * indirectDiffuse_1.x + _S260);
        float device* _S261 = (&kernelContext_20)->beautyOut_0+(_S258 + 1U);

#line 1190
        float _S262 = finalSpecAdd_0.y;

#line 1190
        *_S261 = *_S261 + (giW_0 * indirectDiffuse_1.y + _S262);
        float device* _S263 = (&kernelContext_20)->beautyOut_0+(_S258 + 2U);

#line 1191
        float _S264 = finalSpecAdd_0.z;

#line 1191
        *_S263 = *_S263 + (giW_0 * indirectDiffuse_1.z + _S264);
        if((&kernelContext_20)->params_0[12U] != 0U)
        {
            uint lo_0 = 65U * pixel_0;
            *((&kernelContext_20)->lightingOut_0+(lo_0 + 3U)) = finalInd_0.x;
            *((&kernelContext_20)->lightingOut_0+(lo_0 + 4U)) = finalInd_0.y;
            *((&kernelContext_20)->lightingOut_0+(lo_0 + 5U)) = finalInd_0.z;
            float device* _S265 = (&kernelContext_20)->lightingOut_0+(lo_0 + 6U);

#line 1198
            *_S265 = *_S265 + _S260;
            float device* _S266 = (&kernelContext_20)->lightingOut_0+(lo_0 + 7U);

#line 1199
            *_S266 = *_S266 + _S262;
            float device* _S267 = (&kernelContext_20)->lightingOut_0+(lo_0 + 8U);

#line 1200
            *_S267 = *_S267 + _S264;

#line 1192
        }

#line 1187
    }

#line 1203
    return;
}

