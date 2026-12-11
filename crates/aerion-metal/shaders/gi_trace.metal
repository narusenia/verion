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
    uint device* lights_0;
    float device* emitCdf_0;
    float device* emitters_0;
    uint device* hashKeys_0;
    float device* hashRadiance_0;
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


#line 183
float3 pixelRayDir_0(float2 px_0, uint w_0, uint h_0, float t_0, float aspect_0, float3 thread* camDir_0, KernelContext_0 thread* kernelContext_1)
{
    float _S1 = 2.0f * px_0.x / float(w_0) - 1.0f;

#line 185
    float _S2 = pf_0(17U, kernelContext_1);

#line 185
    float u_0 = (_S1 + _S2) * aspect_0 * t_0;
    float _S3 = 1.0f - 2.0f * px_0.y / float(h_0);

#line 186
    float _S4 = pf_0(18U, kernelContext_1);
    *camDir_0 = normalize(float3(u_0, (_S3 + _S4) * t_0, -1.0f));
    thread float3 worldDir_0;

#line 188
    uint r_0 = 0U;
    for(;;)
    {

#line 189
        if(r_0 < 3U)
        {
        }
        else
        {

#line 189
            break;
        }
        uint o_0 = 21U + 4U * r_0;

#line 191
        uint _S5 = r_0;

#line 191
        float _S6 = pf_0(o_0, kernelContext_1);
        float _S7 = _S6 * (*camDir_0).x;

#line 192
        float _S8 = pf_0(o_0 + 1U, kernelContext_1);

#line 192
        float _S9 = _S7 + _S8 * (*camDir_0).y;

#line 192
        float _S10 = pf_0(o_0 + 2U, kernelContext_1);

#line 192
        worldDir_0[_S5] = _S9 + _S10 * (*camDir_0).z;

#line 189
        r_0 = r_0 + 1U;

#line 189
    }

#line 194
    return normalize(worldDir_0);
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
    float _S11 = n_0.z;

#line 134
    float s_0;

#line 134
    if(_S11 >= 0.0f)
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
    float a_0 = -1.0f / (s_0 + _S11);
    float _S12 = n_0.x;

#line 136
    float _S13 = n_0.y;

#line 136
    float k_0 = _S12 * _S13 * a_0;
    *t_1 = float3(1.0f + s_0 * _S12 * _S12 * a_0, s_0 * k_0, - s_0 * _S12);
    *b_0 = float3(k_0, s_0 + _S13 * _S13 * a_0, - _S13);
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


#line 198
bool projectCurScreen_0(float3 pWorld_0, float w_1, float h_1, float aspect_1, float tanHalf_0, float2 thread* px_1, float thread* linZ_0, KernelContext_0 thread* kernelContext_2)
{
    thread float3 pc_0;

#line 200
    uint r_2 = 0U;
    for(;;)
    {

#line 201
        if(r_2 < 3U)
        {
        }
        else
        {

#line 201
            break;
        }
        uint o_1 = 33U + 4U * r_2;

#line 203
        uint _S14 = r_2;

#line 203
        float _S15 = pf_0(o_1, kernelContext_2);
        float _S16 = _S15 * pWorld_0.x;

#line 204
        float _S17 = pf_0(o_1 + 1U, kernelContext_2);

#line 204
        float _S18 = _S16 + _S17 * pWorld_0.y;

#line 204
        float _S19 = pf_0(o_1 + 2U, kernelContext_2);

#line 204
        float _S20 = _S18 + _S19 * pWorld_0.z;

#line 204
        float _S21 = pf_0(o_1 + 3U, kernelContext_2);

#line 204
        pc_0[_S14] = _S20 + _S21;

#line 201
        r_2 = r_2 + 1U;

#line 201
    }

#line 206
    float _S22 = - pc_0.z;

#line 206
    *linZ_0 = _S22;
    if(_S22 <= 9.9999997473787516e-05f)
    {
        *px_1 = float2(-1.0f) ;
        return false;
    }

    float v_1 = pc_0.y / *linZ_0;
    float _S23 = pc_0.x / *linZ_0 / (aspect_1 * tanHalf_0);

#line 214
    float _S24 = pf_0(17U, kernelContext_2);

#line 214
    float ndcX_0 = _S23 - _S24;
    float _S25 = v_1 / tanHalf_0;

#line 215
    float _S26 = pf_0(18U, kernelContext_2);
    float _S27 = 0.5f * (ndcX_0 + 1.0f) * w_1;

#line 216
    *px_1 = float2(_S27, 0.5f * (1.0f - (_S25 - _S26)) * h_1);

#line 216
    bool _S28;
    if(_S27 >= 0.0f)
    {

#line 217
        _S28 = ((*px_1).x) < w_1;

#line 217
    }
    else
    {

#line 217
        _S28 = false;

#line 217
    }

#line 217
    if(_S28)
    {

#line 217
        _S28 = ((*px_1).y) >= 0.0f;

#line 217
    }
    else
    {

#line 217
        _S28 = false;

#line 217
    }

#line 217
    if(_S28)
    {

#line 217
        _S28 = ((*px_1).y) < h_1;

#line 217
    }
    else
    {

#line 217
        _S28 = false;

#line 217
    }

#line 217
    return _S28;
}


#line 305
bool screenSpaceTrace_0(float3 origin_0, float3 dir_0, float w_2, float h_2, float aspect_2, float tanHalf_1, float baseCell_0, bool includeEmissiveAndSpec_0, float jitter_0, float3 thread* outRad_0, KernelContext_0 thread* kernelContext_3)
{

#line 317
    *outRad_0 = float3(0.0f) ;
    float _S29 = max(baseCell_0 * 0.34999999403953552f, 0.019999999552965164f) * (0.5f + jitter_0);

#line 318
    uint s_1 = 0U;

#line 318
    float t_3 = _S29;

    for(;;)
    {

#line 320
        if(s_1 < 8U)
        {
        }
        else
        {

#line 320
            break;
        }

        thread float2 sp_0;
        thread float rayZ_0;

#line 324
        bool _S30 = projectCurScreen_0(origin_0 + dir_0 * float3(t_3) , w_2, h_2, aspect_2, tanHalf_1, &sp_0, &rayZ_0, kernelContext_3);
        if(!_S30)
        {

#line 326
            return false;
        }
        int3 _S31 = int3(int2(int(sp_0.x), int(sp_0.y)), int(0));
        if((((kernelContext_3->curIds_0).read(vec<uint,2>(((_S31)).xy), uint(((_S31)).z)).xy).x) != 0U)
        {
            float4 hG_0 = ((kernelContext_3->curGuide_0).read(vec<uint,2>(((_S31)).xy), uint(((_S31)).z)));

            float dz_0 = rayZ_0 - hG_0.w;
            float _S32 = max(t_3 * 0.34999999403953552f, baseCell_0 * 0.75f);

#line 334
            bool _S33;
            if(dz_0 > 0.0099999997764825821f)
            {

#line 335
                _S33 = dz_0 < _S32;

#line 335
            }
            else
            {

#line 335
                _S33 = false;

#line 335
            }

#line 335
            bool _S34;

#line 335
            if(_S33)
            {

#line 335
                _S34 = (dot(hG_0.xyz, dir_0)) < 0.15000000596046448f;

#line 335
            }
            else
            {

#line 335
                _S34 = false;

#line 335
            }

#line 335
            if(_S34)
            {
                float3 rad_0 = ((kernelContext_3->prevDirect_0).read(vec<uint,2>(((_S31)).xy), uint(((_S31)).z))).xyz + ((kernelContext_3->prevIndirect_0).read(vec<uint,2>(((_S31)).xy), uint(((_S31)).z))).xyz;

#line 337
                float3 rad_1;
                if(includeEmissiveAndSpec_0)
                {

#line 338
                    rad_1 = rad_0 + (((kernelContext_3->prevSpec_0).read(vec<uint,2>(((_S31)).xy), uint(((_S31)).z))).xyz + ((kernelContext_3->prevEmissive_0).read(vec<uint,2>(((_S31)).xy), uint(((_S31)).z))).xyz);

#line 338
                }
                else
                {

#line 338
                    rad_1 = rad_0;

#line 338
                }

                *outRad_0 = rad_1;
                return true;
            }

#line 329
        }

#line 344
        float t_4 = t_3 * 1.5499999523162842f;

#line 320
        s_1 = s_1 + 1U;

#line 320
        t_3 = t_4;

#line 320
    }

#line 346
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
    uint _S35 = 3U * v_2;

#line 60
    return float3(kernelContext_5->positions_0[_S35], kernelContext_5->positions_0[_S35 + 1U], kernelContext_5->positions_0[_S35 + 2U]);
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
    uint _S36 = 3U * v_3;

#line 61
    return float3(kernelContext_7->vnormals_0[_S36], kernelContext_7->vnormals_0[_S36 + 1U], kernelContext_7->vnormals_0[_S36 + 2U]);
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


#line 75
uint recvMask_0(uint inst_0, KernelContext_0 thread* kernelContext_9)
{

#line 75
    return kernelContext_9->lights_0[kernelContext_9->params_0[5U] * 16U + 5888U + 2U * inst_0];
}


#line 77
float iesFactor_0(uint po_0, float3 d_1, KernelContext_0 thread* kernelContext_10)
{
    uint n_3 = kernelContext_10->lights_0[po_0];
    if(n_3 == 0U)
    {

#line 81
        return 1.0f;
    }

#line 82
    float x_1 = clamp(acos(clamp(- d_1.y, -1.0f, 1.0f)) / 3.1415927410125732f, 0.0f, 1.0f) * float(n_3 - 1U);
    uint _S37 = min(uint(x_1), n_3 - 2U);

    return mix((as_type<float>((kernelContext_10->lights_0[po_0 + 1U + _S37]))), (as_type<float>((kernelContext_10->lights_0[po_0 + 2U + _S37]))), x_1 - float(_S37));
}


#line 20995 "hlsl.meta.slang"
struct RayDesc_0
{
    float3 Origin_0;
    float TMin_0;
    float3 Direction_0;
    float TMax_0;
};


#line 290 "shaders/aerion/gi_trace.slang"
bool occludedShadow_0(float3 o_4, float3 d_2, float tmax_0, KernelContext_0 thread* kernelContext_11)
{
    thread RayDesc_0 ray_0;
    (&ray_0)->Origin_0 = o_4;
    (&ray_0)->Direction_0 = d_2;
    (&ray_0)->TMin_0 = 0.0f;
    (&ray_0)->TMax_0 = tmax_0;
    thread raytracing::intersection_query<raytracing::triangle_data, raytracing::instancing> q_0;
    (&q_0)->reset({ (ray_0.Origin_0), (ray_0.Direction_0), (ray_0.TMin_0), (ray_0.TMax_0) }, (kernelContext_11->scene_0), (255U), _slang_ray_flags_to_intersection_params((5U)));
    for(;;)
    {

#line 299
        bool _S38 = ((&q_0)->next());

#line 299
        if(_S38)
        {
        }
        else
        {

#line 299
            break;
        }

#line 299
    }
    uint _S39 = (_slang_committed_intersection_type_to_uint((&q_0)->get_committed_intersection_type()));

#line 300
    return _S39 == 1U;
}


#line 100
uint sampleAlias_0(float device* table_0, uint base_2, uint n_4, float u_1)
{
    float x_2 = u_1 * float(n_4);
    uint _S40 = min(uint(x_2), n_4 - 1U);

    uint _S41 = base_2 + 2U * _S40;

#line 105
    uint _S42;

#line 105
    if((x_2 - float(_S40)) < table_0[_S41])
    {

#line 105
        _S42 = _S40;

#line 105
    }
    else
    {

#line 105
        _S42 = (as_type<uint>((table_0[_S41 + 1U])));

#line 105
    }

#line 105
    return _S42;
}


#line 221
uint hashCell_0(float3 pos_0, float3 n_5, float3 camOrg_0, float baseCell_1, uint thread* sig_0)
{


    uint lod_0 = uint(clamp(floor(log2(max(length(pos_0 - camOrg_0) / max(baseCell_1 * 16.0f, 0.5f), 1.0f))), 0.0f, 6.0f));

    int3 _S43 = int3(floor(pos_0 / float3(max(baseCell_1 * exp2(float(lod_0)), 0.0010000000474974513f)) ));
    float3 an_0 = abs(n_5);
    float _S44 = an_0.x;

#line 229
    float _S45 = an_0.y;

#line 229
    bool _S46;

#line 229
    if(_S44 >= _S45)
    {

#line 229
        _S46 = _S44 >= (an_0.z);

#line 229
    }
    else
    {

#line 229
        _S46 = false;

#line 229
    }

#line 229
    uint nq_0;

#line 229
    if(_S46)
    {

#line 229
        if((n_5.x) >= 0.0f)
        {

#line 229
            nq_0 = 0U;

#line 229
        }
        else
        {

#line 229
            nq_0 = 1U;

#line 229
        }

#line 229
    }
    else
    {

#line 230
        if(_S45 >= (an_0.z))
        {

#line 230
            if((n_5.y) >= 0.0f)
            {

#line 230
                nq_0 = 2U;

#line 230
            }
            else
            {

#line 230
                nq_0 = 3U;

#line 230
            }

#line 230
        }
        else
        {

#line 231
            if((n_5.z) >= 0.0f)
            {

#line 231
                nq_0 = 4U;

#line 231
            }
            else
            {

#line 231
                nq_0 = 5U;

#line 231
            }

#line 230
        }

#line 229
    }


    uint _S47 = (as_type<uint>((_S43.x)));

#line 232
    uint _S48 = (as_type<uint>((_S43.y)));

#line 232
    uint _S49 = (as_type<uint>((_S43.z)));

#line 232
    uint h1_0 = pcgHash_0(((((_S47 * 73856093U) ^ (_S48 * 19349663U)) ^ (_S49 * 83492791U)) ^ (nq_0 * 2654435761U)) ^ (lod_0 * 40503U));



    *sig_0 = max(pcgHash_0(h1_0 ^ (_S47 * 2246822519U + _S48 * 3266489917U + _S49 * 668265263U + nq_0 * 374761393U + lod_0 * 97U)), 1U);
    return h1_0 & 262143U;
}

float3 hashQuery_0(float3 pos_1, float3 n_6, float3 camOrg_1, float baseCell_2, KernelContext_0 thread* kernelContext_12)
{
    thread uint sig_1;
    uint _S50 = hashCell_0(pos_1, n_6, camOrg_1, baseCell_2, &sig_1);

#line 243
    uint probe_0 = 0U;
    for(;;)
    {

#line 244
        if(probe_0 < 4U)
        {
        }
        else
        {

#line 244
            break;
        }
        uint idx_0 = (_S50 + probe_0) & 262143U;
        uint device* _S51 = kernelContext_12->hashKeys_0+idx_0;

#line 247
        uint k_1 = *_S51;
        if((*_S51) == sig_1)
        {
            uint b_2 = idx_0 * 4U;
            if(kernelContext_12->hashRadiance_0[b_2 + 3U] > 0.05000000074505806f)
            {

#line 252
                return float3(kernelContext_12->hashRadiance_0[b_2], kernelContext_12->hashRadiance_0[b_2 + 1U], kernelContext_12->hashRadiance_0[b_2 + 2U]);
            }

#line 253
            return float3(0.0f) ;
        }
        if(k_1 == 0U)
        {

#line 256
            return float3(0.0f) ;
        }

#line 244
        probe_0 = probe_0 + 1U;

#line 244
    }

#line 258
    return float3(0.0f) ;
}


#line 351
float3 traceRtBounce_0(float3 origin_1, float3 dir_1, float3 camOrg_2, float baseCell_3, bool useHashCache_0, bool includeEmission_0, uint seed_1, KernelContext_0 thread* kernelContext_13)
{

#line 358
    float3 wi_0;

    thread RayDesc_0 ray_1;
    (&ray_1)->Origin_0 = origin_1;
    (&ray_1)->Direction_0 = dir_1;
    (&ray_1)->TMin_0 = 0.0f;
    (&ray_1)->TMax_0 = 1.00000001504746622e+30f;
    thread raytracing::intersection_query<raytracing::triangle_data, raytracing::instancing> q_1;
    (&q_1)->reset({ (ray_1.Origin_0), (ray_1.Direction_0), (ray_1.TMin_0), (ray_1.TMax_0) }, (kernelContext_13->scene_0), (255U), _slang_ray_flags_to_intersection_params((1U)));
    for(;;)
    {

#line 367
        bool _S52 = ((&q_1)->next());

#line 367
        if(_S52)
        {
        }
        else
        {

#line 367
            break;
        }

#line 367
    }

    uint _S53 = (_slang_committed_intersection_type_to_uint((&q_1)->get_committed_intersection_type()));

#line 369
    float3 nOut_0;

#line 369
    bool hasEnv_0;

#line 369
    if(_S53 != 1U)
    {
        if(kernelContext_13->params_0[7U] > 0U)
        {

#line 371
            hasEnv_0 = kernelContext_13->params_0[8U] > 0U;

#line 371
        }
        else
        {

#line 371
            hasEnv_0 = false;

#line 371
        }
        if(hasEnv_0)
        {

#line 372
            float3 _S54 = envRadiance_0(dir_1, kernelContext_13);

#line 372
            nOut_0 = _S54;

#line 372
        }
        else
        {

#line 372
            float _S55 = pf_0(14U, kernelContext_13);

#line 372
            float _S56 = pf_0(15U, kernelContext_13);

#line 372
            float _S57 = pf_0(16U, kernelContext_13);

#line 372
            nOut_0 = float3(_S55, _S56, _S57);

#line 372
        }

#line 372
        return nOut_0;
    }

    uint instIdx_0 = ((&q_1)->get_committed_instance_id());
    uint prim_0 = ((&q_1)->get_committed_primitive_id());
    float2 bary_0 = ((&q_1)->get_committed_triangle_barycentric_coord());
    uint inst_1 = instIdx_0 * 16U;
    uint vo_0 = kernelContext_13->instances_0[inst_1];
    uint tri_0 = kernelContext_13->instances_0[inst_1 + 1U] + 3U * prim_0;
    uint mi_0 = kernelContext_13->instances_0[inst_1 + 2U] * 24U;

    uint i0_0 = kernelContext_13->indices_0[tri_0] + vo_0;
    uint i1_0 = kernelContext_13->indices_0[tri_0 + 1U] + vo_0;
    uint i2_0 = kernelContext_13->indices_0[tri_0 + 2U] + vo_0;
    uint _S58 = inst_1 + 4U;

#line 386
    float3 _S59 = vertexPos_0(i0_0, kernelContext_13);

#line 386
    float3 _S60 = transformPoint_0(_S58, _S59, kernelContext_13);

#line 386
    float3 _S61 = vertexPos_0(i1_0, kernelContext_13);

#line 386
    float3 _S62 = transformPoint_0(_S58, _S61, kernelContext_13);

#line 386
    float3 _S63 = vertexPos_0(i2_0, kernelContext_13);

#line 386
    float3 _S64 = transformPoint_0(_S58, _S63, kernelContext_13);


    float b1_0 = bary_0.x;
    float b2_0 = bary_0.y;
    float b0_0 = 1.0f - b1_0 - b2_0;

#line 391
    float3 _S65 = float3(b0_0) ;

#line 391
    float3 _S66 = float3(b1_0) ;

#line 391
    float3 _S67 = float3(b2_0) ;
    float3 hitP_0 = _S65 * _S60 + _S66 * _S62 + _S67 * _S64;

    float3 ng_0 = normalize(cross(_S62 - _S60, _S64 - _S60));
    bool outside_0 = (dot(ng_0, dir_1)) <= 0.0f;
    if(outside_0)
    {

#line 396
        nOut_0 = ng_0;

#line 396
    }
    else
    {

#line 396
        nOut_0 = - ng_0;

#line 396
    }

#line 396
    float3 _S68 = vertexNormal_0(i0_0, kernelContext_13);

    float3 _S69 = _S65 * _S68;

#line 398
    float3 _S70 = vertexNormal_0(i1_0, kernelContext_13);

#line 398
    float3 _S71 = _S69 + _S66 * _S70;

#line 398
    float3 _S72 = vertexNormal_0(i2_0, kernelContext_13);

#line 398
    float3 nsObj_0 = _S71 + _S67 * _S72;

#line 398
    float3 ns_0;
    if((dot(nsObj_0, nsObj_0)) > 9.999999960041972e-13f)
    {

#line 399
        float3 _S73 = transformNormal_0(_S58, nsObj_0, kernelContext_13);

        float3 ns_1 = normalize(_S73);
        if((dot(ns_1, ng_0)) < 0.0f)
        {

#line 402
            ns_0 = - ns_1;

#line 402
        }
        else
        {

#line 402
            ns_0 = ns_1;

#line 402
        }

#line 399
    }
    else
    {

#line 399
        ns_0 = ng_0;

#line 399
    }

#line 399
    float3 hitN_0;

#line 405
    if(outside_0)
    {

#line 405
        hitN_0 = ns_0;

#line 405
    }
    else
    {

#line 405
        hitN_0 = - ns_0;

#line 405
    }

    float3 hitAlb_0 = float3(kernelContext_13->materials_0[mi_0], kernelContext_13->materials_0[mi_0 + 1U], kernelContext_13->materials_0[mi_0 + 2U]);
    uint texBase_0 = uint(kernelContext_13->materials_0[mi_0 + 10U]);

#line 408
    float3 hitAlb_1;
    if(texBase_0 > 0U)
    {
        uint _S74 = 2U * i0_0;
        uint _S75 = 2U * i1_0;
        uint _S76 = 2U * i2_0;
        float2 uv_0 = float2(b0_0)  * float2(kernelContext_13->uvs_0[_S74], kernelContext_13->uvs_0[_S74 + 1U]) + float2(b1_0)  * float2(kernelContext_13->uvs_0[_S75], kernelContext_13->uvs_0[_S75 + 1U]) + float2(b2_0)  * float2(kernelContext_13->uvs_0[_S76], kernelContext_13->uvs_0[_S76 + 1U]);

#line 414
        hitAlb_1 = hitAlb_0 * (((&kernelContext_13->texHeap_0->textures_0)->data_0[texBase_0 - 1U]).sample((kernelContext_13->texHeap_0->linearSampler_0), (uv_0), level((2.0f)))).xyz;

#line 409
    }
    else
    {

#line 409
        hitAlb_1 = hitAlb_0;

#line 409
    }

#line 419
    float3 hitEm_0 = float3(kernelContext_13->materials_0[mi_0 + 3U], kernelContext_13->materials_0[mi_0 + 4U], kernelContext_13->materials_0[mi_0 + 5U]);
    float hitMetal_0 = kernelContext_13->materials_0[mi_0 + 6U];

    float3 _S77 = float3(0.0f) ;
    float3 shOrg_0 = hitP_0 + nOut_0 * float3(9.9999997473787516e-05f) ;

#line 423
    uint _S78 = recvMask_0(instIdx_0, kernelContext_13);



    uint _S79 = kernelContext_13->params_0[5U];

#line 427
    uint li_0 = 0U;

#line 427
    float3 directIrrOverPi_0 = _S77;
    for(;;)
    {

#line 428
        if(li_0 < _S79)
        {
        }
        else
        {

#line 428
            break;
        }
        uint o_5 = li_0 * 16U;
        uint kind_0 = kernelContext_13->lights_0[o_5];
        if(kind_0 == 3U)
        {

#line 433
            li_0 = li_0 + 1U;

#line 428
            continue;
        }

#line 434
        if((kernelContext_13->lights_0[o_5 + 14U] & _S78) == 0U)
        {

#line 435
            li_0 = li_0 + 1U;

#line 428
            continue;
        }

#line 436
        float3 col_0 = float3((as_type<float>((kernelContext_13->lights_0[o_5 + 1U]))), (as_type<float>((kernelContext_13->lights_0[o_5 + 2U]))), (as_type<float>((kernelContext_13->lights_0[o_5 + 3U])))) * float3((as_type<float>((kernelContext_13->lights_0[o_5 + 4U])))) ;
        float3 vec_0 = float3((as_type<float>((kernelContext_13->lights_0[o_5 + 5U]))), (as_type<float>((kernelContext_13->lights_0[o_5 + 6U]))), (as_type<float>((kernelContext_13->lights_0[o_5 + 7U]))));

#line 437
        float3 liRad_0;

#line 437
        float dist_0;



        if(kind_0 == 1U)
        {

#line 441
            wi_0 = - normalize(vec_0);

#line 441
            dist_0 = 1.00000001504746622e+30f;

#line 441
            liRad_0 = col_0;

#line 441
        }
        else
        {

#line 449
            float3 toL_0 = vec_0 - hitP_0;
            float _S80 = max(dot(toL_0, toL_0), 9.99999997475242708e-07f);
            float dist_1 = sqrt(_S80);
            float3 wi_1 = toL_0 / float3(dist_1) ;
            float3 liRad_1 = col_0 / float3(_S80) ;
            uint _S81 = o_5 + 15U;

#line 454
            if(kernelContext_13->lights_0[_S81] != 0U)
            {

#line 454
                float _S82 = iesFactor_0(kernelContext_13->lights_0[_S81] - 1U, - wi_1, kernelContext_13);

#line 454
                wi_0 = liRad_1 * float3(_S82) ;

#line 454
            }
            else
            {

#line 454
                wi_0 = liRad_1;

#line 454
            }

            if(kind_0 == 2U)
            {

                float att_0 = saturate(dot(float3((as_type<float>((kernelContext_13->lights_0[o_5 + 8U]))), (as_type<float>((kernelContext_13->lights_0[o_5 + 9U]))), (as_type<float>((kernelContext_13->lights_0[o_5 + 10U])))), - wi_1) * (as_type<float>((kernelContext_13->lights_0[o_5 + 11U]))) + (as_type<float>((kernelContext_13->lights_0[o_5 + 12U]))));

#line 459
                liRad_0 = wi_0 * float3((att_0 * att_0)) ;

#line 456
            }
            else
            {

#line 456
                liRad_0 = wi_0;

#line 456
            }

#line 456
            wi_0 = wi_1;

#line 456
            dist_0 = dist_1;

#line 441
        }

#line 463
        float c_0 = dot(hitN_0, wi_0);
        if(c_0 > 0.0f)
        {

#line 464
            bool _S83 = occludedShadow_0(shOrg_0, wi_0, dist_0 * 0.99900001287460327f, kernelContext_13);

#line 464
            hasEnv_0 = !_S83;

#line 464
        }
        else
        {

#line 464
            hasEnv_0 = false;

#line 464
        }

#line 464
        float3 directIrrOverPi_1;

#line 464
        if(hasEnv_0)
        {

#line 464
            directIrrOverPi_1 = directIrrOverPi_0 + liRad_0 * float3((c_0 / 3.1415927410125732f)) ;

#line 464
        }
        else
        {

#line 464
            directIrrOverPi_1 = directIrrOverPi_0;

#line 464
        }

#line 464
        directIrrOverPi_0 = directIrrOverPi_1;

#line 428
        li_0 = li_0 + 1U;

#line 428
    }

#line 469
    uint emitterCount_0 = kernelContext_13->params_0[6U];
    if(emitterCount_0 > 0U)
    {

        float u1_1 = hash01_0(seed_1 + 29U);
        float u2_1 = hash01_0(seed_1 + 53U);

        uint e_0 = sampleAlias_0(kernelContext_13->emitCdf_0, 0U, emitterCount_0, hash01_0(seed_1 + 11U)) * 16U;
        if(((as_type<uint>((kernelContext_13->emitters_0[e_0 + 14U]))) & _S78) != 0U)
        {
            float3 a_1 = float3(kernelContext_13->emitters_0[e_0], kernelContext_13->emitters_0[e_0 + 1U], kernelContext_13->emitters_0[e_0 + 2U]);
            float3 b_3 = float3(kernelContext_13->emitters_0[e_0 + 3U], kernelContext_13->emitters_0[e_0 + 4U], kernelContext_13->emitters_0[e_0 + 5U]);
            float3 cTri_0 = float3(kernelContext_13->emitters_0[e_0 + 6U], kernelContext_13->emitters_0[e_0 + 7U], kernelContext_13->emitters_0[e_0 + 8U]);
            float3 le_0 = float3(kernelContext_13->emitters_0[e_0 + 9U], kernelContext_13->emitters_0[e_0 + 10U], kernelContext_13->emitters_0[e_0 + 11U]);
            float area_0 = kernelContext_13->emitters_0[e_0 + 12U];
            float _S84 = max(kernelContext_13->emitters_0[e_0 + 13U], 9.99999993922529029e-09f);

            float su_0 = sqrt(u1_1);

            float3 toL_1 = a_1 * float3((1.0f - su_0))  + b_3 * float3((su_0 * (1.0f - u2_1)))  + cTri_0 * float3((su_0 * u2_1))  - hitP_0;
            float _S85 = max(dot(toL_1, toL_1), 9.9999997473787516e-06f);
            float dist_2 = sqrt(_S85);
            float3 wi_2 = toL_1 / float3(dist_2) ;
            float cosi_0 = dot(hitN_0, wi_2);
            float cosl_0 = abs(dot(normalize(cross(b_3 - a_1, cTri_0 - a_1)), wi_2));
            if(cosi_0 > 0.0f)
            {

#line 494
                hasEnv_0 = cosl_0 > 9.9999997473787516e-06f;

#line 494
            }
            else
            {

#line 494
                hasEnv_0 = false;

#line 494
            }

#line 494
            if(hasEnv_0)
            {

#line 494
                bool _S86 = occludedShadow_0(shOrg_0, wi_2, dist_2 * 0.99900001287460327f, kernelContext_13);

#line 494
                hasEnv_0 = !_S86;

#line 494
            }
            else
            {

#line 494
                hasEnv_0 = false;

#line 494
            }

#line 494
            if(hasEnv_0)
            {

#line 494
                directIrrOverPi_0 = directIrrOverPi_0 + le_0 * float3((area_0 * cosl_0 * cosi_0 / (_S85 * _S84 * 3.1415927410125732f))) ;

#line 494
            }

#line 477
        }

#line 470
    }

#line 500
    if(useHashCache_0)
    {

#line 500
        float3 _S87 = hashQuery_0(hitP_0, hitN_0, camOrg_2, baseCell_3, kernelContext_13);

#line 500
        wi_0 = _S87;

#line 500
    }
    else
    {

#line 500
        wi_0 = _S77;

#line 500
    }


    float3 diffuseOut_0 = hitAlb_1 * float3((1.0f - hitMetal_0))  * (directIrrOverPi_0 + wi_0);
    if(includeEmission_0)
    {

#line 504
        nOut_0 = hitEm_0;

#line 504
    }
    else
    {

#line 504
        nOut_0 = _S77;

#line 504
    }

#line 504
    return nOut_0 + diffuseOut_0;
}


#line 59
float lum_0(float3 c_1)
{

#line 59
    return dot(c_1, float3(0.2125999927520752f, 0.71520000696182251f, 0.072200000286102295f));
}


#line 507
float3 clampFirefly_0(float3 c_2, float maxRad_0)
{
    if(maxRad_0 <= 0.0f)
    {

#line 510
        return c_2;
    }

#line 511
    float l_0 = lum_0(c_2);

#line 511
    float3 _S88;
    if(l_0 > maxRad_0)
    {

#line 512
        _S88 = c_2 * float3((maxRad_0 / l_0)) ;

#line 512
    }
    else
    {

#line 512
        _S88 = c_2;

#line 512
    }

#line 512
    return _S88;
}


#line 261
void hashDeposit_0(float3 pos_2, float3 n_7, float3 camOrg_3, float baseCell_4, float3 rad_2, KernelContext_0 thread* kernelContext_14)
{

#line 261
    bool _S89;

    if(any(isnan(rad_2)))
    {

#line 263
        _S89 = true;

#line 263
    }
    else
    {

#line 263
        _S89 = any(isinf(rad_2));

#line 263
    }

#line 263
    if(_S89)
    {

#line 264
        return;
    }

#line 265
    thread uint sig_2;
    uint _S90 = hashCell_0(pos_2, n_7, camOrg_3, baseCell_4, &sig_2);

#line 266
    uint probe_1 = 0U;
    for(;;)
    {

#line 267
        if(probe_1 < 4U)
        {
        }
        else
        {

#line 267
            break;
        }
        uint idx_1 = (_S90 + probe_1) & 262143U;

        uint prev_0;
        {
        uint _metal_cas_comparand = 0U;
        atomic_compare_exchange_weak_explicit(((atomic_uint device*)(kernelContext_14->hashKeys_0+idx_1)), &_metal_cas_comparand, sig_2, memory_order_relaxed, memory_order_relaxed);
        prev_0 = _metal_cas_comparand;
        }

#line 272
        if(prev_0 == 0U)
        {

#line 272
            _S89 = true;

#line 272
        }
        else
        {

#line 272
            _S89 = prev_0 == sig_2;

#line 272
        }

#line 272
        if(_S89)
        {
            uint b_4 = idx_1 * 4U;
            uint _S91 = b_4 + 3U;
            if((*(kernelContext_14->hashAccum_0+_S91)) < 32768U)
            {
                float3 clamped_0 = clamp(rad_2, float3(0.0f) , float3(64.0f) );

                uint _S92 = atomic_fetch_add_explicit(((atomic_uint device*)(kernelContext_14->hashAccum_0+b_4)), uint(clamped_0.x * 1024.0f + 0.5f), memory_order_relaxed);
                uint _S93 = atomic_fetch_add_explicit(((atomic_uint device*)(kernelContext_14->hashAccum_0+(b_4 + 1U))), uint(clamped_0.y * 1024.0f + 0.5f), memory_order_relaxed);
                uint _S94 = atomic_fetch_add_explicit(((atomic_uint device*)(kernelContext_14->hashAccum_0+(b_4 + 2U))), uint(clamped_0.z * 1024.0f + 0.5f), memory_order_relaxed);
                uint _S95 = atomic_fetch_add_explicit(((atomic_uint device*)(kernelContext_14->hashAccum_0+_S91)), 1U, memory_order_relaxed);

#line 276
            }

#line 285
            return;
        }

#line 267
        probe_1 = probe_1 + 1U;

#line 267
    }

#line 288
    return;
}


#line 165
float fresnelDielectric_0(float cosi_1, float eta_0)
{
    float s2_0 = (1.0f - cosi_1 * cosi_1) / (eta_0 * eta_0);
    if(s2_0 >= 1.0f)
    {

#line 169
        return 1.0f;
    }

#line 170
    float cost_0 = sqrt(max(1.0f - s2_0, 0.0f));
    float _S96 = eta_0 * cost_0;

#line 171
    float rs_0 = (cosi_1 - _S96) / (cosi_1 + _S96);
    float _S97 = eta_0 * cosi_1;

#line 172
    float rp_0 = (_S97 - cost_0) / (_S97 + cost_0);
    return 0.5f * (rs_0 * rs_0 + rp_0 * rp_0);
}


#line 153
float3 sampleGgxReflection_0(float3 wo_0, float3 n_8, float alpha_0, float u1_2, float u2_2)
{
    thread float3 t_5;

#line 155
    thread float3 b_5;
    basis_0(n_8, &t_5, &b_5);

    float cosTheta_0 = sqrt(max((1.0f - u1_2) / max(1.0f + (alpha_0 * alpha_0 - 1.0f) * u1_2, 9.9999997473787516e-06f), 0.0f));
    float sinTheta_0 = sqrt(max(1.0f - cosTheta_0 * cosTheta_0, 0.0f));
    float phi_1 = 6.2831854820251465f * u2_2;

    return normalize(reflect(- wo_0, normalize(t_5 * float3((sinTheta_0 * cos(phi_1)))  + b_5 * float3((sinTheta_0 * sin(phi_1)))  + n_8 * float3(cosTheta_0) )));
}


#line 176
float3 schlick_0(float3 f0_0, float c_3)
{
    float m_0 = 1.0f - c_3;
    float m2_0 = m_0 * m_0;
    return f0_0 + (float3(1.0f)  - f0_0) * float3((m2_0 * m2_0 * m_0)) ;
}


#line 517
[[kernel]] void gi_trace(uint3 tid_0 [[thread_position_in_grid]], uint device* params_1 [[buffer(13)]], texture2d<uint, access::sample> curIds_1 [[texture(1)]], texture2d<float, access::sample> curGuide_1 [[texture(0)]], float device* albedoDepth_1 [[buffer(12)]], float device* materials_1 [[buffer(5)]], texture2d<float, access::sample> prevDirect_1 [[texture(2)]], texture2d<float, access::sample> prevIndirect_1 [[texture(3)]], texture2d<float, access::sample> prevSpec_1 [[texture(4)]], texture2d<float, access::sample> prevEmissive_1 [[texture(5)]], metal::raytracing::acceleration_structure<metal::raytracing::instancing> scene_1 [[buffer(1)]], float device* envPixels_1 [[buffer(9)]], uint device* instances_1 [[buffer(4)]], uint device* indices_1 [[buffer(3)]], float device* positions_1 [[buffer(2)]], float device* vnormals_1 [[buffer(11)]], float device* uvs_1 [[buffer(10)]], TexHeap_default_0 constant* texHeap_1 [[buffer(0)]], uint device* lights_1 [[buffer(6)]], float device* emitCdf_1 [[buffer(8)]], float device* emitters_1 [[buffer(7)]], uint device* hashKeys_1 [[buffer(14)]], float device* hashRadiance_1 [[buffer(16)]], uint device* hashAccum_1 [[buffer(15)]], texture2d<float, access::read_write> texIndirectOut_1 [[texture(6)]], texture2d<float, access::read_write> texSpecOut_1 [[texture(7)]], float device* beautyOut_1 [[buffer(17)]], float device* lightingOut_1 [[buffer(18)]])
{

#line 517
    thread KernelContext_0 kernelContext_15;

#line 517
    (&kernelContext_15)->params_0 = params_1;

#line 517
    (&kernelContext_15)->curIds_0 = curIds_1;

#line 517
    (&kernelContext_15)->curGuide_0 = curGuide_1;

#line 517
    (&kernelContext_15)->albedoDepth_0 = albedoDepth_1;

#line 517
    (&kernelContext_15)->materials_0 = materials_1;

#line 517
    (&kernelContext_15)->prevDirect_0 = prevDirect_1;

#line 517
    (&kernelContext_15)->prevIndirect_0 = prevIndirect_1;

#line 517
    (&kernelContext_15)->prevSpec_0 = prevSpec_1;

#line 517
    (&kernelContext_15)->prevEmissive_0 = prevEmissive_1;

#line 517
    (&kernelContext_15)->scene_0 = scene_1;

#line 517
    (&kernelContext_15)->envPixels_0 = envPixels_1;

#line 517
    (&kernelContext_15)->instances_0 = instances_1;

#line 517
    (&kernelContext_15)->indices_0 = indices_1;

#line 517
    (&kernelContext_15)->positions_0 = positions_1;

#line 517
    (&kernelContext_15)->vnormals_0 = vnormals_1;

#line 517
    (&kernelContext_15)->uvs_0 = uvs_1;

#line 517
    (&kernelContext_15)->texHeap_0 = texHeap_1;

#line 517
    (&kernelContext_15)->lights_0 = lights_1;

#line 517
    (&kernelContext_15)->emitCdf_0 = emitCdf_1;

#line 517
    (&kernelContext_15)->emitters_0 = emitters_1;

#line 517
    (&kernelContext_15)->hashKeys_0 = hashKeys_1;

#line 517
    (&kernelContext_15)->hashRadiance_0 = hashRadiance_1;

#line 517
    (&kernelContext_15)->hashAccum_0 = hashAccum_1;

#line 517
    (&kernelContext_15)->texIndirectOut_0 = texIndirectOut_1;

#line 517
    (&kernelContext_15)->texSpecOut_0 = texSpecOut_1;

#line 517
    (&kernelContext_15)->beautyOut_0 = beautyOut_1;

#line 517
    (&kernelContext_15)->lightingOut_0 = lightingOut_1;

    uint w_4 = params_1[0U];
    uint h_4 = params_1[1U];
    uint _S98 = tid_0.x;

#line 521
    bool useSS_0;

#line 521
    if(_S98 >= w_4)
    {

#line 521
        useSS_0 = true;

#line 521
    }
    else
    {

#line 521
        useSS_0 = (tid_0.y) >= h_4;

#line 521
    }

#line 521
    if(useSS_0)
    {

#line 522
        return;
    }
    uint2 _S99 = tid_0.xy;

#line 524
    int2 _S100 = int2(_S99);
    int3 _S101 = int3(_S100, int(0));

#line 525
    uint2 hid_0 = (((&kernelContext_15)->curIds_0).read(vec<uint,2>(((_S101)).xy), uint(((_S101)).z)).xy);
    if((hid_0.x) == 0U)
    {

#line 527
        return;
    }
    uint _S102 = tid_0.y;

#line 529
    uint pixel_0 = _S102 * w_4 + _S98;
    float4 guide_0 = (((&kernelContext_15)->curGuide_0).read(vec<uint,2>(((_S101)).xy), uint(((_S101)).z)));
    float3 n_9 = guide_0.xyz;
    float depth_0 = guide_0.w;
    if(depth_0 <= 9.9999997473787516e-06f)
    {

#line 534
        return;
    }
    uint _S103 = max((&kernelContext_15)->params_0[48U], 1U);
    uint _S104 = max((&kernelContext_15)->params_0[49U], 1U);

#line 537
    float _S105 = pf_0(2U, &kernelContext_15);

    float aspect_3 = float(_S103) / float(_S104);

#line 539
    float _S106 = pf_0(50U, &kernelContext_15);

#line 539
    float _S107 = pf_0(51U, &kernelContext_15);

    if(_S103 == w_4)
    {

#line 541
        useSS_0 = _S104 == h_4;

#line 541
    }
    else
    {

#line 541
        useSS_0 = false;

#line 541
    }

#line 541
    uint2 vbufCoord_0;
    if(useSS_0)
    {

#line 542
        vbufCoord_0 = _S99;

#line 542
    }
    else
    {

#line 544
        uint _S108 = (_S98 * 2U + 1U) * _S103 / (2U * w_4);

#line 544
        uint _S109 = min(_S108, _S103 - 1U);
        uint _S110 = (_S102 * 2U + 1U) * _S104 / (2U * h_4);

#line 545
        vbufCoord_0 = uint2(_S109, min(_S110, _S104 - 1U));

#line 542
    }



    float2 pxRay_0 = float2(float(vbufCoord_0.x) + 0.5f - _S106, float(vbufCoord_0.y) + 0.5f - _S107);

#line 546
    float _S111 = pf_0(24U, &kernelContext_15);

#line 546
    float _S112 = pf_0(28U, &kernelContext_15);

#line 546
    float _S113 = pf_0(32U, &kernelContext_15);
    float3 camOrg_4 = float3(_S111, _S112, _S113);
    thread float3 camDir_1;

#line 548
    float3 _S114 = pixelRayDir_0(pxRay_0, _S103, _S104, _S105, aspect_3, &camDir_1, &kernelContext_15);


    float3 p_1 = camOrg_4 + _S114 * float3((depth_0 / max(- camDir_1.z, 9.9999997473787516e-05f))) ;
    float3 wo_1 = - _S114;

    uint _S115 = 4U * pixel_0;

#line 554
    float3 albedo_0 = float3((&kernelContext_15)->albedoDepth_0[_S115], (&kernelContext_15)->albedoDepth_0[_S115 + 1U], (&kernelContext_15)->albedoDepth_0[_S115 + 2U]);

    uint mi_1 = (hid_0.y - 1U) * 24U;
    float metallic_0 = (&kernelContext_15)->materials_0[mi_1 + 6U];
    float rough_0 = (&kernelContext_15)->materials_0[mi_1 + 7U];
    float transmission_0 = (&kernelContext_15)->materials_0[mi_1 + 8U];
    float ior_0 = (&kernelContext_15)->materials_0[mi_1 + 9U];
    float coat_0 = (&kernelContext_15)->materials_0[mi_1 + 15U];

    uint giFlags_0 = (&kernelContext_15)->params_0[52U];
    if((giFlags_0 & 1U) != 0U)
    {

#line 564
        useSS_0 = (&kernelContext_15)->params_0[55U] != 0U;

#line 564
    }
    else
    {

#line 564
        useSS_0 = false;

#line 564
    }
    bool useSpec_0 = (giFlags_0 & 2U) != 0U;
    bool useCache_0 = (giFlags_0 & 4U) != 0U;

#line 566
    float _S116 = pf_0(53U, &kernelContext_15);
    float _S117 = max(_S116, 0.019999999552965164f);

#line 567
    float _S118 = pf_0(54U, &kernelContext_15);


    uint seed_2 = ((pixel_0 * 747796405U) ^ ((&kernelContext_15)->params_0[4U] * 2654435761U)) ^ 1337U;
    float3 giOrigin_0 = p_1 + n_9 * float3(max(_S117 * 0.05000000074505806f, 0.0020000000949949026f)) ;

#line 576
    float3 wiDiff_0 = cosineHemisphere_0(hash01_0(seed_2 + 1U), hash01_0(seed_2 + 7U), n_9);

    float3 _S119 = float3(0.0f) ;

#line 578
    thread float3 incomingDiff_0 = _S119;

#line 578
    bool ssHit_0;

    if(useSS_0)
    {

#line 580
        bool _S120 = screenSpaceTrace_0(giOrigin_0, wiDiff_0, float(w_4), float(h_4), aspect_3, _S105, _S117, false, hash01_0(seed_2 + 3U), &incomingDiff_0, &kernelContext_15);

#line 580
        ssHit_0 = _S120;

#line 580
    }
    else
    {

#line 580
        ssHit_0 = false;

#line 580
    }

#line 585
    if(!ssHit_0)
    {

#line 585
        float3 _S121 = traceRtBounce_0(giOrigin_0, wiDiff_0, camOrg_4, _S117, useCache_0, false, seed_2 + 17U, &kernelContext_15);

        incomingDiff_0 = _S121;

#line 585
    }



    incomingDiff_0 = clampFirefly_0(max(incomingDiff_0, _S119), _S118);



    if(useCache_0)
    {

#line 593
        hashDeposit_0(p_1, n_9, camOrg_4, _S117, incomingDiff_0, &kernelContext_15);

#line 593
    }


    float _S122 = max(dot(wo_1, n_9), 9.9999997473787516e-05f);
    float fSel_0 = fresnelDielectric_0(_S122, ior_0);

    float3 indirectDiffuse_0 = float3(((1.0f - metallic_0) * (1.0f - transmission_0) * (1.0f - fSel_0)))  * albedo_0 * incomingDiff_0;
    (&kernelContext_15)->texIndirectOut_0.write(float4(indirectDiffuse_0, 0.0f),_S99);



    if(useSpec_0)
    {

#line 604
        if(rough_0 < 0.44999998807907104f)
        {

#line 604
            ssHit_0 = true;

#line 604
        }
        else
        {

#line 604
            ssHit_0 = metallic_0 > 0.25f;

#line 604
        }

#line 604
        if(ssHit_0)
        {

#line 604
            ssHit_0 = true;

#line 604
        }
        else
        {

#line 604
            ssHit_0 = coat_0 > 0.10000000149011612f;

#line 604
        }

#line 604
    }
    else
    {

#line 604
        ssHit_0 = false;

#line 604
    }

#line 604
    float3 addedSpec_0;

#line 604
    if(ssHit_0)
    {

        float3 wiSpec_0 = sampleGgxReflection_0(wo_1, n_9, max(rough_0 * rough_0, 0.0010000000474974513f), hash01_0(seed_2 + 41U), hash01_0(seed_2 + 73U));
        if((dot(wiSpec_0, n_9)) > 0.0f)
        {
            thread float3 specRad_0 = _S119;

#line 610
            bool ssrHit_0;

            if(useSS_0)
            {

#line 612
                bool _S123 = screenSpaceTrace_0(giOrigin_0, wiSpec_0, float(w_4), float(h_4), aspect_3, _S105, _S117, true, hash01_0(seed_2 + 59U), &specRad_0, &kernelContext_15);

#line 612
                ssrHit_0 = _S123;

#line 612
            }
            else
            {

#line 612
                ssrHit_0 = false;

#line 612
            }

#line 617
            if(!ssrHit_0)
            {

#line 617
                float3 _S124 = traceRtBounce_0(giOrigin_0, wiSpec_0, camOrg_4, _S117, useCache_0, true, seed_2 + 89U, &kernelContext_15);

                specRad_0 = _S124;

#line 617
            }



            float3 _S125 = clampFirefly_0(max(specRad_0, _S119), _S118);

#line 621
            specRad_0 = _S125;


            float3 addedSpec_1 = schlick_0(mix(float3(fSel_0) , albedo_0, float3(metallic_0) ), _S122) * _S125 * float3((1.0f - rough_0 * 0.44999998807907104f)) ;
            float4 _S126 = (((&kernelContext_15)->texSpecOut_0).read(vec<uint,2>(((_S100)).xy)));
            (&kernelContext_15)->texSpecOut_0.write(float4(_S126.xyz + addedSpec_1, _S126.w),_S99);

#line 626
            addedSpec_0 = addedSpec_1;

#line 608
        }
        else
        {

#line 608
            addedSpec_0 = _S119;

#line 608
        }

#line 604
    }
    else
    {

#line 604
        addedSpec_0 = _S119;

#line 604
    }

#line 631
    if((&kernelContext_15)->params_0[47U] == 0U)
    {
        uint _S127 = 3U * pixel_0;

#line 633
        float device* _S128 = (&kernelContext_15)->beautyOut_0+_S127;

#line 633
        float _S129 = indirectDiffuse_0.x;

#line 633
        float _S130 = addedSpec_0.x;

#line 633
        *_S128 = *_S128 + (_S129 + _S130);
        float device* _S131 = (&kernelContext_15)->beautyOut_0+(_S127 + 1U);

#line 634
        float _S132 = indirectDiffuse_0.y;

#line 634
        float _S133 = addedSpec_0.y;

#line 634
        *_S131 = *_S131 + (_S132 + _S133);
        float device* _S134 = (&kernelContext_15)->beautyOut_0+(_S127 + 2U);

#line 635
        float _S135 = indirectDiffuse_0.z;

#line 635
        float _S136 = addedSpec_0.z;

#line 635
        *_S134 = *_S134 + (_S135 + _S136);
        if((&kernelContext_15)->params_0[12U] != 0U)
        {
            uint lo_0 = 65U * pixel_0;
            *((&kernelContext_15)->lightingOut_0+(lo_0 + 3U)) = _S129;
            *((&kernelContext_15)->lightingOut_0+(lo_0 + 4U)) = _S132;
            *((&kernelContext_15)->lightingOut_0+(lo_0 + 5U)) = _S135;
            float device* _S137 = (&kernelContext_15)->lightingOut_0+(lo_0 + 6U);

#line 642
            *_S137 = *_S137 + _S130;
            float device* _S138 = (&kernelContext_15)->lightingOut_0+(lo_0 + 7U);

#line 643
            *_S138 = *_S138 + _S133;
            float device* _S139 = (&kernelContext_15)->lightingOut_0+(lo_0 + 8U);

#line 644
            *_S139 = *_S139 + _S136;

#line 636
        }

#line 631
    }

#line 647
    return;
}

