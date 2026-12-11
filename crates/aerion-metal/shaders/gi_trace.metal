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
            

#line 864 "shaders/aerion/gi_trace.slang"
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


#line 60 "shaders/aerion/gi_trace.slang"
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


#line 62
float pf_0(uint i_0, KernelContext_0 thread* kernelContext_0)
{

#line 62
    return (as_type<float>((kernelContext_0->params_0[i_0])));
}


#line 192
float3 pixelRayDir_0(float2 px_0, uint w_0, uint h_0, float t_0, float aspect_0, float3 thread* camDir_0, KernelContext_0 thread* kernelContext_1)
{
    float _S1 = 2.0f * px_0.x / float(w_0) - 1.0f;

#line 194
    float _S2 = pf_0(17U, kernelContext_1);

#line 194
    float u_0 = (_S1 + _S2) * aspect_0 * t_0;
    float _S3 = 1.0f - 2.0f * px_0.y / float(h_0);

#line 195
    float _S4 = pf_0(18U, kernelContext_1);
    *camDir_0 = normalize(float3(u_0, (_S3 + _S4) * t_0, -1.0f));
    thread float3 worldDir_0;

#line 197
    uint r_0 = 0U;
    for(;;)
    {

#line 198
        if(r_0 < 3U)
        {
        }
        else
        {

#line 198
            break;
        }
        uint o_0 = 21U + 4U * r_0;

#line 200
        uint _S5 = r_0;

#line 200
        float _S6 = pf_0(o_0, kernelContext_1);
        float _S7 = _S6 * (*camDir_0).x;

#line 201
        float _S8 = pf_0(o_0 + 1U, kernelContext_1);

#line 201
        float _S9 = _S7 + _S8 * (*camDir_0).y;

#line 201
        float _S10 = pf_0(o_0 + 2U, kernelContext_1);

#line 201
        worldDir_0[_S5] = _S9 + _S10 * (*camDir_0).z;

#line 198
        r_0 = r_0 + 1U;

#line 198
    }

#line 203
    return normalize(worldDir_0);
}


#line 174
float fresnelDielectric_0(float cosi_0, float eta_0)
{
    float s2_0 = (1.0f - cosi_0 * cosi_0) / (eta_0 * eta_0);
    if(s2_0 >= 1.0f)
    {

#line 178
        return 1.0f;
    }

#line 179
    float cost_0 = sqrt(max(1.0f - s2_0, 0.0f));
    float _S11 = eta_0 * cost_0;

#line 180
    float rs_0 = (cosi_0 - _S11) / (cosi_0 + _S11);
    float _S12 = eta_0 * cosi_0;

#line 181
    float rp_0 = (_S12 - cost_0) / (_S12 + cost_0);
    return 0.5f * (rs_0 * rs_0 + rp_0 * rp_0);
}


#line 67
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


#line 136
void basis_0(float3 n_0, float3 thread* t_1, float3 thread* b_0)
{
    float _S13 = n_0.z;

#line 138
    float s_0;

#line 138
    if(_S13 >= 0.0f)
    {

#line 138
        s_0 = 1.0f;

#line 138
    }
    else
    {

#line 138
        s_0 = -1.0f;

#line 138
    }
    float a_0 = -1.0f / (s_0 + _S13);
    float _S14 = n_0.x;

#line 140
    float _S15 = n_0.y;

#line 140
    float k_0 = _S14 * _S15 * a_0;
    *t_1 = float3(1.0f + s_0 * _S14 * _S14 * a_0, s_0 * k_0, - s_0 * _S14);
    *b_0 = float3(k_0, s_0 + _S15 * _S15 * a_0, - _S15);
    return;
}


#line 145
float3 cosineHemisphere_0(float u1_0, float u2_0, float3 n_1)
{
    float r_1 = sqrt(max(u1_0, 0.0f));
    float phi_0 = 6.2831854820251465f * u2_0;
    float x_0 = r_1 * cos(phi_0);
    float y_0 = r_1 * sin(phi_0);
    float z_0 = sqrt(max(1.0f - u1_0, 0.0f));
    thread float3 t_2;

#line 152
    thread float3 b_1;
    basis_0(n_1, &t_2, &b_1);
    return normalize(t_2 * float3(x_0)  + b_1 * float3(y_0)  + n_1 * float3(z_0) );
}


#line 207
bool projectCurScreen_0(float3 pWorld_0, float w_1, float h_1, float aspect_1, float tanHalf_0, float2 thread* px_1, float thread* linZ_0, KernelContext_0 thread* kernelContext_2)
{
    thread float3 pc_0;

#line 209
    uint r_2 = 0U;
    for(;;)
    {

#line 210
        if(r_2 < 3U)
        {
        }
        else
        {

#line 210
            break;
        }
        uint o_1 = 33U + 4U * r_2;

#line 212
        uint _S16 = r_2;

#line 212
        float _S17 = pf_0(o_1, kernelContext_2);
        float _S18 = _S17 * pWorld_0.x;

#line 213
        float _S19 = pf_0(o_1 + 1U, kernelContext_2);

#line 213
        float _S20 = _S18 + _S19 * pWorld_0.y;

#line 213
        float _S21 = pf_0(o_1 + 2U, kernelContext_2);

#line 213
        float _S22 = _S20 + _S21 * pWorld_0.z;

#line 213
        float _S23 = pf_0(o_1 + 3U, kernelContext_2);

#line 213
        pc_0[_S16] = _S22 + _S23;

#line 210
        r_2 = r_2 + 1U;

#line 210
    }

#line 215
    float _S24 = - pc_0.z;

#line 215
    *linZ_0 = _S24;
    if(_S24 <= 9.9999997473787516e-05f)
    {
        *px_1 = float2(-1.0f) ;
        return false;
    }

    float v_1 = pc_0.y / *linZ_0;
    float _S25 = pc_0.x / *linZ_0 / (aspect_1 * tanHalf_0);

#line 223
    float _S26 = pf_0(17U, kernelContext_2);

#line 223
    float ndcX_0 = _S25 - _S26;
    float _S27 = v_1 / tanHalf_0;

#line 224
    float _S28 = pf_0(18U, kernelContext_2);
    float _S29 = 0.5f * (ndcX_0 + 1.0f) * w_1;

#line 225
    *px_1 = float2(_S29, 0.5f * (1.0f - (_S27 - _S28)) * h_1);

#line 225
    bool _S30;
    if(_S29 >= 0.0f)
    {

#line 226
        _S30 = ((*px_1).x) < w_1;

#line 226
    }
    else
    {

#line 226
        _S30 = false;

#line 226
    }

#line 226
    if(_S30)
    {

#line 226
        _S30 = ((*px_1).y) >= 0.0f;

#line 226
    }
    else
    {

#line 226
        _S30 = false;

#line 226
    }

#line 226
    if(_S30)
    {

#line 226
        _S30 = ((*px_1).y) < h_1;

#line 226
    }
    else
    {

#line 226
        _S30 = false;

#line 226
    }

#line 226
    return _S30;
}


#line 364
bool screenSpaceTrace_0(float3 origin_0, float3 dir_0, float w_2, float h_2, float aspect_2, float tanHalf_1, float baseCell_0, bool includeEmissiveAndSpec_0, float jitter_0, float3 thread* outRad_0, KernelContext_0 thread* kernelContext_3)
{

#line 376
    *outRad_0 = float3(0.0f) ;
    float _S31 = max(baseCell_0 * 0.34999999403953552f, 0.019999999552965164f) * (0.5f + jitter_0);

#line 377
    uint s_1 = 0U;

#line 377
    float t_3 = _S31;

    for(;;)
    {

#line 379
        if(s_1 < 8U)
        {
        }
        else
        {

#line 379
            break;
        }

        thread float2 sp_0;
        thread float rayZ_0;

#line 383
        bool _S32 = projectCurScreen_0(origin_0 + dir_0 * float3(t_3) , w_2, h_2, aspect_2, tanHalf_1, &sp_0, &rayZ_0, kernelContext_3);
        if(!_S32)
        {

#line 385
            return false;
        }
        int3 _S33 = int3(int2(int(sp_0.x), int(sp_0.y)), int(0));
        if((((kernelContext_3->curIds_0).read(vec<uint,2>(((_S33)).xy), uint(((_S33)).z)).xy).x) != 0U)
        {
            float4 hG_0 = ((kernelContext_3->curGuide_0).read(vec<uint,2>(((_S33)).xy), uint(((_S33)).z)));

            float dz_0 = rayZ_0 - hG_0.w;
            float _S34 = max(t_3 * 0.34999999403953552f, baseCell_0 * 0.75f);

#line 393
            bool _S35;
            if(dz_0 > 0.0099999997764825821f)
            {

#line 394
                _S35 = dz_0 < _S34;

#line 394
            }
            else
            {

#line 394
                _S35 = false;

#line 394
            }

#line 394
            bool _S36;

#line 394
            if(_S35)
            {

#line 394
                _S36 = (dot(hG_0.xyz, dir_0)) < 0.15000000596046448f;

#line 394
            }
            else
            {

#line 394
                _S36 = false;

#line 394
            }

#line 394
            if(_S36)
            {
                float3 rad_0 = ((kernelContext_3->prevDirect_0).read(vec<uint,2>(((_S33)).xy), uint(((_S33)).z))).xyz + ((kernelContext_3->prevIndirect_0).read(vec<uint,2>(((_S33)).xy), uint(((_S33)).z))).xyz;

#line 396
                float3 rad_1;
                if(includeEmissiveAndSpec_0)
                {

#line 397
                    rad_1 = rad_0 + (((kernelContext_3->prevSpec_0).read(vec<uint,2>(((_S33)).xy), uint(((_S33)).z))).xyz + ((kernelContext_3->prevEmissive_0).read(vec<uint,2>(((_S33)).xy), uint(((_S33)).z))).xyz);

#line 397
                }
                else
                {

#line 397
                    rad_1 = rad_0;

#line 397
                }

                *outRad_0 = rad_1;
                return true;
            }

#line 388
        }

#line 403
        float t_4 = t_3 * 1.5499999523162842f;

#line 379
        s_1 = s_1 + 1U;

#line 379
        t_3 = t_4;

#line 379
    }

#line 405
    return false;
}


#line 307
float opacityAtGi_0(uint instIdx_0, uint prim_0, float2 bary_0, KernelContext_0 thread* kernelContext_4)
{
    uint inst_0 = instIdx_0 * 16U;
    uint mi_0 = kernelContext_4->instances_0[inst_0 + 2U] * 32U;
    float op_0 = kernelContext_4->materials_0[mi_0 + 22U];
    uint tex_0 = uint(kernelContext_4->materials_0[mi_0 + 23U]);

#line 312
    bool _S37;
    if(tex_0 > 0U)
    {

#line 313
        _S37 = op_0 > 0.0f;

#line 313
    }
    else
    {

#line 313
        _S37 = false;

#line 313
    }

#line 313
    float op_1;

#line 313
    if(_S37)
    {
        uint tri_0 = kernelContext_4->instances_0[inst_0 + 1U] + 3U * prim_0;
        uint vo_0 = kernelContext_4->instances_0[inst_0];



        uint _S38 = 2U * (kernelContext_4->indices_0[tri_0] + vo_0);

#line 320
        float2 uv0_0 = float2(kernelContext_4->uvs_0[_S38], kernelContext_4->uvs_0[_S38 + 1U]);
        uint _S39 = 2U * (kernelContext_4->indices_0[tri_0 + 1U] + vo_0);
        uint _S40 = 2U * (kernelContext_4->indices_0[tri_0 + 2U] + vo_0);
        float2 uv_0 = uv0_0 + float2(bary_0.x)  * (float2(kernelContext_4->uvs_0[_S39], kernelContext_4->uvs_0[_S39 + 1U]) - uv0_0) + float2(bary_0.y)  * (float2(kernelContext_4->uvs_0[_S40], kernelContext_4->uvs_0[_S40 + 1U]) - uv0_0);

#line 323
        op_1 = op_0 * (((&kernelContext_4->texHeap_0->textures_0)->data_0[tex_0 - 1U]).sample((kernelContext_4->texHeap_0->linearSampler_0), (uv_0), level((1.0f)))).x;

#line 313
    }
    else
    {

#line 313
        op_1 = op_0;

#line 313
    }

#line 328
    return clamp(op_1, 0.0f, 1.0f);
}


#line 92
float3 envRadiance_0(float3 d_0, KernelContext_0 thread* kernelContext_5)
{
    uint w_3 = kernelContext_5->params_0[7U];
    uint h_3 = kernelContext_5->params_0[8U];

#line 100
    uint o_2 = 3U * (min(uint(acos(clamp(d_0.y, -1.0f, 1.0f)) / 3.1415927410125732f * float(h_3)), h_3 - 1U) * w_3 + min(uint((atan2(d_0.x, - d_0.z) * 0.15915493667125702f + 0.5f) * float(w_3)), w_3 - 1U));
    return float3(kernelContext_5->envPixels_0[o_2], kernelContext_5->envPixels_0[o_2 + 1U], kernelContext_5->envPixels_0[o_2 + 2U]);
}


#line 64
float3 vertexPos_0(uint v_2, KernelContext_0 thread* kernelContext_6)
{

#line 64
    uint _S41 = 3U * v_2;

#line 64
    return float3(kernelContext_6->positions_0[_S41], kernelContext_6->positions_0[_S41 + 1U], kernelContext_6->positions_0[_S41 + 2U]);
}


#line 112
float3 transformPoint_0(uint base_0, float3 p_0, KernelContext_0 thread* kernelContext_7)
{
    thread float3 r_3;

#line 114
    uint row_0 = 0U;
    for(;;)
    {

#line 115
        if(row_0 < 3U)
        {
        }
        else
        {

#line 115
            break;
        }
        uint o_3 = base_0 + 4U * row_0;
        r_3[row_0] = (as_type<float>((kernelContext_7->instances_0[o_3]))) * p_0.x + (as_type<float>((kernelContext_7->instances_0[o_3 + 1U]))) * p_0.y + (as_type<float>((kernelContext_7->instances_0[o_3 + 2U]))) * p_0.z + (as_type<float>((kernelContext_7->instances_0[o_3 + 3U])));

#line 115
        row_0 = row_0 + 1U;

#line 115
    }

#line 123
    return r_3;
}


#line 65
float3 vertexNormal_0(uint v_3, KernelContext_0 thread* kernelContext_8)
{

#line 65
    uint _S42 = 3U * v_3;

#line 65
    return float3(kernelContext_8->vnormals_0[_S42], kernelContext_8->vnormals_0[_S42 + 1U], kernelContext_8->vnormals_0[_S42 + 2U]);
}


#line 126
float3 transformNormal_0(uint base_1, float3 n_2, KernelContext_0 thread* kernelContext_9)
{
    float3 r0_0 = float3((as_type<float>((kernelContext_9->instances_0[base_1]))), (as_type<float>((kernelContext_9->instances_0[base_1 + 1U]))), (as_type<float>((kernelContext_9->instances_0[base_1 + 2U]))));
    float3 r1_0 = float3((as_type<float>((kernelContext_9->instances_0[base_1 + 4U]))), (as_type<float>((kernelContext_9->instances_0[base_1 + 5U]))), (as_type<float>((kernelContext_9->instances_0[base_1 + 6U]))));
    float3 r2_0 = float3((as_type<float>((kernelContext_9->instances_0[base_1 + 8U]))), (as_type<float>((kernelContext_9->instances_0[base_1 + 9U]))), (as_type<float>((kernelContext_9->instances_0[base_1 + 10U]))));
    float3 c0_0 = cross(r1_0, r2_0);

#line 131
    float s_2;
    if((dot(r0_0, c0_0)) < 0.0f)
    {

#line 132
        s_2 = -1.0f;

#line 132
    }
    else
    {

#line 132
        s_2 = 1.0f;

#line 132
    }
    return float3(s_2)  * float3(dot(c0_0, n_2), dot(cross(r2_0, r0_0), n_2), dot(cross(r0_0, r1_0), n_2));
}


#line 11 "shaders/include/terminator.slang"
float3 terminatorLift_0(float3 d_1, float3 n_3)
{
    float l_0 = dot(n_3, n_3);
    if(l_0 < 9.99999968265522539e-21f)
    {

#line 15
        return float3(0.0f) ;
    }

#line 16
    float3 _S43 = n_3 * float3(rsqrt(l_0)) ;
    return float3(- min(dot(d_1, _S43), 0.0f))  * _S43;
}

float3 shadingPointOffset_0(float3 p_1, float3 p0_0, float3 p1_0, float3 p2_0, float3 n0_0, float3 n1_0, float3 n2_0, float b1_0, float b2_0, float3 ng_0)
{

#line 20
    float3 _S44 = float3((1.0f - b1_0 - b2_0)) ;

#line 20
    float3 _S45 = float3(b1_0) ;

#line 20
    float3 _S46 = float3(b2_0) ;

#line 20
    float s_3;



    if((dot(_S44 * n0_0 + _S45 * n1_0 + _S46 * n2_0, ng_0)) < 0.0f)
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
    return p_1 + _S44 * terminatorLift_0(p_1 - p0_0, float3(s_3)  * n0_0) + _S45 * terminatorLift_0(p_1 - p1_0, float3(s_3)  * n1_0) + _S46 * terminatorLift_0(p_1 - p2_0, float3(s_3)  * n2_0);
}


#line 230 "shaders/aerion/gi_trace.slang"
uint hashCell_0(float3 pos_0, float3 n_4, float3 camOrg_0, float baseCell_1, uint thread* sig_0)
{


    uint lod_0 = uint(clamp(floor(log2(max(length(pos_0 - camOrg_0) / max(baseCell_1 * 16.0f, 0.5f), 1.0f))), 0.0f, 6.0f));

    int3 _S47 = int3(floor(pos_0 / float3(max(baseCell_1 * exp2(float(lod_0)), 0.0010000000474974513f)) ));
    float3 an_0 = abs(n_4);
    float _S48 = an_0.x;

#line 238
    float _S49 = an_0.y;

#line 238
    bool _S50;

#line 238
    if(_S48 >= _S49)
    {

#line 238
        _S50 = _S48 >= (an_0.z);

#line 238
    }
    else
    {

#line 238
        _S50 = false;

#line 238
    }

#line 238
    uint nq_0;

#line 238
    if(_S50)
    {

#line 238
        if((n_4.x) >= 0.0f)
        {

#line 238
            nq_0 = 0U;

#line 238
        }
        else
        {

#line 238
            nq_0 = 1U;

#line 238
        }

#line 238
    }
    else
    {

#line 239
        if(_S49 >= (an_0.z))
        {

#line 239
            if((n_4.y) >= 0.0f)
            {

#line 239
                nq_0 = 2U;

#line 239
            }
            else
            {

#line 239
                nq_0 = 3U;

#line 239
            }

#line 239
        }
        else
        {

#line 240
            if((n_4.z) >= 0.0f)
            {

#line 240
                nq_0 = 4U;

#line 240
            }
            else
            {

#line 240
                nq_0 = 5U;

#line 240
            }

#line 239
        }

#line 238
    }


    uint _S51 = (as_type<uint>((_S47.x)));

#line 241
    uint _S52 = (as_type<uint>((_S47.y)));

#line 241
    uint _S53 = (as_type<uint>((_S47.z)));

#line 241
    uint h1_0 = pcgHash_0(((((_S51 * 73856093U) ^ (_S52 * 19349663U)) ^ (_S53 * 83492791U)) ^ (nq_0 * 2654435761U)) ^ (lod_0 * 40503U));



    *sig_0 = max(pcgHash_0(h1_0 ^ (_S51 * 2246822519U + _S52 * 3266489917U + _S53 * 668265263U + nq_0 * 374761393U + lod_0 * 97U)), 1U);
    return h1_0 & 262143U;
}

bool hashQuery_0(float3 pos_1, float3 n_5, float3 camOrg_1, float baseCell_2, float3 thread* outRad_1, KernelContext_0 thread* kernelContext_10)
{
    thread uint sig_1;
    uint _S54 = hashCell_0(pos_1, n_5, camOrg_1, baseCell_2, &sig_1);

#line 252
    uint probe_0 = 0U;
    for(;;)
    {

#line 253
        if(probe_0 < 4U)
        {
        }
        else
        {

#line 253
            break;
        }
        uint idx_0 = (_S54 + probe_0) & 262143U;
        uint device* _S55 = kernelContext_10->hashKeys_0+idx_0;

#line 256
        uint k_1 = *_S55;
        if((*_S55) == sig_1)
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

#line 253
        probe_0 = probe_0 + 1U;

#line 253
    }

#line 274
    *outRad_1 = float3(0.0f) ;
    return false;
}


#line 79
uint recvMask_0(uint inst_1, KernelContext_0 thread* kernelContext_11)
{

#line 79
    return kernelContext_11->lights_0[kernelContext_11->params_0[5U] * 16U + 5888U + 2U * inst_1];
}


#line 81
float iesFactor_0(uint po_0, float3 d_2, KernelContext_0 thread* kernelContext_12)
{
    uint n_6 = kernelContext_12->lights_0[po_0];
    if(n_6 == 0U)
    {

#line 85
        return 1.0f;
    }

#line 86
    float x_1 = clamp(acos(clamp(- d_2.y, -1.0f, 1.0f)) / 3.1415927410125732f, 0.0f, 1.0f) * float(n_6 - 1U);
    uint _S56 = min(uint(x_1), n_6 - 2U);

    return mix((as_type<float>((kernelContext_12->lights_0[po_0 + 1U + _S56]))), (as_type<float>((kernelContext_12->lights_0[po_0 + 2U + _S56]))), x_1 - float(_S56));
}


#line 20995 "hlsl.meta.slang"
struct RayDesc_0
{
    float3 Origin_0;
    float TMin_0;
    float3 Direction_0;
    float TMax_0;
};


#line 331 "shaders/aerion/gi_trace.slang"
float shadowTransmittanceGi_0(float3 o_4, float3 d_3, float tmax_0, KernelContext_0 thread* kernelContext_13)
{
    bool _S57 = kernelContext_13->params_0[9U] == 0U;

#line 333
    uint layer_0 = 0U;

#line 333
    float3 _S58 = o_4;

#line 333
    float _S59 = tmax_0;

#line 333
    float trans_0 = 1.0f;

    for(;;)
    {

#line 335
        if(layer_0 < 6U)
        {
        }
        else
        {

#line 335
            break;
        }
        thread RayDesc_0 ray_0;
        (&ray_0)->Origin_0 = _S58;
        (&ray_0)->Direction_0 = d_3;
        (&ray_0)->TMin_0 = 0.0f;
        (&ray_0)->TMax_0 = _S59;
        thread raytracing::intersection_query<raytracing::triangle_data, raytracing::instancing> q_0;
        (&q_0)->reset({ (ray_0.Origin_0), (ray_0.Direction_0), (ray_0.TMin_0), (ray_0.TMax_0) }, (kernelContext_13->scene_0), (255U), _slang_ray_flags_to_intersection_params((5U)));
        for(;;)
        {

#line 344
            bool _S60 = ((&q_0)->next());

#line 344
            if(_S60)
            {
            }
            else
            {

#line 344
                break;
            }

#line 344
        }
        uint _S61 = (_slang_committed_intersection_type_to_uint((&q_0)->get_committed_intersection_type()));

#line 345
        if(_S61 != 1U)
        {

#line 346
            return trans_0;
        }

#line 347
        if(_S57)
        {

#line 348
            return 0.0f;
        }

#line 349
        uint _S62 = ((&q_0)->get_committed_instance_id());

#line 349
        uint _S63 = ((&q_0)->get_committed_primitive_id());

#line 349
        float2 _S64 = ((&q_0)->get_committed_triangle_barycentric_coord());

#line 349
        float _S65 = opacityAtGi_0(_S62, _S63, _S64, kernelContext_13);
        float trans_1 = trans_0 * (1.0f - _S65);
        if(trans_1 < 0.0099999997764825821f)
        {

#line 352
            return 0.0f;
        }

#line 353
        float _S66 = ((&q_0)->get_committed_distance());

#line 353
        float adv_0 = _S66 + 9.9999997473787516e-05f;
        float3 _S67 = _S58 + d_3 * float3(adv_0) ;
        float _S68 = _S59 - adv_0;
        if(_S68 <= 0.0f)
        {

#line 357
            return trans_1;
        }

#line 335
        layer_0 = layer_0 + 1U;

#line 335
        _S58 = _S67;

#line 335
        _S59 = _S68;

#line 335
        trans_0 = trans_1;

#line 335
    }

#line 359
    return 0.0f;
}


#line 104
uint sampleAlias_0(float device* table_0, uint base_2, uint n_7, float u_1)
{
    float x_2 = u_1 * float(n_7);
    uint _S69 = min(uint(x_2), n_7 - 1U);

    uint _S70 = base_2 + 2U * _S69;

#line 109
    uint _S71;

#line 109
    if((x_2 - float(_S69)) < table_0[_S70])
    {

#line 109
        _S71 = _S69;

#line 109
    }
    else
    {

#line 109
        _S71 = (as_type<uint>((table_0[_S70 + 1U])));

#line 109
    }

#line 109
    return _S71;
}


#line 410
float3 shadeOpaqueHitIndirect_0(uint instIdx_1, float3 hitP_0, float3 nOut_0, float3 hitN_0, float3 hitAlb_0, float3 hitEm_0, float hitMetal_0, float3 cachedIndirect_0, bool includeEmission_0, uint seed_1, KernelContext_0 thread* kernelContext_14)
{

#line 422
    float3 _S72 = float3(0.0f) ;
    float3 shOrg_0 = hitP_0 + nOut_0 * float3(9.9999997473787516e-05f) ;

#line 423
    uint _S73 = recvMask_0(instIdx_1, kernelContext_14);



    uint _S74 = kernelContext_14->params_0[5U];

#line 427
    uint li_0 = 0U;

#line 427
    float3 directIrrOverPi_0 = _S72;
    for(;;)
    {

#line 428
        if(li_0 < _S74)
        {
        }
        else
        {

#line 428
            break;
        }
        uint o_5 = li_0 * 16U;
        uint kind_0 = kernelContext_14->lights_0[o_5];
        if(kind_0 == 3U)
        {

#line 433
            li_0 = li_0 + 1U;

#line 428
            continue;
        }

#line 434
        if((kernelContext_14->lights_0[o_5 + 14U] & _S73) == 0U)
        {

#line 435
            li_0 = li_0 + 1U;

#line 428
            continue;
        }

#line 436
        float3 col_0 = float3((as_type<float>((kernelContext_14->lights_0[o_5 + 1U]))), (as_type<float>((kernelContext_14->lights_0[o_5 + 2U]))), (as_type<float>((kernelContext_14->lights_0[o_5 + 3U])))) * float3((as_type<float>((kernelContext_14->lights_0[o_5 + 4U])))) ;
        float3 vec_0 = float3((as_type<float>((kernelContext_14->lights_0[o_5 + 5U]))), (as_type<float>((kernelContext_14->lights_0[o_5 + 6U]))), (as_type<float>((kernelContext_14->lights_0[o_5 + 7U]))));

#line 437
        float3 wi_0;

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
            float _S75 = max(dot(toL_0, toL_0), 9.99999997475242708e-07f);
            float dist_1 = sqrt(_S75);
            float3 wi_1 = toL_0 / float3(dist_1) ;
            float3 liRad_1 = col_0 / float3(_S75) ;
            uint _S76 = o_5 + 15U;

#line 454
            if(kernelContext_14->lights_0[_S76] != 0U)
            {

#line 454
                float _S77 = iesFactor_0(kernelContext_14->lights_0[_S76] - 1U, - wi_1, kernelContext_14);

#line 454
                wi_0 = liRad_1 * float3(_S77) ;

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

                float att_0 = saturate(dot(float3((as_type<float>((kernelContext_14->lights_0[o_5 + 8U]))), (as_type<float>((kernelContext_14->lights_0[o_5 + 9U]))), (as_type<float>((kernelContext_14->lights_0[o_5 + 10U])))), - wi_1) * (as_type<float>((kernelContext_14->lights_0[o_5 + 11U]))) + (as_type<float>((kernelContext_14->lights_0[o_5 + 12U]))));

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

#line 463
        float3 directIrrOverPi_1;
        if(c_0 > 0.0f)
        {

#line 464
            float _S78 = shadowTransmittanceGi_0(shOrg_0, wi_0, dist_0 * 0.99900001287460327f, kernelContext_14);


            if(_S78 > 0.0f)
            {

#line 467
                directIrrOverPi_1 = directIrrOverPi_0 + liRad_0 * float3((c_0 * _S78 / 3.1415927410125732f)) ;

#line 467
            }
            else
            {

#line 467
                directIrrOverPi_1 = directIrrOverPi_0;

#line 467
            }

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

#line 473
    uint emitterCount_0 = kernelContext_14->params_0[6U];
    if(emitterCount_0 > 0U)
    {

        float u1_1 = hash01_0(seed_1 + 29U);
        float u2_1 = hash01_0(seed_1 + 53U);

        uint e_0 = sampleAlias_0(kernelContext_14->emitCdf_0, 0U, emitterCount_0, hash01_0(seed_1 + 11U)) * 16U;
        if(((as_type<uint>((kernelContext_14->emitters_0[e_0 + 14U]))) & _S73) != 0U)
        {
            float3 a_1 = float3(kernelContext_14->emitters_0[e_0], kernelContext_14->emitters_0[e_0 + 1U], kernelContext_14->emitters_0[e_0 + 2U]);
            float3 b_3 = float3(kernelContext_14->emitters_0[e_0 + 3U], kernelContext_14->emitters_0[e_0 + 4U], kernelContext_14->emitters_0[e_0 + 5U]);
            float3 cTri_0 = float3(kernelContext_14->emitters_0[e_0 + 6U], kernelContext_14->emitters_0[e_0 + 7U], kernelContext_14->emitters_0[e_0 + 8U]);
            float3 le_0 = float3(kernelContext_14->emitters_0[e_0 + 9U], kernelContext_14->emitters_0[e_0 + 10U], kernelContext_14->emitters_0[e_0 + 11U]);
            float area_0 = kernelContext_14->emitters_0[e_0 + 12U];
            float _S79 = max(kernelContext_14->emitters_0[e_0 + 13U], 9.99999993922529029e-09f);

            float su_0 = sqrt(u1_1);

            float3 toL_1 = a_1 * float3((1.0f - su_0))  + b_3 * float3((su_0 * (1.0f - u2_1)))  + cTri_0 * float3((su_0 * u2_1))  - hitP_0;
            float _S80 = max(dot(toL_1, toL_1), 9.9999997473787516e-06f);
            float dist_2 = sqrt(_S80);
            float3 wi_2 = toL_1 / float3(dist_2) ;
            float cosi_1 = dot(hitN_0, wi_2);
            float cosl_0 = abs(dot(normalize(cross(b_3 - a_1, cTri_0 - a_1)), wi_2));

#line 497
            bool _S81;
            if(cosi_1 > 0.0f)
            {

#line 498
                _S81 = cosl_0 > 9.9999997473787516e-06f;

#line 498
            }
            else
            {

#line 498
                _S81 = false;

#line 498
            }

#line 498
            if(_S81)
            {

#line 498
                float _S82 = shadowTransmittanceGi_0(shOrg_0, wi_2, dist_2 * 0.99900001287460327f, kernelContext_14);


                if(_S82 > 0.0f)
                {

#line 501
                    directIrrOverPi_0 = directIrrOverPi_0 + le_0 * float3((area_0 * cosl_0 * cosi_1 * _S82 / (_S80 * _S79 * 3.1415927410125732f))) ;

#line 501
                }

#line 498
            }

#line 481
        }

#line 474
    }

#line 508
    float3 diffuseOut_0 = hitAlb_0 * float3((1.0f - hitMetal_0))  * (directIrrOverPi_0 + cachedIndirect_0);
    if(includeEmission_0)
    {

#line 509
        directIrrOverPi_0 = hitEm_0;

#line 509
    }
    else
    {

#line 509
        directIrrOverPi_0 = _S72;

#line 509
    }

#line 509
    return directIrrOverPi_0 + diffuseOut_0;
}

float3 shadeOpaqueHit_0(uint instIdx_2, float3 hitP_1, float3 nOut_1, float3 hitN_1, float3 hitAlb_1, float3 hitEm_1, float hitMetal_1, float3 camOrg_2, float baseCell_3, bool useHashCache_0, bool includeEmission_1, uint seed_2, KernelContext_0 thread* kernelContext_15)
{

#line 526
    thread float3 cachedIndirect_1 = float3(0.0f) ;
    if(useHashCache_0)
    {

#line 527
        bool _S83 = hashQuery_0(hitP_1, hitN_1, camOrg_2, baseCell_3, &cachedIndirect_1, kernelContext_15);

#line 527
    }

#line 527
    float3 _S84 = shadeOpaqueHitIndirect_0(instIdx_2, hitP_1, nOut_1, hitN_1, hitAlb_1, hitEm_1, hitMetal_1, cachedIndirect_1, includeEmission_1, seed_2, kernelContext_15);

    return _S84;
}


#line 536
float3 traceRtBounce_0(float3 origin_1, float3 dir_1, float3 camOrg_3, float baseCell_4, bool useHashCache_1, bool includeEmission_2, uint seed_3, KernelContext_0 thread* kernelContext_16)
{

#line 543
    bool hit_0;

    bool _S85 = kernelContext_16->params_0[9U] != 0U;



    float2 _S86 = float2(0.0f) ;

#line 549
    uint instIdx_3 = 0U;

#line 549
    uint prim_1 = 0U;

#line 549
    float2 bary_1 = _S86;

#line 549
    uint skip_0 = 0U;

#line 549
    float3 curO_0 = origin_1;

    for(;;)
    {

#line 551
        if(skip_0 < 6U)
        {
        }
        else
        {

#line 551
            hit_0 = false;

#line 551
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

#line 560
            bool _S87 = ((&q_1)->next());

#line 560
            if(_S87)
            {
            }
            else
            {

#line 560
                break;
            }

#line 560
        }
        uint _S88 = (_slang_committed_intersection_type_to_uint((&q_1)->get_committed_intersection_type()));

#line 561
        if(_S88 != 1U)
        {

#line 561
            hit_0 = false;
            break;
        }

#line 563
        uint instIdx_4 = ((&q_1)->get_committed_instance_id());
        uint prim_2 = ((&q_1)->get_committed_primitive_id());
        float2 bary_2 = ((&q_1)->get_committed_triangle_barycentric_coord());
        if(_S85)
        {

#line 566
            float _S89 = opacityAtGi_0(instIdx_4, prim_2, bary_2, kernelContext_16);


            if(_S89 < 0.05000000074505806f)
            {

#line 569
                hit_0 = true;

#line 569
            }
            else
            {

#line 569
                if(_S89 < 0.99000000953674316f)
                {

#line 569
                    hit_0 = (hash01_0(seed_3 + 311U + skip_0 * 37U)) > _S89;

#line 569
                }
                else
                {

#line 569
                    hit_0 = false;

#line 569
                }

#line 569
            }

#line 569
            if(hit_0)
            {
                float _S90 = ((&q_1)->get_committed_distance());

#line 571
                float3 curO_1 = curO_0 + dir_1 * float3((_S90 + 0.0010000000474974513f)) ;

#line 551
                uint _S91 = skip_0 + 1U;

#line 551
                instIdx_3 = instIdx_4;

#line 551
                prim_1 = prim_2;

#line 551
                bary_1 = bary_2;

#line 551
                skip_0 = _S91;

#line 551
                curO_0 = curO_1;

#line 551
                continue;
            }

#line 566
        }

#line 566
        hit_0 = true;

#line 566
        instIdx_3 = instIdx_4;

#line 566
        prim_1 = prim_2;

#line 566
        bary_1 = bary_2;

#line 576
        break;
    }

    if(!hit_0)
    {

#line 579
        bool hasEnv_0;

        if(kernelContext_16->params_0[7U] > 0U)
        {

#line 581
            hasEnv_0 = kernelContext_16->params_0[8U] > 0U;

#line 581
        }
        else
        {

#line 581
            hasEnv_0 = false;

#line 581
        }
        if(hasEnv_0)
        {

#line 582
            float3 _S92 = envRadiance_0(dir_1, kernelContext_16);

#line 582
            curO_0 = _S92;

#line 582
        }
        else
        {

#line 582
            float _S93 = pf_0(14U, kernelContext_16);

#line 582
            float _S94 = pf_0(15U, kernelContext_16);

#line 582
            float _S95 = pf_0(16U, kernelContext_16);

#line 582
            curO_0 = float3(_S93, _S94, _S95);

#line 582
        }

#line 582
        return curO_0;
    }
    uint inst_2 = instIdx_3 * 16U;
    uint vo_1 = kernelContext_16->instances_0[inst_2];
    uint tri_1 = kernelContext_16->instances_0[inst_2 + 1U] + 3U * prim_1;
    uint mi_1 = kernelContext_16->instances_0[inst_2 + 2U] * 32U;

    uint i0_0 = kernelContext_16->indices_0[tri_1] + vo_1;
    uint i1_0 = kernelContext_16->indices_0[tri_1 + 1U] + vo_1;
    uint i2_0 = kernelContext_16->indices_0[tri_1 + 2U] + vo_1;
    uint _S96 = inst_2 + 4U;

#line 592
    float3 _S97 = vertexPos_0(i0_0, kernelContext_16);

#line 592
    float3 _S98 = transformPoint_0(_S96, _S97, kernelContext_16);

#line 592
    float3 _S99 = vertexPos_0(i1_0, kernelContext_16);

#line 592
    float3 _S100 = transformPoint_0(_S96, _S99, kernelContext_16);

#line 592
    float3 _S101 = vertexPos_0(i2_0, kernelContext_16);

#line 592
    float3 _S102 = transformPoint_0(_S96, _S101, kernelContext_16);


    float b1_1 = bary_1.x;
    float b2_1 = bary_1.y;
    float b0_0 = 1.0f - b1_1 - b2_1;

#line 597
    float3 _S103 = float3(b0_0) ;

#line 597
    float3 _S104 = float3(b1_1) ;

#line 597
    float3 _S105 = float3(b2_1) ;
    float3 hitP_2 = _S103 * _S98 + _S104 * _S100 + _S105 * _S102;

    float3 ng_1 = normalize(cross(_S100 - _S98, _S102 - _S98));
    bool outside_0 = (dot(ng_1, dir_1)) <= 0.0f;

#line 601
    float3 nOut_2;
    if(outside_0)
    {

#line 602
        nOut_2 = ng_1;

#line 602
    }
    else
    {

#line 602
        nOut_2 = - ng_1;

#line 602
    }

#line 602
    float3 _S106 = vertexNormal_0(i0_0, kernelContext_16);

    float3 _S107 = _S103 * _S106;

#line 604
    float3 _S108 = vertexNormal_0(i1_0, kernelContext_16);

#line 604
    float3 _S109 = _S107 + _S104 * _S108;

#line 604
    float3 _S110 = vertexNormal_0(i2_0, kernelContext_16);

#line 604
    float3 nsObj_0 = _S109 + _S105 * _S110;

#line 604
    float3 ns_0;
    if((dot(nsObj_0, nsObj_0)) > 9.999999960041972e-13f)
    {

#line 605
        float3 _S111 = transformNormal_0(_S96, nsObj_0, kernelContext_16);

        float3 ns_1 = normalize(_S111);
        if((dot(ns_1, ng_1)) < 0.0f)
        {

#line 608
            ns_0 = - ns_1;

#line 608
        }
        else
        {

#line 608
            ns_0 = ns_1;

#line 608
        }

#line 605
    }
    else
    {

#line 605
        ns_0 = ng_1;

#line 605
    }

#line 605
    float3 hitN_2;

#line 611
    if(outside_0)
    {

#line 611
        hitN_2 = ns_0;

#line 611
    }
    else
    {

#line 611
        hitN_2 = - ns_0;

#line 611
    }

#line 611
    float3 _S112 = vertexNormal_0(i0_0, kernelContext_16);

#line 611
    float3 _S113 = transformNormal_0(_S96, _S112, kernelContext_16);

#line 611
    float3 _S114 = vertexNormal_0(i1_0, kernelContext_16);

#line 611
    float3 _S115 = transformNormal_0(_S96, _S114, kernelContext_16);

#line 611
    float3 _S116 = vertexNormal_0(i2_0, kernelContext_16);

#line 611
    float3 _S117 = transformNormal_0(_S96, _S116, kernelContext_16);

    float3 hitP_3 = shadingPointOffset_0(hitP_2, _S98, _S100, _S102, _S113, _S115, _S117, b1_1, b2_1, nOut_2);


    float3 hitAlb_2 = float3(kernelContext_16->materials_0[mi_1], kernelContext_16->materials_0[mi_1 + 1U], kernelContext_16->materials_0[mi_1 + 2U]);
    uint texBase_0 = uint(kernelContext_16->materials_0[mi_1 + 10U]);

#line 617
    float3 hitAlb_3;
    if(texBase_0 > 0U)
    {
        uint _S118 = 2U * i0_0;
        uint _S119 = 2U * i1_0;
        uint _S120 = 2U * i2_0;
        float2 uv_1 = float2(b0_0)  * float2(kernelContext_16->uvs_0[_S118], kernelContext_16->uvs_0[_S118 + 1U]) + float2(b1_1)  * float2(kernelContext_16->uvs_0[_S119], kernelContext_16->uvs_0[_S119 + 1U]) + float2(b2_1)  * float2(kernelContext_16->uvs_0[_S120], kernelContext_16->uvs_0[_S120 + 1U]);

#line 623
        hitAlb_3 = hitAlb_2 * (((&kernelContext_16->texHeap_0->textures_0)->data_0[texBase_0 - 1U]).sample((kernelContext_16->texHeap_0->linearSampler_0), (uv_1), level((2.0f)))).xyz;

#line 618
    }
    else
    {

#line 618
        hitAlb_3 = hitAlb_2;

#line 618
    }

#line 618
    float3 _S121 = shadeOpaqueHit_0(instIdx_3, hitP_3, nOut_2, hitN_2, hitAlb_3, float3(kernelContext_16->materials_0[mi_1 + 3U], kernelContext_16->materials_0[mi_1 + 4U], kernelContext_16->materials_0[mi_1 + 5U]), kernelContext_16->materials_0[mi_1 + 6U], camOrg_3, baseCell_4, useHashCache_1, includeEmission_2, seed_3, kernelContext_16);

#line 631
    return _S121;
}


#line 63
float lum_0(float3 c_1)
{

#line 63
    return dot(c_1, float3(0.2125999927520752f, 0.71520000696182251f, 0.072200000286102295f));
}


#line 820
float3 clampFirefly_0(float3 c_2, float maxRad_0)
{
    if(maxRad_0 <= 0.0f)
    {

#line 823
        return c_2;
    }

#line 824
    float l_1 = lum_0(c_2);

#line 824
    float3 _S122;
    if(l_1 > maxRad_0)
    {

#line 825
        _S122 = c_2 * float3((maxRad_0 / l_1)) ;

#line 825
    }
    else
    {

#line 825
        _S122 = c_2;

#line 825
    }

#line 825
    return _S122;
}


#line 278
void hashDeposit_0(float3 pos_2, float3 n_8, float3 camOrg_4, float baseCell_5, float3 rad_2, KernelContext_0 thread* kernelContext_17)
{

#line 278
    bool _S123;

    if(any(isnan(rad_2)))
    {

#line 280
        _S123 = true;

#line 280
    }
    else
    {

#line 280
        _S123 = any(isinf(rad_2));

#line 280
    }

#line 280
    if(_S123)
    {

#line 281
        return;
    }

#line 282
    thread uint sig_2;
    uint _S124 = hashCell_0(pos_2, n_8, camOrg_4, baseCell_5, &sig_2);

#line 283
    uint probe_1 = 0U;
    for(;;)
    {

#line 284
        if(probe_1 < 4U)
        {
        }
        else
        {

#line 284
            break;
        }
        uint idx_1 = (_S124 + probe_1) & 262143U;

        uint prev_0;
        {
        uint _metal_cas_comparand = 0U;
        atomic_compare_exchange_weak_explicit(((atomic_uint device*)(kernelContext_17->hashKeys_0+idx_1)), &_metal_cas_comparand, sig_2, memory_order_relaxed, memory_order_relaxed);
        prev_0 = _metal_cas_comparand;
        }

#line 289
        if(prev_0 == 0U)
        {

#line 289
            _S123 = true;

#line 289
        }
        else
        {

#line 289
            _S123 = prev_0 == sig_2;

#line 289
        }

#line 289
        if(_S123)
        {
            uint b_4 = idx_1 * 4U;
            uint _S125 = b_4 + 3U;
            if((*(kernelContext_17->hashAccum_0+_S125)) < 32768U)
            {
                float3 clamped_0 = clamp(rad_2, float3(0.0f) , float3(64.0f) );

                uint _S126 = atomic_fetch_add_explicit(((atomic_uint device*)(kernelContext_17->hashAccum_0+b_4)), uint(clamped_0.x * 1024.0f + 0.5f), memory_order_relaxed);
                uint _S127 = atomic_fetch_add_explicit(((atomic_uint device*)(kernelContext_17->hashAccum_0+(b_4 + 1U))), uint(clamped_0.y * 1024.0f + 0.5f), memory_order_relaxed);
                uint _S128 = atomic_fetch_add_explicit(((atomic_uint device*)(kernelContext_17->hashAccum_0+(b_4 + 2U))), uint(clamped_0.z * 1024.0f + 0.5f), memory_order_relaxed);
                uint _S129 = atomic_fetch_add_explicit(((atomic_uint device*)(kernelContext_17->hashAccum_0+_S125)), 1U, memory_order_relaxed);

#line 293
            }

#line 302
            return;
        }

#line 284
        probe_1 = probe_1 + 1U;

#line 284
    }

#line 305
    return;
}


#line 839
float evalGtao_0(uint2 tid_0, float3 p_2, float3 n_9, float depth_0, uint w_4, uint h_4, float aspect_3, float tanHalf_2, float3 camOrg_5, float aoRadius_0, float aoStrength_0, uint seed_4, KernelContext_0 thread* kernelContext_18)
{

#line 851
    bool _S130;

    if(aoStrength_0 <= 9.9999997473787516e-05f)
    {

#line 853
        _S130 = true;

#line 853
    }
    else
    {

#line 853
        _S130 = aoRadius_0 <= 9.9999997473787516e-05f;

#line 853
    }

#line 853
    if(_S130)
    {

#line 854
        return 1.0f;
    }

#line 855
    float pxRadius_0 = clamp(aoRadius_0 * float(h_4) / max(2.0f * tanHalf_2 * depth_0, 9.9999997473787516e-05f), 1.5f, 28.0f);
    if(pxRadius_0 < 1.5f)
    {

#line 857
        return 1.0f;
    }
    float _S131 = 1.0f / (aoRadius_0 * aoRadius_0);
    float _S132 = hash01_0(seed_4 + 503U);
    float _S133 = 0.64999997615814209f + 0.34999999403953552f * hash01_0(seed_4 + 547U);

#line 861
    uint s_4 = 0U;

#line 861
    float occSum_0 = 0.0f;

#line 866
    for(;;)
    {

#line 866
        if(s_4 < 4U)
        {
        }
        else
        {

#line 866
            break;
        }
        float phi_1 = (float(s_4) + _S132) * 0.78539818525314331f;
        float2 _S134 = float2(cos(phi_1), sin(phi_1));

#line 869
        float maxOccPos_0 = 0.0f;

#line 869
        float maxOccNeg_0 = 0.0f;

#line 869
        uint k_2 = 0U;



        for(;;)
        {

#line 873
            if(k_2 < 3U)
            {
            }
            else
            {

#line 873
                break;
            }


            float2 _S135 = float2(tid_0);

#line 877
            float2 _S136 = _S134 * float2(max(pxRadius_0 * STEP_FRACS_0[k_2] * _S133, 1.0f)) ;

#line 877
            int2 _S137 = int2(round(_S135 + _S136));
            int _S138 = _S137.x;

#line 878
            if(_S138 >= int(0))
            {

#line 878
                _S130 = _S138 < int(w_4);

#line 878
            }
            else
            {

#line 878
                _S130 = false;

#line 878
            }

#line 878
            bool _S139;

#line 878
            if(_S130)
            {

#line 878
                _S139 = (_S137.y) >= int(0);

#line 878
            }
            else
            {

#line 878
                _S139 = false;

#line 878
            }

#line 878
            bool _S140;

#line 878
            if(_S139)
            {

#line 878
                _S140 = (_S137.y) < int(h_4);

#line 878
            }
            else
            {

#line 878
                _S140 = false;

#line 878
            }

#line 878
            bool _S141;

#line 878
            float maxOccPos_1;

#line 878
            if(_S140)
            {
                int3 _S142 = int3(_S137, int(0));

#line 880
                float qZ_0 = ((kernelContext_18->curGuide_0).read(vec<uint,2>(((_S142)).xy), uint(((_S142)).z))).w;
                if(qZ_0 > 9.9999997473787516e-06f)
                {
                    thread float3 qCamD_0;

#line 883
                    float3 _S143 = pixelRayDir_0(float2(float(_S138) + 0.5f, float(_S137.y) + 0.5f), w_4, h_4, tanHalf_2, aspect_3, &qCamD_0, kernelContext_18);


                    float3 d_4 = camOrg_5 + _S143 * float3((qZ_0 / max(- qCamD_0.z, 9.9999997473787516e-06f)))  - p_2;
                    float d2_0 = dot(d_4, d_4);
                    float falloff_0 = saturate(1.0f - d2_0 * _S131);
                    if(falloff_0 > 0.0f)
                    {

#line 889
                        _S141 = d2_0 > 9.99999993922529029e-09f;

#line 889
                    }
                    else
                    {

#line 889
                        _S141 = false;

#line 889
                    }

#line 889
                    if(_S141)
                    {

#line 889
                        maxOccPos_1 = max(maxOccPos_0, saturate(dot(d_4, n_9) * rsqrt(d2_0) - 0.05000000074505806f) * falloff_0);

#line 889
                    }
                    else
                    {

#line 889
                        maxOccPos_1 = maxOccPos_0;

#line 889
                    }

#line 881
                }
                else
                {

#line 881
                    maxOccPos_1 = maxOccPos_0;

#line 881
                }

#line 878
            }
            else
            {

#line 878
                maxOccPos_1 = maxOccPos_0;

#line 878
            }

#line 897
            int2 _S144 = int2(round(_S135 - _S136));
            int _S145 = _S144.x;

#line 898
            if(_S145 >= int(0))
            {

#line 898
                _S141 = _S145 < int(w_4);

#line 898
            }
            else
            {

#line 898
                _S141 = false;

#line 898
            }

#line 898
            bool _S146;

#line 898
            if(_S141)
            {

#line 898
                _S146 = (_S144.y) >= int(0);

#line 898
            }
            else
            {

#line 898
                _S146 = false;

#line 898
            }

#line 898
            bool _S147;

#line 898
            if(_S146)
            {

#line 898
                _S147 = (_S144.y) < int(h_4);

#line 898
            }
            else
            {

#line 898
                _S147 = false;

#line 898
            }

#line 898
            float maxOccNeg_1;

#line 898
            if(_S147)
            {
                int3 _S148 = int3(_S144, int(0));

#line 900
                float qZ_1 = ((kernelContext_18->curGuide_0).read(vec<uint,2>(((_S148)).xy), uint(((_S148)).z))).w;
                if(qZ_1 > 9.9999997473787516e-06f)
                {
                    thread float3 qCamD_1;

#line 903
                    float3 _S149 = pixelRayDir_0(float2(float(_S145) + 0.5f, float(_S144.y) + 0.5f), w_4, h_4, tanHalf_2, aspect_3, &qCamD_1, kernelContext_18);


                    float3 d_5 = camOrg_5 + _S149 * float3((qZ_1 / max(- qCamD_1.z, 9.9999997473787516e-06f)))  - p_2;
                    float d2_1 = dot(d_5, d_5);
                    float falloff_1 = saturate(1.0f - d2_1 * _S131);

#line 908
                    bool _S150;
                    if(falloff_1 > 0.0f)
                    {

#line 909
                        _S150 = d2_1 > 9.99999993922529029e-09f;

#line 909
                    }
                    else
                    {

#line 909
                        _S150 = false;

#line 909
                    }

#line 909
                    if(_S150)
                    {

#line 909
                        maxOccNeg_1 = max(maxOccNeg_0, saturate(dot(d_5, n_9) * rsqrt(d2_1) - 0.05000000074505806f) * falloff_1);

#line 909
                    }
                    else
                    {

#line 909
                        maxOccNeg_1 = maxOccNeg_0;

#line 909
                    }

#line 901
                }
                else
                {

#line 901
                    maxOccNeg_1 = maxOccNeg_0;

#line 901
                }

#line 898
            }
            else
            {

#line 898
                maxOccNeg_1 = maxOccNeg_0;

#line 898
            }

#line 873
            uint _S151 = k_2 + 1U;

#line 873
            maxOccPos_0 = maxOccPos_1;

#line 873
            maxOccNeg_0 = maxOccNeg_1;

#line 873
            k_2 = _S151;

#line 873
        }

#line 917
        float occSum_1 = occSum_0 + (maxOccPos_0 + maxOccNeg_0);

#line 866
        s_4 = s_4 + 1U;

#line 866
        occSum_0 = occSum_1;

#line 866
    }

#line 921
    return pow(saturate(1.0f - occSum_0 * 0.18999999761581421f), aoStrength_0);
}


#line 829
float3 gtaoMultiBounce_0(float ao_0, float3 albedo_0)
{



    float3 _S152 = float3(ao_0) ;

#line 834
    return max(_S152, ((_S152 * (float3(2.0404000282287598f)  * albedo_0 - float3(0.33239999413490295f) ) + (float3(-4.795100212097168f)  * albedo_0 + float3(0.64170002937316895f) )) * _S152 + (float3(2.7551999092102051f)  * albedo_0 + float3(0.69029998779296875f) )) * _S152);
}


#line 157
float3 sampleGgxHalf_0(float3 n_10, float alpha_0, float u1_2, float u2_2)
{
    thread float3 t_5;

#line 159
    thread float3 b_5;
    basis_0(n_10, &t_5, &b_5);

    float cosTheta_0 = sqrt(max((1.0f - u1_2) / max(1.0f + (alpha_0 * alpha_0 - 1.0f) * u1_2, 9.9999997473787516e-06f), 0.0f));
    float sinTheta_0 = sqrt(max(1.0f - cosTheta_0 * cosTheta_0, 0.0f));
    float phi_2 = 6.2831854820251465f * u2_2;
    return normalize(t_5 * float3((sinTheta_0 * cos(phi_2)))  + b_5 * float3((sinTheta_0 * sin(phi_2)))  + n_10 * float3(cosTheta_0) );
}

float3 sampleGgxReflection_0(float3 wo_0, float3 n_11, float alpha_1, float u1_3, float u2_3)
{

    return normalize(reflect(- wo_0, sampleGgxHalf_0(n_11, alpha_1, u1_3, u2_3)));
}


#line 185
float3 schlick_0(float3 f0_0, float c_3)
{
    float m_0 = 1.0f - c_3;
    float m2_0 = m_0 * m_0;
    return f0_0 + (float3(1.0f)  - f0_0) * float3((m2_0 * m2_0 * m_0)) ;
}


#line 638
float3 traceSpecularChain_0(float3 curOrg_0, float3 curDir_0, float3 thr_0, float3 camOrg_6, float baseCell_6, bool useHashCache_2, uint seed_5, KernelContext_0 thread* kernelContext_19)
{

#line 645
    bool cacheHit_0;

    if(kernelContext_19->params_0[7U] > 0U)
    {

#line 647
        cacheHit_0 = kernelContext_19->params_0[8U] > 0U;

#line 647
    }
    else
    {

#line 647
        cacheHit_0 = false;

#line 647
    }

#line 647
    float _S153 = pf_0(14U, kernelContext_19);

#line 647
    float _S154 = pf_0(15U, kernelContext_19);

#line 647
    float _S155 = pf_0(16U, kernelContext_19);
    float3 _S156 = float3(_S153, _S154, _S155);

    bool _S157 = kernelContext_19->params_0[9U] != 0U;

#line 650
    float3 bgInc_0 = curDir_0;

#line 650
    uint bounce_0 = 0U;

#line 650
    float3 _S158 = curOrg_0;

#line 650
    float3 _S159 = thr_0;
    for(;;)
    {

#line 651
        if(bounce_0 < 8U)
        {
        }
        else
        {

#line 651
            break;
        }
        thread RayDesc_0 ray_2;
        (&ray_2)->Origin_0 = _S158;
        (&ray_2)->Direction_0 = bgInc_0;
        (&ray_2)->TMin_0 = 0.0f;
        (&ray_2)->TMax_0 = 1.00000001504746622e+30f;
        thread raytracing::intersection_query<raytracing::triangle_data, raytracing::instancing> q_2;
        (&q_2)->reset({ (ray_2.Origin_0), (ray_2.Direction_0), (ray_2.TMin_0), (ray_2.TMax_0) }, (kernelContext_19->scene_0), (255U), _slang_ray_flags_to_intersection_params((1U)));
        for(;;)
        {

#line 660
            bool _S160 = ((&q_2)->next());

#line 660
            if(_S160)
            {
            }
            else
            {

#line 660
                break;
            }

#line 660
        }

        uint _S161 = (_slang_committed_intersection_type_to_uint((&q_2)->get_committed_intersection_type()));

#line 662
        if(_S161 != 1U)
        {

#line 663
            if(cacheHit_0)
            {

#line 663
                float3 _S162 = envRadiance_0(bgInc_0, kernelContext_19);

#line 663
                bgInc_0 = _S162;

#line 663
            }
            else
            {

#line 663
                bgInc_0 = _S156;

#line 663
            }

#line 663
            return _S159 * bgInc_0;
        }
        uint instIdx_5 = ((&q_2)->get_committed_instance_id());
        uint prim_3 = ((&q_2)->get_committed_primitive_id());
        float2 bary_3 = ((&q_2)->get_committed_triangle_barycentric_coord());

#line 667
        bool _S163;
        if(_S157)
        {

#line 668
            float _S164 = opacityAtGi_0(instIdx_5, prim_3, bary_3, kernelContext_19);


            if(_S164 < 0.05000000074505806f)
            {

#line 671
                _S163 = true;

#line 671
            }
            else
            {

#line 671
                if(_S164 < 0.99000000953674316f)
                {

#line 671
                    _S163 = (hash01_0(seed_5 + 401U + bounce_0 * 53U)) > _S164;

#line 671
                }
                else
                {

#line 671
                    _S163 = false;

#line 671
                }

#line 671
            }

#line 671
            if(_S163)
            {
                float _S165 = ((&q_2)->get_committed_distance());

#line 673
                _S158 = _S158 + bgInc_0 * float3((_S165 + 0.0010000000474974513f)) ;
                bounce_0 = bounce_0 + 1U;

#line 651
                continue;
            }

#line 668
        }

#line 677
        uint inst_3 = instIdx_5 * 16U;
        uint vo_2 = kernelContext_19->instances_0[inst_3];
        uint tri_2 = kernelContext_19->instances_0[inst_3 + 1U] + 3U * prim_3;
        uint mi_2 = kernelContext_19->instances_0[inst_3 + 2U] * 32U;

        uint i0_1 = kernelContext_19->indices_0[tri_2] + vo_2;
        uint i1_1 = kernelContext_19->indices_0[tri_2 + 1U] + vo_2;
        uint i2_1 = kernelContext_19->indices_0[tri_2 + 2U] + vo_2;
        uint _S166 = inst_3 + 4U;

#line 685
        float3 _S167 = vertexPos_0(i0_1, kernelContext_19);

#line 685
        float3 _S168 = transformPoint_0(_S166, _S167, kernelContext_19);

#line 685
        float3 _S169 = vertexPos_0(i1_1, kernelContext_19);

#line 685
        float3 _S170 = transformPoint_0(_S166, _S169, kernelContext_19);

#line 685
        float3 _S171 = vertexPos_0(i2_1, kernelContext_19);

#line 685
        float3 _S172 = transformPoint_0(_S166, _S171, kernelContext_19);


        float b1_2 = bary_3.x;
        float b2_2 = bary_3.y;
        float b0_1 = 1.0f - b1_2 - b2_2;

#line 690
        float3 _S173 = float3(b0_1) ;

#line 690
        float3 _S174 = float3(b1_2) ;

#line 690
        float3 _S175 = float3(b2_2) ;
        float3 hitP_4 = _S173 * _S168 + _S174 * _S170 + _S175 * _S172;

        float3 ng_2 = normalize(cross(_S170 - _S168, _S172 - _S168));
        bool outside_1 = (dot(ng_2, bgInc_0)) <= 0.0f;

#line 694
        float3 ngFace_0;
        if(outside_1)
        {

#line 695
            ngFace_0 = ng_2;

#line 695
        }
        else
        {

#line 695
            ngFace_0 = - ng_2;

#line 695
        }

#line 695
        float3 _S176 = vertexNormal_0(i0_1, kernelContext_19);

        float3 _S177 = _S173 * _S176;

#line 697
        float3 _S178 = vertexNormal_0(i1_1, kernelContext_19);

#line 697
        float3 _S179 = _S177 + _S174 * _S178;

#line 697
        float3 _S180 = vertexNormal_0(i2_1, kernelContext_19);

#line 697
        float3 nsObj_1 = _S179 + _S175 * _S180;

#line 697
        float3 ns_2;
        if((dot(nsObj_1, nsObj_1)) > 9.999999960041972e-13f)
        {

#line 698
            float3 _S181 = transformNormal_0(_S166, nsObj_1, kernelContext_19);

            float3 ns_3 = normalize(_S181);
            if((dot(ns_3, ng_2)) < 0.0f)
            {

#line 701
                ns_2 = - ns_3;

#line 701
            }
            else
            {

#line 701
                ns_2 = ns_3;

#line 701
            }

#line 698
        }
        else
        {

#line 698
            ns_2 = ng_2;

#line 698
        }

#line 698
        float3 nFace_0;

#line 704
        if(outside_1)
        {

#line 704
            nFace_0 = ns_2;

#line 704
        }
        else
        {

#line 704
            nFace_0 = - ns_2;

#line 704
        }

        float3 hitAlb_4 = float3(kernelContext_19->materials_0[mi_2], kernelContext_19->materials_0[mi_2 + 1U], kernelContext_19->materials_0[mi_2 + 2U]);
        uint texBase_1 = uint(kernelContext_19->materials_0[mi_2 + 10U]);

#line 707
        float3 hitAlb_5;
        if(texBase_1 > 0U)
        {
            uint _S182 = 2U * i0_1;
            uint _S183 = 2U * i1_1;
            uint _S184 = 2U * i2_1;
            float2 uv_2 = float2(b0_1)  * float2(kernelContext_19->uvs_0[_S182], kernelContext_19->uvs_0[_S182 + 1U]) + float2(b1_2)  * float2(kernelContext_19->uvs_0[_S183], kernelContext_19->uvs_0[_S183 + 1U]) + float2(b2_2)  * float2(kernelContext_19->uvs_0[_S184], kernelContext_19->uvs_0[_S184 + 1U]);

#line 713
            hitAlb_5 = hitAlb_4 * (((&kernelContext_19->texHeap_0->textures_0)->data_0[texBase_1 - 1U]).sample((kernelContext_19->texHeap_0->linearSampler_0), (uv_2), level((2.0f)))).xyz;

#line 708
        }
        else
        {

#line 708
            hitAlb_5 = hitAlb_4;

#line 708
        }

#line 718
        float3 hitEm_2 = float3(kernelContext_19->materials_0[mi_2 + 3U], kernelContext_19->materials_0[mi_2 + 4U], kernelContext_19->materials_0[mi_2 + 5U]);
        float hitMetal_2 = kernelContext_19->materials_0[mi_2 + 6U];
        float hitRough_0 = kernelContext_19->materials_0[mi_2 + 7U];
        float hitTrans_0 = kernelContext_19->materials_0[mi_2 + 8U];
        float _S185 = max(kernelContext_19->materials_0[mi_2 + 9U], 1.0010000467300415f);
        uint bSeed_0 = seed_5 + bounce_0 * 97U;


        if(hitTrans_0 > 0.0099999997764825821f)
        {

#line 726
            _S163 = (hash01_0(bSeed_0 + 19U)) < (hitTrans_0 * (1.0f - hitMetal_2));

#line 726
        }
        else
        {

#line 726
            _S163 = false;

#line 726
        }

#line 726
        bool _S186;

#line 726
        float3 hHit_0;

#line 726
        float3 hHit_1;

#line 726
        if(_S163)
        {

#line 726
            float eta_1;

            if(outside_1)
            {

#line 728
                eta_1 = _S185;

#line 728
            }
            else
            {

#line 728
                eta_1 = 1.0f / _S185;

#line 728
            }
            float3 woHit_0 = - bgInc_0;

            if(hitRough_0 > 0.019999999552965164f)
            {

#line 731
                hHit_0 = sampleGgxHalf_0(nFace_0, max(hitRough_0 * hitRough_0, 0.0010000000474974513f), hash01_0(bSeed_0 + 31U), hash01_0(bSeed_0 + 47U));

#line 731
            }
            else
            {

#line 731
                hHit_0 = nFace_0;

#line 731
            }

            if((dot(woHit_0, hHit_0)) <= 0.0f)
            {

#line 733
                hHit_1 = nFace_0;

#line 733
            }
            else
            {

#line 733
                hHit_1 = hHit_0;

#line 733
            }

            float _S187 = max(dot(woHit_0, hHit_1), 9.9999997473787516e-05f);
            float fHit_0 = fresnelDielectric_0(_S187, eta_1);
            float rHit_0 = 1.0f / eta_1;
            float _S188 = rHit_0 * rHit_0;

#line 738
            float kHit_0 = 1.0f - _S188 * (1.0f - _S187 * _S187);

            if(kHit_0 <= 0.0f)
            {

#line 740
                _S186 = true;

#line 740
            }
            else
            {

#line 740
                _S186 = (hash01_0(bSeed_0 + 67U)) < fHit_0;

#line 740
            }

#line 740
            float3 refl_0;

#line 740
            float3 _S189;

#line 740
            float3 _S190;

#line 740
            if(_S186)
            {
                float3 refl_1 = normalize(reflect(bgInc_0, hHit_1));
                if((dot(refl_1, ngFace_0)) <= 0.0f)
                {

#line 743
                    refl_0 = normalize(reflect(bgInc_0, ngFace_0));

#line 743
                }
                else
                {

#line 743
                    refl_0 = refl_1;

#line 743
                }

#line 743
                _S189 = hitP_4 + ngFace_0 * float3(0.0010000000474974513f) ;

#line 743
                _S190 = _S159;

#line 740
            }
            else
            {

#line 750
                float3 _S191 = - woHit_0 * float3(rHit_0) ;

#line 750
                float3 refr_0 = normalize(_S191 + float3((rHit_0 * _S187 - sqrt(kHit_0)))  * hHit_1);
                if((dot(refr_0, ngFace_0)) >= 0.0f)
                {
                    float _S192 = max(dot(woHit_0, ngFace_0), 9.9999997473787516e-05f);
                    float kG_0 = 1.0f - _S188 * (1.0f - _S192 * _S192);
                    if(kG_0 <= 0.0f)
                    {

                        float3 _S193 = hitP_4 + ngFace_0 * float3(0.0010000000474974513f) ;

#line 758
                        bgInc_0 = normalize(reflect(bgInc_0, ngFace_0));

#line 758
                        _S158 = _S193;
                        bounce_0 = bounce_0 + 1U;

#line 651
                        continue;
                    }

#line 651
                    refl_0 = normalize(_S191 + float3((rHit_0 * _S192 - sqrt(kG_0)))  * ngFace_0);

#line 751
                }
                else
                {

#line 751
                    refl_0 = refr_0;

#line 751
                }

#line 765
                float3 _S194 = _S159 * (hitAlb_5 * float3(_S188) );

#line 765
                _S189 = hitP_4 - ngFace_0 * float3(0.0010000000474974513f) ;

#line 765
                _S190 = _S194;

#line 740
            }

#line 740
            bgInc_0 = refl_0;

#line 740
            _S158 = _S189;

#line 740
            _S159 = _S190;

#line 767
            bounce_0 = bounce_0 + 1U;

#line 651
            continue;
        }

#line 771
        if(hitMetal_2 > 0.69999998807907104f)
        {

#line 771
            _S186 = hitRough_0 < 0.34999999403953552f;

#line 771
        }
        else
        {

#line 771
            _S186 = false;

#line 771
        }

#line 771
        bool _S195;

#line 771
        if(_S186)
        {

#line 771
            _S195 = bounce_0 < 7U;

#line 771
        }
        else
        {

#line 771
            _S195 = false;

#line 771
        }

#line 771
        if(_S195)
        {
            float3 woHit_1 = - bgInc_0;

            if(hitRough_0 > 0.019999999552965164f)
            {

#line 775
                hHit_0 = sampleGgxHalf_0(nFace_0, max(hitRough_0 * hitRough_0, 0.0010000000474974513f), hash01_0(bSeed_0 + 31U), hash01_0(bSeed_0 + 47U));

#line 775
            }
            else
            {

#line 775
                hHit_0 = nFace_0;

#line 775
            }

            float3 refl_2 = normalize(reflect(bgInc_0, hHit_0));
            if((dot(refl_2, ngFace_0)) <= 0.0f)
            {

#line 778
                hHit_1 = normalize(reflect(bgInc_0, ngFace_0));

#line 778
            }
            else
            {

#line 778
                hHit_1 = refl_2;

#line 778
            }

            float3 _S196 = _S159 * schlick_0(hitAlb_5, max(dot(woHit_1, hHit_0), 0.0f));

            float3 _S197 = hitP_4 + ngFace_0 * float3(0.0010000000474974513f) ;

#line 782
            bgInc_0 = hHit_1;

#line 782
            _S158 = _S197;

#line 782
            _S159 = _S196;
            bounce_0 = bounce_0 + 1U;

#line 651
            continue;
        }

#line 651
        float3 _S198 = vertexNormal_0(i0_1, kernelContext_19);

#line 651
        float3 _S199 = transformNormal_0(_S166, _S198, kernelContext_19);

#line 651
        float3 _S200 = vertexNormal_0(i1_1, kernelContext_19);

#line 651
        float3 _S201 = transformNormal_0(_S166, _S200, kernelContext_19);

#line 651
        float3 _S202 = vertexNormal_0(i2_1, kernelContext_19);

#line 651
        float3 _S203 = transformNormal_0(_S166, _S202, kernelContext_19);

#line 788
        float3 hitP_5 = shadingPointOffset_0(hitP_4, _S168, _S170, _S172, _S199, _S201, _S203, b1_2, b2_2, ngFace_0);



        float3 _S204 = float3(0.0f) ;

#line 792
        thread float3 cachedIndirect_2 = _S204;
        if(useHashCache_2)
        {

#line 793
            bool _S205 = hashQuery_0(hitP_5, nFace_0, camOrg_6, baseCell_6, &cachedIndirect_2, kernelContext_19);

#line 793
            cacheHit_0 = _S205;

#line 793
        }
        else
        {

#line 793
            cacheHit_0 = false;

#line 793
        }
        bool _S206 = !cacheHit_0;

#line 794
        if(_S206)
        {

#line 794
            cacheHit_0 = true;

#line 794
        }
        else
        {

#line 794
            if(useHashCache_2)
            {

#line 794
                cacheHit_0 = (hash01_0(bSeed_0 + 71U)) < 0.25f;

#line 794
            }
            else
            {

#line 794
                cacheHit_0 = false;

#line 794
            }

#line 794
        }

#line 794
        if(cacheHit_0)
        {

#line 794
            float3 _S207 = traceRtBounce_0(hitP_5 + ngFace_0 * float3(0.0010000000474974513f) , cosineHemisphere_0(hash01_0(bSeed_0 + 79U), hash01_0(bSeed_0 + 83U), nFace_0), camOrg_6, baseCell_6, useHashCache_2, false, bSeed_0 + 89U, kernelContext_19);

#line 794
            float _S208 = pf_0(54U, kernelContext_19);

#line 800
            if(_S208 > 0.0f)
            {
                float l_2 = lum_0(_S207);
                if(l_2 > _S208)
                {

#line 803
                    bgInc_0 = _S207 * float3((_S208 / l_2)) ;

#line 803
                }
                else
                {

#line 803
                    bgInc_0 = _S207;

#line 803
                }

#line 800
            }
            else
            {

#line 800
                bgInc_0 = _S207;

#line 800
            }

#line 806
            float3 _S209 = max(bgInc_0, _S204);
            if(useHashCache_2)
            {

#line 807
                hashDeposit_0(hitP_5, nFace_0, camOrg_6, baseCell_6, _S209, kernelContext_19);

#line 807
            }

            if(_S206)
            {

#line 810
                cachedIndirect_2 = _S209;

#line 809
            }

#line 794
        }

#line 794
        float3 _S210 = shadeOpaqueHitIndirect_0(instIdx_5, hitP_5, ngFace_0, nFace_0, hitAlb_5, hitEm_2, hitMetal_2, cachedIndirect_2, true, bSeed_0 + 13U, kernelContext_19);

#line 812
        return _S159 * _S210;
    }



    return float3(0.0f) ;
}


#line 926
[[kernel]] void gi_trace(uint3 tid_1 [[thread_position_in_grid]], uint device* params_1 [[buffer(13)]], texture2d<uint, access::sample> curIds_1 [[texture(1)]], texture2d<float, access::sample> curGuide_1 [[texture(0)]], float device* albedoDepth_1 [[buffer(12)]], float device* materials_1 [[buffer(5)]], texture2d<float, access::read_write> texIndirectOut_1 [[texture(6)]], texture2d<float, access::sample> prevDirect_1 [[texture(2)]], texture2d<float, access::sample> prevIndirect_1 [[texture(3)]], texture2d<float, access::sample> prevSpec_1 [[texture(4)]], texture2d<float, access::sample> prevEmissive_1 [[texture(5)]], metal::raytracing::acceleration_structure<metal::raytracing::instancing> scene_1 [[buffer(1)]], uint device* instances_1 [[buffer(4)]], uint device* indices_1 [[buffer(3)]], float device* uvs_1 [[buffer(10)]], TexHeap_default_0 constant* texHeap_1 [[buffer(0)]], float device* envPixels_1 [[buffer(9)]], float device* positions_1 [[buffer(2)]], float device* vnormals_1 [[buffer(11)]], uint device* hashKeys_1 [[buffer(14)]], float device* hashRadiance_1 [[buffer(16)]], uint device* lights_1 [[buffer(6)]], float device* emitCdf_1 [[buffer(8)]], float device* emitters_1 [[buffer(7)]], uint device* hashAccum_1 [[buffer(15)]], texture2d<float, access::read_write> texSpecOut_1 [[texture(7)]], float device* beautyOut_1 [[buffer(17)]], float device* lightingOut_1 [[buffer(18)]])
{

#line 926
    thread KernelContext_0 kernelContext_20;

#line 926
    (&kernelContext_20)->params_0 = params_1;

#line 926
    (&kernelContext_20)->curIds_0 = curIds_1;

#line 926
    (&kernelContext_20)->curGuide_0 = curGuide_1;

#line 926
    (&kernelContext_20)->albedoDepth_0 = albedoDepth_1;

#line 926
    (&kernelContext_20)->materials_0 = materials_1;

#line 926
    (&kernelContext_20)->texIndirectOut_0 = texIndirectOut_1;

#line 926
    (&kernelContext_20)->prevDirect_0 = prevDirect_1;

#line 926
    (&kernelContext_20)->prevIndirect_0 = prevIndirect_1;

#line 926
    (&kernelContext_20)->prevSpec_0 = prevSpec_1;

#line 926
    (&kernelContext_20)->prevEmissive_0 = prevEmissive_1;

#line 926
    (&kernelContext_20)->scene_0 = scene_1;

#line 926
    (&kernelContext_20)->instances_0 = instances_1;

#line 926
    (&kernelContext_20)->indices_0 = indices_1;

#line 926
    (&kernelContext_20)->uvs_0 = uvs_1;

#line 926
    (&kernelContext_20)->texHeap_0 = texHeap_1;

#line 926
    (&kernelContext_20)->envPixels_0 = envPixels_1;

#line 926
    (&kernelContext_20)->positions_0 = positions_1;

#line 926
    (&kernelContext_20)->vnormals_0 = vnormals_1;

#line 926
    (&kernelContext_20)->hashKeys_0 = hashKeys_1;

#line 926
    (&kernelContext_20)->hashRadiance_0 = hashRadiance_1;

#line 926
    (&kernelContext_20)->lights_0 = lights_1;

#line 926
    (&kernelContext_20)->emitCdf_0 = emitCdf_1;

#line 926
    (&kernelContext_20)->emitters_0 = emitters_1;

#line 926
    (&kernelContext_20)->hashAccum_0 = hashAccum_1;

#line 926
    (&kernelContext_20)->texSpecOut_0 = texSpecOut_1;

#line 926
    (&kernelContext_20)->beautyOut_0 = beautyOut_1;

#line 926
    (&kernelContext_20)->lightingOut_0 = lightingOut_1;

    uint w_5 = params_1[0U];
    uint h_5 = params_1[1U];
    uint _S211 = tid_1.x;

#line 930
    bool useSS_0;

#line 930
    if(_S211 >= w_5)
    {

#line 930
        useSS_0 = true;

#line 930
    }
    else
    {

#line 930
        useSS_0 = (tid_1.y) >= h_5;

#line 930
    }

#line 930
    if(useSS_0)
    {

#line 931
        return;
    }
    uint2 _S212 = tid_1.xy;

#line 933
    int2 _S213 = int2(_S212);
    int3 _S214 = int3(_S213, int(0));

#line 934
    uint2 hid_0 = (((&kernelContext_20)->curIds_0).read(vec<uint,2>(((_S214)).xy), uint(((_S214)).z)).xy);
    uint _S215 = hid_0.x;

#line 935
    if(_S215 == 0U)
    {

#line 936
        return;
    }
    uint _S216 = tid_1.y;

#line 938
    uint pixel_0 = _S216 * w_5 + _S211;
    float4 guide_0 = (((&kernelContext_20)->curGuide_0).read(vec<uint,2>(((_S214)).xy), uint(((_S214)).z)));


    uint _S217 = 4U * pixel_0;

#line 942
    float depth_1 = (&kernelContext_20)->albedoDepth_0[_S217 + 3U];
    if(depth_1 <= 9.9999997473787516e-06f)
    {

#line 944
        return;
    }
    uint _S218 = max((&kernelContext_20)->params_0[48U], 1U);
    uint _S219 = max((&kernelContext_20)->params_0[49U], 1U);

#line 947
    float _S220 = pf_0(2U, &kernelContext_20);

    float aspect_4 = float(_S218) / float(_S219);

#line 949
    float _S221 = pf_0(50U, &kernelContext_20);

#line 949
    float _S222 = pf_0(51U, &kernelContext_20);

    if(_S218 == w_5)
    {

#line 951
        useSS_0 = _S219 == h_5;

#line 951
    }
    else
    {

#line 951
        useSS_0 = false;

#line 951
    }

#line 951
    uint2 vbufCoord_0;
    if(useSS_0)
    {

#line 952
        vbufCoord_0 = _S212;

#line 952
    }
    else
    {

#line 954
        uint _S223 = (_S211 * 2U + 1U) * _S218 / (2U * w_5);

#line 954
        uint _S224 = min(_S223, _S218 - 1U);
        uint _S225 = (_S216 * 2U + 1U) * _S219 / (2U * h_5);

#line 955
        vbufCoord_0 = uint2(_S224, min(_S225, _S219 - 1U));

#line 952
    }



    float2 pxRay_0 = float2(float(vbufCoord_0.x) + 0.5f - _S221, float(vbufCoord_0.y) + 0.5f - _S222);

#line 956
    float _S226 = pf_0(24U, &kernelContext_20);

#line 956
    float _S227 = pf_0(28U, &kernelContext_20);

#line 956
    float _S228 = pf_0(32U, &kernelContext_20);
    float3 camOrg_7 = float3(_S226, _S227, _S228);
    thread float3 camDir_1;

#line 958
    float3 _S229 = pixelRayDir_0(pxRay_0, _S218, _S219, _S220, aspect_4, &camDir_1, &kernelContext_20);


    float3 p_3 = camOrg_7 + _S229 * float3((depth_1 / max(- camDir_1.z, 9.9999997473787516e-05f))) ;
    float3 wo_1 = - _S229;
    float3 n_12 = normalize(guide_0.xyz);

#line 963
    float3 n_13;
    if((dot(wo_1, n_12)) < 0.0f)
    {

#line 964
        n_13 = - n_12;

#line 964
    }
    else
    {

#line 964
        n_13 = n_12;

#line 964
    }


    float3 albedo_1 = float3((&kernelContext_20)->albedoDepth_0[_S217], (&kernelContext_20)->albedoDepth_0[_S217 + 1U], (&kernelContext_20)->albedoDepth_0[_S217 + 2U]);

    uint mi_3 = (hid_0.y - 1U) * 32U;
    float metallic_0 = (&kernelContext_20)->materials_0[mi_3 + 6U];
    float rough_0 = (&kernelContext_20)->materials_0[mi_3 + 7U];
    float transmission_0 = (&kernelContext_20)->materials_0[mi_3 + 8U];
    float _S230 = max((&kernelContext_20)->materials_0[mi_3 + 9U], 1.0010000467300415f);
    float coat_0 = (&kernelContext_20)->materials_0[mi_3 + 15U];
    float volDensity_0 = (&kernelContext_20)->materials_0[mi_3 + 31U];
    float4 _S231 = (((&kernelContext_20)->texIndirectOut_0).read(vec<uint,2>(((_S213)).xy)));
    float giW_0 = _S231.w;

    uint giFlags_0 = (&kernelContext_20)->params_0[52U];
    if((giFlags_0 & 1U) != 0U)
    {

#line 980
        useSS_0 = (&kernelContext_20)->params_0[55U] != 0U;

#line 980
    }
    else
    {

#line 980
        useSS_0 = false;

#line 980
    }
    bool useSpec_0 = (giFlags_0 & 2U) != 0U;
    bool useCache_0 = (giFlags_0 & 4U) != 0U;
    bool useAo_0 = (giFlags_0 & 8U) != 0U;

#line 983
    float _S232 = pf_0(53U, &kernelContext_20);
    float _S233 = max(_S232, 0.019999999552965164f);

#line 984
    float _S234 = pf_0(54U, &kernelContext_20);

#line 984
    float _S235 = pf_0(56U, &kernelContext_20);

    float _S236 = max(_S235, 0.05000000074505806f);

#line 986
    float _S237 = pf_0(57U, &kernelContext_20);
    float aoStrength_1 = clamp(_S237, 0.0f, 2.0f);

    uint seed_6 = ((pixel_0 * 747796405U) ^ ((&kernelContext_20)->params_0[4U] * 2654435761U)) ^ 1337U;
    float3 giOrigin_0 = p_3 + n_13 * float3(max(_S233 * 0.05000000074505806f, 0.0020000000949949026f)) ;

    float _S238 = max(dot(wo_1, n_13), 9.9999997473787516e-05f);
    float fSel_0 = fresnelDielectric_0(_S238, _S230);
    float _S239 = 1.0f - metallic_0;

#line 994
    float kD_0 = _S239 * (1.0f - transmission_0) * (1.0f - fSel_0);



    float3 _S240 = float3(0.0f) ;
    bool _S241 = kD_0 > 0.0010000000474974513f;

#line 999
    bool ssrHit_0;

#line 999
    if(_S241)
    {

#line 999
        ssrHit_0 = giW_0 > 0.0010000000474974513f;

#line 999
    }
    else
    {

#line 999
        ssrHit_0 = false;

#line 999
    }

#line 999
    if(ssrHit_0)
    {

#line 999
        ssrHit_0 = volDensity_0 <= 0.0f;

#line 999
    }
    else
    {

#line 999
        ssrHit_0 = false;

#line 999
    }

#line 999
    float3 indirectDiffuse_0;

#line 999
    if(ssrHit_0)
    {


        float3 wiDiff_0 = cosineHemisphere_0(hash01_0(seed_6 + 1U), hash01_0(seed_6 + 7U), n_13);

        thread float3 incomingDiff_0 = _S240;

        if(useSS_0)
        {

#line 1007
            bool _S242 = screenSpaceTrace_0(giOrigin_0, wiDiff_0, float(w_5), float(h_5), aspect_4, _S220, _S233, false, hash01_0(seed_6 + 3U), &incomingDiff_0, &kernelContext_20);

#line 1007
            ssrHit_0 = _S242;

#line 1007
        }
        else
        {

#line 1007
            ssrHit_0 = false;

#line 1007
        }

#line 1012
        if(!ssrHit_0)
        {

#line 1012
            float3 _S243 = traceRtBounce_0(giOrigin_0, wiDiff_0, camOrg_7, _S233, useCache_0, false, seed_6 + 17U, &kernelContext_20);

            incomingDiff_0 = _S243;

#line 1012
        }



        incomingDiff_0 = clampFirefly_0(max(incomingDiff_0, _S240), _S234);



        if(useCache_0)
        {

#line 1020
            hashDeposit_0(p_3, n_13, camOrg_7, _S233, incomingDiff_0, &kernelContext_20);

#line 1020
        }

#line 1020
        indirectDiffuse_0 = float3(kD_0)  * albedo_1 * incomingDiff_0;

#line 999
    }
    else
    {

#line 999
        indirectDiffuse_0 = _S240;

#line 999
    }

#line 1025
    float sssMat_0 = (&kernelContext_20)->materials_0[mi_3 + 24U];

    if(sssMat_0 > 0.0010000000474974513f)
    {

#line 1027
        ssrHit_0 = _S241;

#line 1027
    }
    else
    {

#line 1027
        ssrHit_0 = false;

#line 1027
    }

#line 1027
    if(ssrHit_0)
    {

#line 1027
        ssrHit_0 = giW_0 > 0.0010000000474974513f;

#line 1027
    }
    else
    {

#line 1027
        ssrHit_0 = false;

#line 1027
    }

#line 1027
    if(ssrHit_0)
    {

#line 1027
        ssrHit_0 = volDensity_0 <= 0.0f;

#line 1027
    }
    else
    {

#line 1027
        ssrHit_0 = false;

#line 1027
    }

#line 1027
    float3 hT_0;

#line 1027
    float3 addedSpec_0;

#line 1027
    float3 indirectDiffuse_1;

#line 1027
    float gtao_0;

#line 1027
    if(ssrHit_0)
    {

        float3 _S244 = float3(0.0010000000474974513f) ;

#line 1030
        float3 aSss_0 = clamp(albedo_1, _S244, float3(0.99900001287460327f) );

        float3 sssDiffLen_0 = float3((&kernelContext_20)->materials_0[mi_3 + 25U], (&kernelContext_20)->materials_0[mi_3 + 26U], (&kernelContext_20)->materials_0[mi_3 + 27U]) * rsqrt(max(float3(1.0f)  - (float3(1.0f)  - exp(aSss_0 * (float3(-5.094059944152832f)  + aSss_0 * (float3(2.6118800640106201f)  - aSss_0 * float3(4.3180499076843262f) )))), float3(0.014999999664723873f) )) * float3(1.1499999761581421f) ;
        float _S245 = max(sssDiffLen_0.x, max(sssDiffLen_0.y, sssDiffLen_0.z));
        if(_S245 > 9.9999997473787516e-05f)
        {
            uint targetInst_0 = _S215 - 1U;

#line 1036
            uint _S246 = recvMask_0(targetInst_0, &kernelContext_20);

            uint _S247 = (&kernelContext_20)->params_0[5U];

#line 1038
            uint li_1 = 0U;
            for(;;)
            {

#line 1039
                if(li_1 < _S247)
                {
                }
                else
                {

#line 1039
                    break;
                }
                uint o_6 = li_1 * 16U;
                uint kind_1 = (&kernelContext_20)->lights_0[o_6];
                if(kind_1 == 3U)
                {

#line 1043
                    ssrHit_0 = true;

#line 1043
                }
                else
                {

#line 1043
                    ssrHit_0 = ((&kernelContext_20)->lights_0[o_6 + 14U] & _S246) == 0U;

#line 1043
                }

#line 1043
                if(ssrHit_0)
                {

#line 1043
                    indirectDiffuse_1 = indirectDiffuse_0;
                    li_1 = li_1 + 1U;

#line 1044
                    indirectDiffuse_0 = indirectDiffuse_1;

#line 1039
                    continue;
                }

#line 1045
                float3 col_1 = float3((as_type<float>(((&kernelContext_20)->lights_0[o_6 + 1U]))), (as_type<float>(((&kernelContext_20)->lights_0[o_6 + 2U]))), (as_type<float>(((&kernelContext_20)->lights_0[o_6 + 3U])))) * float3((as_type<float>(((&kernelContext_20)->lights_0[o_6 + 4U])))) ;
                float3 vec_1 = float3((as_type<float>(((&kernelContext_20)->lights_0[o_6 + 5U]))), (as_type<float>(((&kernelContext_20)->lights_0[o_6 + 6U]))), (as_type<float>(((&kernelContext_20)->lights_0[o_6 + 7U]))));



                if(kind_1 == 1U)
                {

#line 1050
                    hT_0 = - normalize(vec_1);

#line 1050
                    gtao_0 = 1.00000001504746622e+30f;

#line 1050
                    addedSpec_0 = col_1;

#line 1050
                }
                else
                {

#line 1058
                    float3 toL_2 = vec_1 - p_3;
                    float d2_2 = dot(toL_2, toL_2);
                    float dist_3 = sqrt(d2_2);
                    float3 wi_3 = toL_2 / float3(max(dist_3, 9.9999997473787516e-06f)) ;
                    float3 liRad_2 = col_1 / float3(max(d2_2, 9.9999997473787516e-05f)) ;
                    if(kind_1 == 2U)
                    {

                        float att_1 = saturate(dot(float3((as_type<float>(((&kernelContext_20)->lights_0[o_6 + 8U]))), (as_type<float>(((&kernelContext_20)->lights_0[o_6 + 9U]))), (as_type<float>(((&kernelContext_20)->lights_0[o_6 + 10U])))), - wi_3) * (as_type<float>(((&kernelContext_20)->lights_0[o_6 + 11U]))) + (as_type<float>(((&kernelContext_20)->lights_0[o_6 + 12U]))));

#line 1066
                        hT_0 = liRad_2 * float3((att_1 * att_1)) ;

#line 1063
                    }
                    else
                    {

#line 1063
                        hT_0 = liRad_2;

#line 1063
                    }

#line 1049
                    float3 _S248 = hT_0;

#line 1049
                    hT_0 = wi_3;

#line 1049
                    gtao_0 = dist_3;

#line 1049
                    addedSpec_0 = _S248;
                }

#line 1070
                if((dot(n_13, hT_0)) < 0.05000000074505806f)
                {

                    thread RayDesc_0 sr_0;
                    (&sr_0)->Origin_0 = p_3 - n_13 * float3(0.0040000001899898052f) ;
                    (&sr_0)->Direction_0 = hT_0;
                    (&sr_0)->TMin_0 = 0.0f;
                    (&sr_0)->TMax_0 = _S245 * 3.0f;
                    thread raytracing::intersection_query<raytracing::triangle_data, raytracing::instancing> sq_0;
                    (&sq_0)->reset({ (sr_0.Origin_0), (sr_0.Direction_0), (sr_0.TMin_0), (sr_0.TMax_0) }, ((&kernelContext_20)->scene_0), (255U), _slang_ray_flags_to_intersection_params((1U)));
                    for(;;)
                    {

#line 1080
                        bool _S249 = ((&sq_0)->next());

#line 1080
                        if(_S249)
                        {
                        }
                        else
                        {

#line 1080
                            break;
                        }

#line 1080
                    }
                    uint _S250 = (_slang_committed_intersection_type_to_uint((&sq_0)->get_committed_intersection_type()));

#line 1081
                    bool _S251;

#line 1081
                    if(_S250 == 1U)
                    {

#line 1081
                        uint _S252 = ((&sq_0)->get_committed_instance_id());

#line 1081
                        _S251 = _S252 == targetInst_0;

#line 1081
                    }
                    else
                    {

#line 1081
                        _S251 = false;

#line 1081
                    }

#line 1081
                    if(_S251)
                    {
                        float thick_0 = ((&sq_0)->get_committed_distance());
                        if(thick_0 > 0.0040000001899898052f)
                        {
                            uint ei_0 = targetInst_0 * 16U;
                            uint _S253 = (&kernelContext_20)->instances_0[ei_0 + 1U];

#line 1087
                            uint _S254 = ((&sq_0)->get_committed_primitive_id());

#line 1087
                            uint etri_0 = _S253 + 3U * _S254;
                            uint evo_0 = (&kernelContext_20)->instances_0[ei_0];
                            uint _S255 = ei_0 + 4U;

#line 1089
                            float3 _S256 = vertexPos_0((&kernelContext_20)->indices_0[etri_0] + evo_0, &kernelContext_20);

#line 1089
                            float3 _S257 = transformPoint_0(_S255, _S256, &kernelContext_20);

#line 1089
                            float3 _S258 = vertexPos_0((&kernelContext_20)->indices_0[etri_0 + 1U] + evo_0, &kernelContext_20);

#line 1089
                            float3 _S259 = transformPoint_0(_S255, _S258, &kernelContext_20);

#line 1089
                            float3 _S260 = vertexPos_0((&kernelContext_20)->indices_0[etri_0 + 2U] + evo_0, &kernelContext_20);

#line 1089
                            float3 _S261 = transformPoint_0(_S255, _S260, &kernelContext_20);


                            float3 nExit_0 = normalize(cross(_S259 - _S257, _S261 - _S257));
                            if((dot(hT_0, nExit_0)) > 0.0f)
                            {

#line 1093
                                float _S262 = shadowTransmittanceGi_0((&sr_0)->Origin_0 + hT_0 * float3(thick_0)  + nExit_0 * float3(0.0030000000260770321f) , hT_0, gtao_0 * 0.99900001287460327f, &kernelContext_20);



                                if(_S262 > 0.0f)
                                {

#line 1097
                                    indirectDiffuse_1 = indirectDiffuse_0 + float3(kD_0)  * albedo_1 / float3(3.1415927410125732f)  * float3(sssMat_0)  * exp(float3(- thick_0)  / max(sssDiffLen_0, _S244)) * float3(_S262)  * float3((0.30000001192092896f + 0.69999998807907104f * saturate(dot(nExit_0, hT_0))))  * addedSpec_0;

#line 1097
                                }
                                else
                                {

#line 1097
                                    indirectDiffuse_1 = indirectDiffuse_0;

#line 1097
                                }

#line 1093
                            }
                            else
                            {

#line 1093
                                indirectDiffuse_1 = indirectDiffuse_0;

#line 1093
                            }

#line 1084
                        }
                        else
                        {

#line 1084
                            indirectDiffuse_1 = indirectDiffuse_0;

#line 1084
                        }

#line 1081
                    }
                    else
                    {

#line 1081
                        indirectDiffuse_1 = indirectDiffuse_0;

#line 1081
                    }

#line 1070
                }
                else
                {

#line 1070
                    indirectDiffuse_1 = indirectDiffuse_0;

#line 1070
                }

#line 1039
                li_1 = li_1 + 1U;

#line 1039
                indirectDiffuse_0 = indirectDiffuse_1;

#line 1039
            }

#line 1039
            indirectDiffuse_1 = indirectDiffuse_0;

#line 1034
        }
        else
        {

#line 1034
            indirectDiffuse_1 = indirectDiffuse_0;

#line 1034
        }

#line 1027
    }
    else
    {

#line 1027
        indirectDiffuse_1 = indirectDiffuse_0;

#line 1027
    }

#line 1110
    float effAoStrength_0 = aoStrength_1 * (1.0f - 0.55000001192092896f * clamp(sssMat_0, 0.0f, 1.0f));
    if(useAo_0)
    {

#line 1111
        ssrHit_0 = effAoStrength_0 > 0.0010000000474974513f;

#line 1111
    }
    else
    {

#line 1111
        ssrHit_0 = false;

#line 1111
    }

#line 1111
    if(ssrHit_0)
    {

#line 1111
        ssrHit_0 = giW_0 > 0.0010000000474974513f;

#line 1111
    }
    else
    {

#line 1111
        ssrHit_0 = false;

#line 1111
    }

#line 1111
    if(ssrHit_0)
    {

#line 1111
        ssrHit_0 = volDensity_0 <= 0.0f;

#line 1111
    }
    else
    {

#line 1111
        ssrHit_0 = false;

#line 1111
    }
    if(ssrHit_0)
    {

#line 1112
        float _S263 = evalGtao_0(_S212, p_3, n_13, depth_1, w_5, h_5, aspect_4, _S220, camOrg_7, _S236, effAoStrength_0, seed_6, &kernelContext_20);

#line 1112
        gtao_0 = _S263;

#line 1112
    }
    else
    {

#line 1112
        gtao_0 = 1.0f;

#line 1112
    }

    bool _S264 = gtao_0 < 0.99900001287460327f;

#line 1114
    if(_S264)
    {

#line 1114
        indirectDiffuse_1 = indirectDiffuse_1 * gtaoMultiBounce_0(gtao_0, albedo_1);

#line 1114
    }

#line 1114
    float3 _S265 = float3(giW_0) ;



    float3 finalInd_0 = _S231.xyz + _S265 * indirectDiffuse_1;
    (&kernelContext_20)->texIndirectOut_0.write(float4(finalInd_0, 0.0f),_S212);



    float coatRough_0 = (&kernelContext_20)->materials_0[mi_3 + 16U];

#line 1123
    float effRough_0;
    if(coat_0 > 0.34999999403953552f)
    {

#line 1124
        effRough_0 = min(rough_0, coatRough_0);

#line 1124
    }
    else
    {

#line 1124
        effRough_0 = rough_0;

#line 1124
    }
    float _S266 = max(effRough_0 * effRough_0, 0.0010000000474974513f);
    if(useSpec_0)
    {

#line 1126
        if(rough_0 < 0.44999998807907104f)
        {

#line 1126
            ssrHit_0 = true;

#line 1126
        }
        else
        {

#line 1126
            ssrHit_0 = metallic_0 > 0.25f;

#line 1126
        }

#line 1126
        if(ssrHit_0)
        {

#line 1126
            ssrHit_0 = true;

#line 1126
        }
        else
        {

#line 1126
            ssrHit_0 = coat_0 > 0.10000000149011612f;

#line 1126
        }

#line 1126
        if(ssrHit_0)
        {

#line 1126
            ssrHit_0 = true;

#line 1126
        }
        else
        {

#line 1126
            ssrHit_0 = transmission_0 > 0.0099999997764825821f;

#line 1126
        }

#line 1126
    }
    else
    {

#line 1126
        ssrHit_0 = false;

#line 1126
    }

#line 1126
    if(ssrHit_0)
    {

        if(effRough_0 < 0.02500000037252903f)
        {

#line 1129
            hT_0 = normalize(reflect(- wo_1, n_13));

#line 1129
        }
        else
        {

#line 1129
            hT_0 = sampleGgxReflection_0(wo_1, n_13, _S266, hash01_0(seed_6 + 41U), hash01_0(seed_6 + 73U));

#line 1129
        }

        if((dot(hT_0, n_13)) > 0.0f)
        {
            thread float3 specRad_0 = _S240;

            if(useSS_0)
            {

#line 1135
                useSS_0 = transmission_0 < 0.05000000074505806f;

#line 1135
            }
            else
            {

#line 1135
                useSS_0 = false;

#line 1135
            }

#line 1135
            if(useSS_0)
            {

#line 1135
                bool _S267 = screenSpaceTrace_0(giOrigin_0, hT_0, float(w_5), float(h_5), aspect_4, _S220, _S233, true, hash01_0(seed_6 + 59U), &specRad_0, &kernelContext_20);

#line 1135
                ssrHit_0 = _S267;

#line 1135
            }
            else
            {

#line 1135
                ssrHit_0 = false;

#line 1135
            }

#line 1140
            if(!ssrHit_0)
            {

#line 1140
                float3 _S268 = traceSpecularChain_0(giOrigin_0, hT_0, float3(1.0f) , camOrg_7, _S233, useCache_0, seed_6 + 89U, &kernelContext_20);

                specRad_0 = _S268;

#line 1140
            }

#line 1145
            specRad_0 = clampFirefly_0(max(specRad_0, _S240), _S234);


            float3 F_0 = clamp(mix(float3(fSel_0) , schlick_0(albedo_1, _S238), float3(metallic_0) ) * float3((1.0f - rough_0 * 0.44999998807907104f))  + float3((coat_0 * fresnelDielectric_0(_S238, 1.5f) * (1.0f - coatRough_0 * 0.44999998807907104f))) , _S240, float3(1.0f) );

#line 1148
            float specAo_0;


            if(_S264)
            {

#line 1151
                specAo_0 = mix(1.0f, saturate(pow(_S238 + gtao_0, exp2(-16.0f * effRough_0 - 1.0f)) - 1.0f + gtao_0), clamp(aoStrength_1 * 0.64999997615814209f, 0.0f, 1.0f));

#line 1151
            }
            else
            {

#line 1151
                specAo_0 = 1.0f;

#line 1151
            }

#line 1151
            addedSpec_0 = F_0 * specRad_0 * float3(specAo_0) ;

#line 1131
        }
        else
        {

#line 1131
            addedSpec_0 = _S240;

#line 1131
        }

#line 1126
    }
    else
    {

#line 1126
        addedSpec_0 = _S240;

#line 1126
    }

#line 1158
    if(transmission_0 > 0.0010000000474974513f)
    {

#line 1158
        useSS_0 = metallic_0 < 0.99900001287460327f;

#line 1158
    }
    else
    {

#line 1158
        useSS_0 = false;

#line 1158
    }

#line 1158
    if(useSS_0)
    {

        if(rough_0 > 0.019999999552965164f)
        {

#line 1161
            hT_0 = sampleGgxHalf_0(n_13, _S266, hash01_0(seed_6 + 101U), hash01_0(seed_6 + 137U));

#line 1161
        }
        else
        {

#line 1161
            hT_0 = n_13;

#line 1161
        }

        if((dot(wo_1, hT_0)) <= 0.0f)
        {

#line 1163
            hT_0 = n_13;

#line 1163
        }

        float _S269 = max(dot(wo_1, hT_0), 9.9999997473787516e-05f);
        float fEntry_0 = fresnelDielectric_0(_S269, _S230);
        float r_4 = 1.0f / _S230;
        float _S270 = r_4 * r_4;

#line 1168
        float k_3 = 1.0f - _S270 * (1.0f - _S269 * _S269);
        if(k_3 > 0.0f)
        {
            float3 _S271 = - wo_1 * float3(r_4) ;

#line 1171
            float3 wiTrans_0 = normalize(_S271 + float3((r_4 * _S269 - sqrt(k_3)))  * hT_0);

#line 1171
            float3 wiTrans_1;
            if((dot(wiTrans_0, n_13)) >= 0.0f)
            {

#line 1172
                wiTrans_1 = normalize(_S271 + float3((r_4 * _S238 - sqrt(max(1.0f - _S270 * (1.0f - _S238 * _S238), 0.0f))))  * n_13);

#line 1172
            }
            else
            {

#line 1172
                wiTrans_1 = wiTrans_0;

#line 1172
            }

#line 1172
            float3 _S272 = traceSpecularChain_0(p_3 - n_13 * float3(max(_S233 * 0.019999999552965164f, 0.0020000000949949026f)) , wiTrans_1, albedo_1 * float3(_S239)  * float3(transmission_0)  * float3((1.0f - fEntry_0))  * float3(_S270) , camOrg_7, _S233, useCache_0, seed_6 + 193U, &kernelContext_20);

#line 1172
            addedSpec_0 = addedSpec_0 + clampFirefly_0(max(_S272, _S240), _S234);

#line 1169
        }

#line 1158
    }

#line 1186
    float3 finalSpecAdd_0 = _S265 * addedSpec_0;
    if(any(finalSpecAdd_0 > _S240))
    {
        float4 _S273 = (((&kernelContext_20)->texSpecOut_0).read(vec<uint,2>(((_S213)).xy)));
        (&kernelContext_20)->texSpecOut_0.write(float4(_S273.xyz + finalSpecAdd_0, _S273.w),_S212);

#line 1187
    }

#line 1194
    if((&kernelContext_20)->params_0[47U] == 0U)
    {
        uint _S274 = 3U * pixel_0;

#line 1196
        float device* _S275 = (&kernelContext_20)->beautyOut_0+_S274;

#line 1196
        float _S276 = finalSpecAdd_0.x;

#line 1196
        *_S275 = *_S275 + (giW_0 * indirectDiffuse_1.x + _S276);
        float device* _S277 = (&kernelContext_20)->beautyOut_0+(_S274 + 1U);

#line 1197
        float _S278 = finalSpecAdd_0.y;

#line 1197
        *_S277 = *_S277 + (giW_0 * indirectDiffuse_1.y + _S278);
        float device* _S279 = (&kernelContext_20)->beautyOut_0+(_S274 + 2U);

#line 1198
        float _S280 = finalSpecAdd_0.z;

#line 1198
        *_S279 = *_S279 + (giW_0 * indirectDiffuse_1.z + _S280);
        if((&kernelContext_20)->params_0[12U] != 0U)
        {
            uint lo_0 = 65U * pixel_0;
            *((&kernelContext_20)->lightingOut_0+(lo_0 + 3U)) = finalInd_0.x;
            *((&kernelContext_20)->lightingOut_0+(lo_0 + 4U)) = finalInd_0.y;
            *((&kernelContext_20)->lightingOut_0+(lo_0 + 5U)) = finalInd_0.z;
            float device* _S281 = (&kernelContext_20)->lightingOut_0+(lo_0 + 6U);

#line 1205
            *_S281 = *_S281 + _S276;
            float device* _S282 = (&kernelContext_20)->lightingOut_0+(lo_0 + 7U);

#line 1206
            *_S282 = *_S282 + _S278;
            float device* _S283 = (&kernelContext_20)->lightingOut_0+(lo_0 + 8U);

#line 1207
            *_S283 = *_S283 + _S280;

#line 1199
        }

#line 1194
    }

#line 1210
    return;
}

