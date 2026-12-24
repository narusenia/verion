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
            

#line 1105 "shaders/aerion/gi_trace.slang"
constant array<float, int(3)> STEP_FRACS_0 = { { 0.2199999988079071f, 0.55000001192092896f, 1.0f } };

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


#line 61 "shaders/aerion/gi_trace.slang"
struct KernelContext_0
{
    uint device* params_0;
    texture2d<uint, access::sample> curIds_0;
    texture2d<float, access::sample> curGuide_0;
    float device* albedoDepth_0;
    texture2d<float, access::read_write> texSpecOut_0;
    float device* materials_0;
    texture2d<float, access::read_write> texIndirectOut_0;
    uint device* lights_0;
    float device* curMotion_0;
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
    float device* emitCdf_0;
    float device* emitters_0;
    uint device* hashAccum_0;
    float device* beautyOut_0;
    float device* lightingOut_0;
};


#line 64
float pf_0(uint i_0, KernelContext_0 thread* kernelContext_0)
{

#line 64
    return (as_type<float>((kernelContext_0->params_0[i_0])));
}


#line 284
float3 pixelRayDir_0(float2 px_0, uint w_0, uint h_0, float t_0, float aspect_0, float3 thread* camDir_0, KernelContext_0 thread* kernelContext_1)
{
    float _S1 = 2.0f * px_0.x / float(w_0) - 1.0f;

#line 286
    float _S2 = pf_0(17U, kernelContext_1);

#line 286
    float u_0 = (_S1 + _S2) * aspect_0 * t_0;
    float _S3 = 1.0f - 2.0f * px_0.y / float(h_0);

#line 287
    float _S4 = pf_0(18U, kernelContext_1);
    *camDir_0 = normalize(float3(u_0, (_S3 + _S4) * t_0, -1.0f));
    thread float3 worldDir_0;

#line 289
    uint r_0 = 0U;
    for(;;)
    {

#line 290
        if(r_0 < 3U)
        {
        }
        else
        {

#line 290
            break;
        }
        uint o_0 = 21U + 4U * r_0;

#line 292
        uint _S5 = r_0;

#line 292
        float _S6 = pf_0(o_0, kernelContext_1);
        float _S7 = _S6 * (*camDir_0).x;

#line 293
        float _S8 = pf_0(o_0 + 1U, kernelContext_1);

#line 293
        float _S9 = _S7 + _S8 * (*camDir_0).y;

#line 293
        float _S10 = pf_0(o_0 + 2U, kernelContext_1);

#line 293
        worldDir_0[_S5] = _S9 + _S10 * (*camDir_0).z;

#line 290
        r_0 = r_0 + 1U;

#line 290
    }

#line 295
    return normalize(worldDir_0);
}


#line 266
float fresnelDielectric_0(float cosi_0, float eta_0)
{
    float s2_0 = (1.0f - cosi_0 * cosi_0) / (eta_0 * eta_0);
    if(s2_0 >= 1.0f)
    {

#line 270
        return 1.0f;
    }

#line 271
    float cost_0 = sqrt(max(1.0f - s2_0, 0.0f));
    float _S11 = eta_0 * cost_0;

#line 272
    float rs_0 = (cosi_0 - _S11) / (cosi_0 + _S11);
    float _S12 = eta_0 * cosi_0;

#line 273
    float rp_0 = (_S12 - cost_0) / (_S12 + cost_0);
    return 0.5f * (rs_0 * rs_0 + rp_0 * rp_0);
}


#line 81
float albedoAt_0(uint i_1, KernelContext_0 thread* kernelContext_2)
{

#line 81
    return (as_type<float>((kernelContext_2->lights_0[kernelContext_2->params_0[5U] * 16U + i_1])));
}

float ggxAlbedo_0(float cosO_0, float alpha_0, KernelContext_0 thread* kernelContext_3)
{
    float x_1 = clamp(cosO_0, 0.0f, 1.0f) * 31.0f;
    float y_0 = clamp(sqrt(alpha_0), 0.0f, 1.0f) * 31.0f;
    uint _S13 = min(uint(x_1), 30U);
    uint _S14 = min(uint(y_0), 30U);
    float fx_0 = x_1 - float(_S13);
    float fy_0 = y_0 - float(_S14);
    uint o_1 = _S14 * 32U + _S13;

#line 92
    float _S15 = albedoAt_0(o_1, kernelContext_3);

#line 92
    float _S16 = albedoAt_0(o_1 + 1U, kernelContext_3);
    float a_0 = mix(_S15, _S16, fx_0);
    uint _S17 = o_1 + 32U;

#line 94
    float _S18 = albedoAt_0(_S17, kernelContext_3);

#line 94
    float _S19 = albedoAt_0(_S17 + 1U, kernelContext_3);
    return mix(a_0, mix(_S18, _S19, fx_0), fy_0);
}


#line 105
float ignNoise_0(float2 p_0)
{
    return fract(52.982917785644531f * fract(dot(p_0, float2(0.067110560834407806f, 0.0058371499180793762f))));
}

float2 stBlueNoise2_0(uint2 px_1, uint frame_0, uint dim_0)
{
    float f_0 = float(frame_0 & 63U);
    float2 fp_0 = float2(px_1) + float2(f_0 * 5.5882377624511719f, f_0 * 1.6180340051651001f);
    float _S20 = float(dim_0);

    float n_0 = float((frame_0 + dim_0 * 13U) & 4095U);
    return float2(fract(ignNoise_0(fp_0 + float2(_S20 * 17.0f, _S20 * 31.0f)) + n_0 * 0.75487768650054932f), fract(ignNoise_0(fp_0 + float2(_S20 * 43.0f + 11.0f, _S20 * 23.0f + 7.0f)) + n_0 * 0.56984031200408936f));
}


#line 224
void basis_0(float3 n_1, float3 thread* t_1, float3 thread* b_0)
{
    float _S21 = n_1.z;

#line 226
    float s_0;

#line 226
    if(_S21 >= 0.0f)
    {

#line 226
        s_0 = 1.0f;

#line 226
    }
    else
    {

#line 226
        s_0 = -1.0f;

#line 226
    }
    float a_1 = -1.0f / (s_0 + _S21);
    float _S22 = n_1.x;

#line 228
    float _S23 = n_1.y;

#line 228
    float k_0 = _S22 * _S23 * a_1;
    *t_1 = float3(1.0f + s_0 * _S22 * _S22 * a_1, s_0 * k_0, - s_0 * _S22);
    *b_0 = float3(k_0, s_0 + _S23 * _S23 * a_1, - _S23);
    return;
}


#line 233
float3 cosineHemisphere_0(float u1_0, float u2_0, float3 n_2)
{
    float r_1 = sqrt(max(u1_0, 0.0f));
    float phi_0 = 6.2831854820251465f * u2_0;
    float x_2 = r_1 * cos(phi_0);
    float y_1 = r_1 * sin(phi_0);
    float z_0 = sqrt(max(1.0f - u1_0, 0.0f));
    thread float3 t_2;

#line 240
    thread float3 b_1;
    basis_0(n_2, &t_2, &b_1);
    return normalize(t_2 * float3(x_2)  + b_1 * float3(y_1)  + n_2 * float3(z_0) );
}


#line 299
bool projectCurScreen_0(float3 pWorld_0, float w_1, float h_1, float aspect_1, float tanHalf_0, float2 thread* px_2, float thread* linZ_0, KernelContext_0 thread* kernelContext_4)
{
    thread float3 pc_0;

#line 301
    uint r_2 = 0U;
    for(;;)
    {

#line 302
        if(r_2 < 3U)
        {
        }
        else
        {

#line 302
            break;
        }
        uint o_2 = 33U + 4U * r_2;

#line 304
        uint _S24 = r_2;

#line 304
        float _S25 = pf_0(o_2, kernelContext_4);
        float _S26 = _S25 * pWorld_0.x;

#line 305
        float _S27 = pf_0(o_2 + 1U, kernelContext_4);

#line 305
        float _S28 = _S26 + _S27 * pWorld_0.y;

#line 305
        float _S29 = pf_0(o_2 + 2U, kernelContext_4);

#line 305
        float _S30 = _S28 + _S29 * pWorld_0.z;

#line 305
        float _S31 = pf_0(o_2 + 3U, kernelContext_4);

#line 305
        pc_0[_S24] = _S30 + _S31;

#line 302
        r_2 = r_2 + 1U;

#line 302
    }

#line 307
    float _S32 = - pc_0.z;

#line 307
    *linZ_0 = _S32;
    if(_S32 <= 9.9999997473787516e-05f)
    {
        *px_2 = float2(-1.0f) ;
        return false;
    }

    float v_0 = pc_0.y / *linZ_0;
    float _S33 = pc_0.x / *linZ_0 / (aspect_1 * tanHalf_0);

#line 315
    float _S34 = pf_0(17U, kernelContext_4);

#line 315
    float ndcX_0 = _S33 - _S34;
    float _S35 = v_0 / tanHalf_0;

#line 316
    float _S36 = pf_0(18U, kernelContext_4);
    float _S37 = 0.5f * (ndcX_0 + 1.0f) * w_1;

#line 317
    *px_2 = float2(_S37, 0.5f * (1.0f - (_S35 - _S36)) * h_1);

#line 317
    bool _S38;
    if(_S37 >= 0.0f)
    {

#line 318
        _S38 = ((*px_2).x) < w_1;

#line 318
    }
    else
    {

#line 318
        _S38 = false;

#line 318
    }

#line 318
    if(_S38)
    {

#line 318
        _S38 = ((*px_2).y) >= 0.0f;

#line 318
    }
    else
    {

#line 318
        _S38 = false;

#line 318
    }

#line 318
    if(_S38)
    {

#line 318
        _S38 = ((*px_2).y) < h_1;

#line 318
    }
    else
    {

#line 318
        _S38 = false;

#line 318
    }

#line 318
    return _S38;
}


#line 469
bool screenSpaceTrace_0(float3 origin_0, float3 dir_0, float w_2, float h_2, float aspect_2, float tanHalf_1, float baseCell_0, bool includeEmissiveAndSpec_0, float jitter_0, float3 thread* outRad_0, KernelContext_0 thread* kernelContext_5)
{

#line 481
    *outRad_0 = float3(0.0f) ;

    float _S39 = max(baseCell_0 * 0.34999999403953552f, 0.019999999552965164f) * (0.5f + jitter_0);

    int _S40 = int(w_2);
    int _S41 = int(h_2);

#line 486
    float tPrev_0 = 0.0f;

#line 486
    uint s_1 = 0U;

#line 486
    float t_3 = _S39;
    for(;;)
    {

#line 487
        if(s_1 < 8U)
        {
        }
        else
        {

#line 487
            break;
        }

        thread float2 sp_0;
        thread float rayZ_0;

#line 491
        bool _S42 = projectCurScreen_0(origin_0 + dir_0 * float3(t_3) , w_2, h_2, aspect_2, tanHalf_1, &sp_0, &rayZ_0, kernelContext_5);
        if(!_S42)
        {

#line 493
            return false;
        }

#line 494
        int2 ip_0 = int2(int(sp_0.x), int(sp_0.y));
        int3 _S43 = int3(ip_0, int(0));
        if((((kernelContext_5->curIds_0).read(vec<uint,2>(((_S43)).xy), uint(((_S43)).z)).xy).x) != 0U)
        {
            float4 hG_0 = ((kernelContext_5->curGuide_0).read(vec<uint,2>(((_S43)).xy), uint(((_S43)).z)));

            float dz_0 = rayZ_0 - hG_0.w;
            float _S44 = max(t_3 * 0.34999999403953552f, baseCell_0 * 0.75f);

#line 501
            bool _S45;
            if(dz_0 > 0.0099999997764825821f)
            {

#line 502
                _S45 = dz_0 < _S44;

#line 502
            }
            else
            {

#line 502
                _S45 = false;

#line 502
            }

#line 502
            bool _S46;

#line 502
            if(_S45)
            {

#line 502
                _S46 = (dot(hG_0.xyz, dir_0)) < 0.15000000596046448f;

#line 502
            }
            else
            {

#line 502
                _S46 = false;

#line 502
            }

#line 502
            if(_S46)
            {

#line 502
                float lo_0 = tPrev_0;

#line 502
                float hi_0 = t_3;

#line 502
                int2 bestIp_0 = ip_0;

#line 502
                uint r_3 = 0U;

#line 508
                for(;;)
                {

#line 508
                    if(r_3 < 2U)
                    {
                    }
                    else
                    {

#line 508
                        break;
                    }
                    float mid_0 = 0.5f * (lo_0 + hi_0);
                    thread float2 msp_0;
                    thread float mZ_0;

#line 512
                    bool _S47 = projectCurScreen_0(origin_0 + dir_0 * float3(mid_0) , w_2, h_2, aspect_2, tanHalf_1, &msp_0, &mZ_0, kernelContext_5);
                    if(_S47)
                    {
                        int2 mip_0 = int2(int(msp_0.x), int(msp_0.y));
                        int3 _S48 = int3(mip_0, int(0));
                        if((((kernelContext_5->curIds_0).read(vec<uint,2>(((_S48)).xy), uint(((_S48)).z)).xy).x) != 0U)
                        {

                            if((mZ_0 - ((kernelContext_5->curGuide_0).read(vec<uint,2>(((_S48)).xy), uint(((_S48)).z))).w) > 0.004999999888241291f)
                            {

#line 520
                                hi_0 = mid_0;

#line 520
                                bestIp_0 = mip_0;



                                r_3 = r_3 + 1U;

#line 508
                                continue;
                            }

#line 517
                        }

#line 513
                    }

#line 513
                    lo_0 = mid_0;

#line 508
                    r_3 = r_3 + 1U;

#line 508
                }

#line 532
                int _S49 = bestIp_0.y;

#line 532
                int _S50 = bestIp_0.x;

#line 532
                uint hitPx_0 = uint(_S49) * uint(_S40) + uint(_S50);

#line 532
                float2 mv_0;

                if(kernelContext_5->params_0[3U] != 0U)
                {

#line 534
                    uint _S51 = 2U * hitPx_0;

#line 534
                    mv_0 = float2(kernelContext_5->curMotion_0[_S51], kernelContext_5->curMotion_0[_S51 + 1U]);

#line 534
                }
                else
                {

#line 534
                    mv_0 = float2(0.0f) ;

#line 534
                }

#line 539
                int3 _S52 = int3(bestIp_0, int(0));

#line 539
                int3 _S53 = int3(int2(clamp(int(round(float(_S50) + mv_0.x)), int(0), _S40 - int(1)), clamp(int(round(float(_S49) + mv_0.y)), int(0), _S41 - int(1))), int(0));

#line 539
                float3 rad_0 = ((kernelContext_5->prevDirect_0).read(vec<uint,2>(((_S52)).xy), uint(((_S52)).z))).xyz + ((kernelContext_5->prevIndirect_0).read(vec<uint,2>(((_S53)).xy), uint(((_S53)).z))).xyz;

#line 539
                float3 rad_1;
                if(includeEmissiveAndSpec_0)
                {

#line 540
                    rad_1 = rad_0 + (((kernelContext_5->prevSpec_0).read(vec<uint,2>(((_S53)).xy), uint(((_S53)).z))).xyz + ((kernelContext_5->prevEmissive_0).read(vec<uint,2>(((_S52)).xy), uint(((_S52)).z))).xyz);

#line 540
                }
                else
                {

#line 540
                    rad_1 = rad_0;

#line 540
                }

                *outRad_0 = rad_1;
                return true;
            }

#line 496
        }

#line 547
        float t_4 = t_3 * 1.5499999523162842f;

#line 487
        uint _S54 = s_1 + 1U;

#line 487
        tPrev_0 = t_3;

#line 487
        t_3 = t_4;

#line 487
        s_1 = _S54;

#line 487
    }

#line 549
    return false;
}


#line 412
float opacityAtGi_0(uint instIdx_0, uint prim_0, float2 bary_0, KernelContext_0 thread* kernelContext_6)
{
    uint inst_0 = instIdx_0 * 16U;
    uint mi_0 = kernelContext_6->instances_0[inst_0 + 2U] * 36U;
    float op_0 = kernelContext_6->materials_0[mi_0 + 22U];
    uint tex_0 = uint(kernelContext_6->materials_0[mi_0 + 23U]);

#line 417
    bool _S55;
    if(tex_0 > 0U)
    {

#line 418
        _S55 = op_0 > 0.0f;

#line 418
    }
    else
    {

#line 418
        _S55 = false;

#line 418
    }

#line 418
    float op_1;

#line 418
    if(_S55)
    {
        uint tri_0 = kernelContext_6->instances_0[inst_0 + 1U] + 3U * prim_0;
        uint vo_0 = kernelContext_6->instances_0[inst_0];



        uint _S56 = 2U * (kernelContext_6->indices_0[tri_0] + vo_0);

#line 425
        float2 uv0_0 = float2(kernelContext_6->uvs_0[_S56], kernelContext_6->uvs_0[_S56 + 1U]);
        uint _S57 = 2U * (kernelContext_6->indices_0[tri_0 + 1U] + vo_0);
        uint _S58 = 2U * (kernelContext_6->indices_0[tri_0 + 2U] + vo_0);
        float2 uv_0 = uv0_0 + float2(bary_0.x)  * (float2(kernelContext_6->uvs_0[_S57], kernelContext_6->uvs_0[_S57 + 1U]) - uv0_0) + float2(bary_0.y)  * (float2(kernelContext_6->uvs_0[_S58], kernelContext_6->uvs_0[_S58 + 1U]) - uv0_0);

#line 428
        op_1 = op_0 * (((&kernelContext_6->texHeap_0->textures_0)->data_0[tex_0 - 1U]).sample((kernelContext_6->texHeap_0->linearSampler_0), (uv_0), level((1.0f)))).x;

#line 418
    }
    else
    {

#line 418
        op_1 = op_0;

#line 418
    }

#line 433
    return clamp(op_1, 0.0f, 1.0f);
}


#line 69
uint pcgHash_0(uint v_1)
{
    uint state_0 = v_1 * 747796405U + 2891336453U;
    uint word_0 = ((state_0 >> ((state_0 >> 28U) + 4U)) ^ state_0) * 277803737U;
    return (word_0 >> 22U) ^ word_0;
}

float hash01_0(uint seed_0)
{
    return float((pcgHash_0(seed_0)) >> 8U) * 5.9604644775390625e-08f;
}


#line 143
float3 envTexel_0(uint i_2, uint j_0, KernelContext_0 thread* kernelContext_7)
{
    uint o_3 = 3U * (j_0 * kernelContext_7->params_0[7U] + i_2);
    return float3(kernelContext_7->envPixels_0[o_3], kernelContext_7->envPixels_0[o_3 + 1U], kernelContext_7->envPixels_0[o_3 + 2U]);
}

float3 envRadiance_0(float3 d_0, KernelContext_0 thread* kernelContext_8)
{
    uint w_3 = kernelContext_8->params_0[7U];
    uint h_3 = kernelContext_8->params_0[8U];


    float fx_1 = (atan2(d_0.x, - d_0.z) * 0.15915493667125702f + 0.5f) * float(w_3) - 0.5f;
    uint _S59 = h_3 - 1U;

#line 156
    float fy_1 = clamp(acos(clamp(d_0.y, -1.0f, 1.0f)) / 3.1415927410125732f * float(h_3) - 0.5f, 0.0f, float(_S59));

    int _S60 = int(w_3);

#line 158
    int _S61 = int(floor(fx_1)) % _S60;

#line 158
    int _S62 = (_S61 + _S60) % _S60;

#line 158
    uint x0_0 = uint(_S62);
    uint x1_0 = (x0_0 + 1U) % w_3;
    uint _S63 = min(uint(floor(fy_1)), _S59);
    uint _S64 = min(_S63 + 1U, _S59);
    float tx_0 = fract(fx_1);
    float ty_0 = fy_1 - float(_S63);

#line 163
    float3 _S65 = envTexel_0(x0_0, _S63, kernelContext_8);

#line 163
    float3 _S66 = envTexel_0(x1_0, _S63, kernelContext_8);
    float3 _S67 = float3(tx_0) ;

#line 164
    float3 c0_0 = mix(_S65, _S66, _S67);

#line 164
    float3 _S68 = envTexel_0(x0_0, _S64, kernelContext_8);

#line 164
    float3 _S69 = envTexel_0(x1_0, _S64, kernelContext_8);

    return mix(c0_0, mix(_S68, _S69, _S67), float3(ty_0) );
}


#line 177
struct InstXform_0
{
    float4 r0_0;
    float4 r1_0;
    float4 r2_0;
};


#line 191
InstXform_0 loadInstXform_0(uint base_0, KernelContext_0 thread* kernelContext_9)
{
    thread InstXform_0 xf_0;
    (&xf_0)->r0_0 = float4((as_type<float>((kernelContext_9->instances_0[base_0]))), (as_type<float>((kernelContext_9->instances_0[base_0 + 1U]))), (as_type<float>((kernelContext_9->instances_0[base_0 + 2U]))), (as_type<float>((kernelContext_9->instances_0[base_0 + 3U]))));
    (&xf_0)->r1_0 = float4((as_type<float>((kernelContext_9->instances_0[base_0 + 4U]))), (as_type<float>((kernelContext_9->instances_0[base_0 + 5U]))), (as_type<float>((kernelContext_9->instances_0[base_0 + 6U]))), (as_type<float>((kernelContext_9->instances_0[base_0 + 7U]))));
    (&xf_0)->r2_0 = float4((as_type<float>((kernelContext_9->instances_0[base_0 + 8U]))), (as_type<float>((kernelContext_9->instances_0[base_0 + 9U]))), (as_type<float>((kernelContext_9->instances_0[base_0 + 10U]))), (as_type<float>((kernelContext_9->instances_0[base_0 + 11U]))));
    return xf_0;
}


#line 66
float3 vertexPos_0(uint v_2, KernelContext_0 thread* kernelContext_10)
{

#line 66
    uint _S70 = 3U * v_2;

#line 66
    return float3(kernelContext_10->positions_0[_S70], kernelContext_10->positions_0[_S70 + 1U], kernelContext_10->positions_0[_S70 + 2U]);
}


#line 200
float3 xformPoint_0(const InstXform_0 thread* xf_1, float3 p_1)
{
    return float3(dot(xf_1->r0_0.xyz, p_1) + xf_1->r0_0.w, dot(xf_1->r1_0.xyz, p_1) + xf_1->r1_0.w, dot(xf_1->r2_0.xyz, p_1) + xf_1->r2_0.w);
}


#line 67
float3 vertexNormal_0(uint v_3, KernelContext_0 thread* kernelContext_11)
{

#line 67
    uint _S71 = 3U * v_3;

#line 67
    return float3(kernelContext_11->vnormals_0[_S71], kernelContext_11->vnormals_0[_S71 + 1U], kernelContext_11->vnormals_0[_S71 + 2U]);
}


#line 184
struct NormalXform_0
{
    float3 c0_1;
    float3 c1_0;
    float3 c2_0;
};


#line 208
NormalXform_0 makeNormalXform_0(const InstXform_0 thread* xf_2)
{
    float3 _S72 = xf_2->r1_0.xyz;

#line 210
    float3 _S73 = xf_2->r2_0.xyz;

#line 210
    float3 c0_2 = cross(_S72, _S73);
    float3 _S74 = xf_2->r0_0.xyz;

#line 211
    float s_2;

#line 211
    if((dot(_S74, c0_2)) < 0.0f)
    {

#line 211
        s_2 = -1.0f;

#line 211
    }
    else
    {

#line 211
        s_2 = 1.0f;

#line 211
    }
    thread NormalXform_0 nx_0;
    (&nx_0)->c0_1 = float3(s_2)  * c0_2;
    (&nx_0)->c1_0 = float3(s_2)  * cross(_S73, _S74);
    (&nx_0)->c2_0 = float3(s_2)  * cross(_S74, _S72);
    return nx_0;
}

float3 xformNormal_0(const NormalXform_0 thread* nx_1, float3 n_3)
{
    return float3(dot(nx_1->c0_1, n_3), dot(nx_1->c1_0, n_3), dot(nx_1->c2_0, n_3));
}


#line 11 "shaders/include/terminator.slang"
float3 terminatorLift_0(float3 d_1, float3 n_4)
{
    float l_0 = dot(n_4, n_4);
    if(l_0 < 9.99999968265522539e-21f)
    {

#line 15
        return float3(0.0f) ;
    }

#line 16
    float3 _S75 = n_4 * float3(rsqrt(l_0)) ;
    return float3(- min(dot(d_1, _S75), 0.0f))  * _S75;
}

float3 shadingPointOffset_0(float3 p_2, float3 p0_0, float3 p1_0, float3 p2_0, float3 n0_0, float3 n1_0, float3 n2_0, float b1_0, float b2_0, float3 ng_0)
{

#line 20
    float3 _S76 = float3((1.0f - b1_0 - b2_0)) ;

#line 20
    float3 _S77 = float3(b1_0) ;

#line 20
    float3 _S78 = float3(b2_0) ;

#line 20
    float s_3;



    if((dot(_S76 * n0_0 + _S77 * n1_0 + _S78 * n2_0, ng_0)) < 0.0f)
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
    return p_2 + _S76 * terminatorLift_0(p_2 - p0_0, float3(s_3)  * n0_0) + _S77 * terminatorLift_0(p_2 - p1_0, float3(s_3)  * n1_0) + _S78 * terminatorLift_0(p_2 - p2_0, float3(s_3)  * n2_0);
}


#line 341 "shaders/aerion/gi_trace.slang"
float hashCellSize_0(float3 pos_0, float3 camOrg_0, float baseCell_1)
{



    return max(baseCell_1 * exp2(float(uint(clamp(floor(log2(max(length(pos_0 - camOrg_0) / max(baseCell_1 * 16.0f, 0.5f), 1.0f))), 0.0f, 6.0f)))), 0.0010000000474974513f);
}


#line 322
uint hashCell_0(float3 pos_1, float3 n_5, float3 camOrg_1, float baseCell_2, uint thread* sig_0)
{


    uint lod_0 = uint(clamp(floor(log2(max(length(pos_1 - camOrg_1) / max(baseCell_2 * 16.0f, 0.5f), 1.0f))), 0.0f, 6.0f));

    int3 _S79 = int3(floor(pos_1 / float3(max(baseCell_2 * exp2(float(lod_0)), 0.0010000000474974513f)) ));
    float3 an_0 = abs(n_5);
    float _S80 = an_0.x;

#line 330
    float _S81 = an_0.y;

#line 330
    bool _S82;

#line 330
    if(_S80 >= _S81)
    {

#line 330
        _S82 = _S80 >= (an_0.z);

#line 330
    }
    else
    {

#line 330
        _S82 = false;

#line 330
    }

#line 330
    uint nq_0;

#line 330
    if(_S82)
    {

#line 330
        if((n_5.x) >= 0.0f)
        {

#line 330
            nq_0 = 0U;

#line 330
        }
        else
        {

#line 330
            nq_0 = 1U;

#line 330
        }

#line 330
    }
    else
    {

#line 331
        if(_S81 >= (an_0.z))
        {

#line 331
            if((n_5.y) >= 0.0f)
            {

#line 331
                nq_0 = 2U;

#line 331
            }
            else
            {

#line 331
                nq_0 = 3U;

#line 331
            }

#line 331
        }
        else
        {

#line 332
            if((n_5.z) >= 0.0f)
            {

#line 332
                nq_0 = 4U;

#line 332
            }
            else
            {

#line 332
                nq_0 = 5U;

#line 332
            }

#line 331
        }

#line 330
    }


    uint _S83 = (as_type<uint>((_S79.x)));

#line 333
    uint _S84 = (as_type<uint>((_S79.y)));

#line 333
    uint _S85 = (as_type<uint>((_S79.z)));

#line 333
    uint h1_0 = pcgHash_0(((((_S83 * 73856093U) ^ (_S84 * 19349663U)) ^ (_S85 * 83492791U)) ^ (nq_0 * 2654435761U)) ^ (lod_0 * 40503U));



    *sig_0 = max(pcgHash_0(h1_0 ^ (_S83 * 2246822519U + _S84 * 3266489917U + _S85 * 668265263U + nq_0 * 374761393U + lod_0 * 97U)), 1U);
    return h1_0 & 262143U;
}


#line 349
bool hashQuery_0(float3 pos_2, float3 n_6, float3 camOrg_2, float baseCell_3, float2 jitter2_0, float3 thread* outRad_1, KernelContext_0 thread* kernelContext_12)
{

    float cell_0 = hashCellSize_0(pos_2, camOrg_2, baseCell_3);
    thread float3 t_5;

#line 353
    thread float3 b_2;
    basis_0(n_6, &t_5, &b_2);

    thread uint sig_1;
    uint _S86 = hashCell_0(pos_2 + (t_5 * float3((jitter2_0.x - 0.5f))  + b_2 * float3((jitter2_0.y - 0.5f)) ) * float3((cell_0 * 0.75f)) , n_6, camOrg_2, baseCell_3, &sig_1);

#line 357
    uint probe_0 = 0U;
    for(;;)
    {

#line 358
        if(probe_0 < 4U)
        {
        }
        else
        {

#line 358
            break;
        }
        uint idx_0 = (_S86 + probe_0) & 262143U;
        uint device* _S87 = kernelContext_12->hashKeys_0+idx_0;

#line 361
        uint k_1 = *_S87;
        if((*_S87) == sig_1)
        {
            uint bOff_0 = idx_0 * 4U;
            if(kernelContext_12->hashRadiance_0[bOff_0 + 3U] > 0.05000000074505806f)
            {
                *outRad_1 = float3(kernelContext_12->hashRadiance_0[bOff_0], kernelContext_12->hashRadiance_0[bOff_0 + 1U], kernelContext_12->hashRadiance_0[bOff_0 + 2U]);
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

#line 358
        probe_0 = probe_0 + 1U;

#line 358
    }

#line 379
    *outRad_1 = float3(0.0f) ;
    return false;
}


#line 20995 "hlsl.meta.slang"
struct RayDesc_0
{
    float3 Origin_0;
    float TMin_0;
    float3 Direction_0;
    float TMax_0;
};


#line 436 "shaders/aerion/gi_trace.slang"
float shadowTransmittanceGi_0(float3 o_4, float3 d_2, float tmax_0, KernelContext_0 thread* kernelContext_13)
{
    bool _S88 = kernelContext_13->params_0[9U] == 0U;

#line 438
    uint layer_0 = 0U;

#line 438
    float3 _S89 = o_4;

#line 438
    float _S90 = tmax_0;

#line 438
    float trans_0 = 1.0f;

    for(;;)
    {

#line 440
        if(layer_0 < 6U)
        {
        }
        else
        {

#line 440
            break;
        }
        thread RayDesc_0 ray_0;
        (&ray_0)->Origin_0 = _S89;
        (&ray_0)->Direction_0 = d_2;
        (&ray_0)->TMin_0 = 0.0f;
        (&ray_0)->TMax_0 = _S90;
        thread raytracing::intersection_query<raytracing::triangle_data, raytracing::instancing> q_0;
        (&q_0)->reset({ (ray_0.Origin_0), (ray_0.Direction_0), (ray_0.TMin_0), (ray_0.TMax_0) }, (kernelContext_13->scene_0), (255U), _slang_ray_flags_to_intersection_params((5U)));
        for(;;)
        {

#line 449
            bool _S91 = ((&q_0)->next());

#line 449
            if(_S91)
            {
            }
            else
            {

#line 449
                break;
            }

#line 449
        }
        uint _S92 = (_slang_committed_intersection_type_to_uint((&q_0)->get_committed_intersection_type()));

#line 450
        if(_S92 != 1U)
        {

#line 451
            return trans_0;
        }

#line 452
        if(_S88)
        {

#line 453
            return 0.0f;
        }

#line 454
        uint _S93 = ((&q_0)->get_committed_instance_id());

#line 454
        uint _S94 = ((&q_0)->get_committed_primitive_id());

#line 454
        float2 _S95 = ((&q_0)->get_committed_triangle_barycentric_coord());

#line 454
        float _S96 = opacityAtGi_0(_S93, _S94, _S95, kernelContext_13);
        float trans_1 = trans_0 * (1.0f - _S96);
        if(trans_1 < 0.0099999997764825821f)
        {

#line 457
            return 0.0f;
        }

#line 458
        float _S97 = ((&q_0)->get_committed_distance());

#line 458
        float adv_0 = _S97 + 9.9999997473787516e-05f;
        float3 _S98 = _S89 + d_2 * float3(adv_0) ;
        float _S99 = _S90 - adv_0;
        if(_S99 <= 0.0f)
        {

#line 462
            return trans_1;
        }

#line 440
        layer_0 = layer_0 + 1U;

#line 440
        _S89 = _S98;

#line 440
        _S90 = _S99;

#line 440
        trans_0 = trans_1;

#line 440
    }

#line 464
    return 0.0f;
}


#line 82
uint recvMask_0(uint inst_1, KernelContext_0 thread* kernelContext_14)
{

#line 82
    return kernelContext_14->lights_0[kernelContext_14->params_0[5U] * 16U + 5888U + 2U * inst_1];
}


#line 123
float iesFactor_0(uint po_0, float3 d_3, KernelContext_0 thread* kernelContext_15)
{

    float _S100 = dot(d_3, float3((as_type<float>((kernelContext_15->lights_0[po_0]))), (as_type<float>((kernelContext_15->lights_0[po_0 + 1U]))), (as_type<float>((kernelContext_15->lights_0[po_0 + 2U])))));
    float _S101 = dot(d_3, float3((as_type<float>((kernelContext_15->lights_0[po_0 + 3U]))), (as_type<float>((kernelContext_15->lights_0[po_0 + 4U]))), (as_type<float>((kernelContext_15->lights_0[po_0 + 5U])))));

    float th_0 = degrees_0(acos(clamp(- dot(d_3, float3((as_type<float>((kernelContext_15->lights_0[po_0 + 6U]))), (as_type<float>((kernelContext_15->lights_0[po_0 + 7U]))), (as_type<float>((kernelContext_15->lights_0[po_0 + 8U]))))), -1.0f, 1.0f)));

#line 129
    float ph_0;
    if((abs(_S100) + abs(_S101)) > 1.00000001168609742e-07f)
    {

#line 130
        ph_0 = degrees_0(atan2(_S101, _S100));

#line 130
    }
    else
    {

#line 130
        ph_0 = 0.0f;

#line 130
    }
    if(ph_0 < 0.0f)
    {

#line 131
        ph_0 = ph_0 + 360.0f;

#line 131
    }

    uint _S102 = min(uint(th_0), 179U);
    uint _S103 = min(uint(ph_0), 359U);
    float ft_0 = th_0 - float(_S102);

    uint t_6 = po_0 + 9U;
    uint _S104 = t_6 + _S103 * 181U + _S102;
    uint _S105 = t_6 + (_S103 + 1U) * 181U + _S102;
    return mix(mix((as_type<float>((kernelContext_15->lights_0[_S104]))), (as_type<float>((kernelContext_15->lights_0[_S104 + 1U]))), ft_0), mix((as_type<float>((kernelContext_15->lights_0[_S105]))), (as_type<float>((kernelContext_15->lights_0[_S105 + 1U]))), ft_0), ph_0 - float(_S103));
}


#line 169
uint sampleAlias_0(float device* table_0, uint base_1, uint n_7, float u_1)
{
    float x_3 = u_1 * float(n_7);
    uint _S106 = min(uint(x_3), n_7 - 1U);

    uint _S107 = base_1 + 2U * _S106;

#line 174
    uint _S108;

#line 174
    if((x_3 - float(_S106)) < table_0[_S107])
    {

#line 174
        _S108 = _S106;

#line 174
    }
    else
    {

#line 174
        _S108 = (as_type<uint>((table_0[_S107 + 1U])));

#line 174
    }

#line 174
    return _S108;
}


#line 554
float3 shadeOpaqueHitIndirect_0(uint instIdx_1, float3 hitP_0, float3 nOut_0, float3 hitN_0, float3 hitAlb_0, float3 hitEm_0, float hitMetal_0, float3 cachedIndirect_0, bool includeEmission_0, uint seed_1, KernelContext_0 thread* kernelContext_16)
{

#line 566
    float3 _S109 = float3(0.0f) ;
    float3 shOrg_0 = hitP_0 + nOut_0 * float3(9.9999997473787516e-05f) ;

#line 567
    uint _S110 = recvMask_0(instIdx_1, kernelContext_16);



    uint _S111 = kernelContext_16->params_0[5U];

#line 571
    uint li_0 = 0U;

#line 571
    float3 directIrrOverPi_0 = _S109;
    for(;;)
    {

#line 572
        if(li_0 < _S111)
        {
        }
        else
        {

#line 572
            break;
        }
        uint o_5 = li_0 * 16U;
        uint kind_0 = kernelContext_16->lights_0[o_5];
        if(kind_0 == 3U)
        {

#line 577
            li_0 = li_0 + 1U;

#line 572
            continue;
        }

#line 578
        if((kernelContext_16->lights_0[o_5 + 14U] & _S110) == 0U)
        {

#line 579
            li_0 = li_0 + 1U;

#line 572
            continue;
        }

#line 580
        float3 col_0 = float3((as_type<float>((kernelContext_16->lights_0[o_5 + 1U]))), (as_type<float>((kernelContext_16->lights_0[o_5 + 2U]))), (as_type<float>((kernelContext_16->lights_0[o_5 + 3U])))) * float3((as_type<float>((kernelContext_16->lights_0[o_5 + 4U])))) ;
        float3 vec_0 = float3((as_type<float>((kernelContext_16->lights_0[o_5 + 5U]))), (as_type<float>((kernelContext_16->lights_0[o_5 + 6U]))), (as_type<float>((kernelContext_16->lights_0[o_5 + 7U]))));

#line 581
        float3 wi_0;

#line 581
        float3 liRad_0;

#line 581
        float dist_0;



        if(kind_0 == 1U)
        {

#line 585
            wi_0 = - normalize(vec_0);

#line 585
            dist_0 = 1.00000001504746622e+30f;

#line 585
            liRad_0 = col_0;

#line 585
        }
        else
        {

#line 593
            float3 toL_0 = vec_0 - hitP_0;
            float _S112 = max(dot(toL_0, toL_0), 9.99999997475242708e-07f);
            float dist_1 = sqrt(_S112);
            float3 wi_1 = toL_0 / float3(dist_1) ;
            float3 liRad_1 = col_0 / float3(_S112) ;
            uint _S113 = o_5 + 15U;

#line 598
            if(kernelContext_16->lights_0[_S113] != 0U)
            {

#line 598
                float _S114 = iesFactor_0(kernelContext_16->lights_0[_S113] - 1U, - wi_1, kernelContext_16);

#line 598
                wi_0 = liRad_1 * float3(_S114) ;

#line 598
            }
            else
            {

#line 598
                wi_0 = liRad_1;

#line 598
            }

            if(kind_0 == 2U)
            {

                float att_0 = saturate(dot(float3((as_type<float>((kernelContext_16->lights_0[o_5 + 8U]))), (as_type<float>((kernelContext_16->lights_0[o_5 + 9U]))), (as_type<float>((kernelContext_16->lights_0[o_5 + 10U])))), - wi_1) * (as_type<float>((kernelContext_16->lights_0[o_5 + 11U]))) + (as_type<float>((kernelContext_16->lights_0[o_5 + 12U]))));

#line 603
                liRad_0 = wi_0 * float3((att_0 * att_0)) ;

#line 600
            }
            else
            {

#line 600
                liRad_0 = wi_0;

#line 600
            }

#line 600
            wi_0 = wi_1;

#line 600
            dist_0 = dist_1;

#line 585
        }

#line 607
        float c_0 = dot(hitN_0, wi_0);

#line 607
        float3 directIrrOverPi_1;
        if(c_0 > 0.0f)
        {

#line 608
            float _S115 = shadowTransmittanceGi_0(shOrg_0, wi_0, dist_0 * 0.99900001287460327f, kernelContext_16);


            if(_S115 > 0.0f)
            {

#line 611
                directIrrOverPi_1 = directIrrOverPi_0 + liRad_0 * float3((c_0 * _S115 / 3.1415927410125732f)) ;

#line 611
            }
            else
            {

#line 611
                directIrrOverPi_1 = directIrrOverPi_0;

#line 611
            }

#line 608
        }
        else
        {

#line 608
            directIrrOverPi_1 = directIrrOverPi_0;

#line 608
        }

#line 608
        directIrrOverPi_0 = directIrrOverPi_1;

#line 572
        li_0 = li_0 + 1U;

#line 572
    }

#line 617
    uint emitterCount_0 = kernelContext_16->params_0[6U];
    if(emitterCount_0 > 0U)
    {

        float u1_1 = hash01_0(seed_1 + 29U);
        float u2_1 = hash01_0(seed_1 + 53U);

        uint e_0 = sampleAlias_0(kernelContext_16->emitCdf_0, 0U, emitterCount_0, hash01_0(seed_1 + 11U)) * 16U;
        if(((as_type<uint>((kernelContext_16->emitters_0[e_0 + 14U]))) & _S110) != 0U)
        {
            float3 a_2 = float3(kernelContext_16->emitters_0[e_0], kernelContext_16->emitters_0[e_0 + 1U], kernelContext_16->emitters_0[e_0 + 2U]);
            float3 b_3 = float3(kernelContext_16->emitters_0[e_0 + 3U], kernelContext_16->emitters_0[e_0 + 4U], kernelContext_16->emitters_0[e_0 + 5U]);
            float3 cTri_0 = float3(kernelContext_16->emitters_0[e_0 + 6U], kernelContext_16->emitters_0[e_0 + 7U], kernelContext_16->emitters_0[e_0 + 8U]);
            float3 le_0 = float3(kernelContext_16->emitters_0[e_0 + 9U], kernelContext_16->emitters_0[e_0 + 10U], kernelContext_16->emitters_0[e_0 + 11U]);
            float area_0 = kernelContext_16->emitters_0[e_0 + 12U];
            float _S116 = max(kernelContext_16->emitters_0[e_0 + 13U], 9.99999993922529029e-09f);

            float su_0 = sqrt(u1_1);

            float3 toL_1 = a_2 * float3((1.0f - su_0))  + b_3 * float3((su_0 * (1.0f - u2_1)))  + cTri_0 * float3((su_0 * u2_1))  - hitP_0;
            float _S117 = max(dot(toL_1, toL_1), 9.9999997473787516e-06f);
            float dist_2 = sqrt(_S117);
            float3 wi_2 = toL_1 / float3(dist_2) ;
            float cosi_1 = dot(hitN_0, wi_2);
            float cosl_0 = abs(dot(normalize(cross(b_3 - a_2, cTri_0 - a_2)), wi_2));

#line 641
            bool _S118;
            if(cosi_1 > 0.0f)
            {

#line 642
                _S118 = cosl_0 > 9.9999997473787516e-06f;

#line 642
            }
            else
            {

#line 642
                _S118 = false;

#line 642
            }

#line 642
            if(_S118)
            {

#line 642
                float _S119 = shadowTransmittanceGi_0(shOrg_0, wi_2, dist_2 * 0.99900001287460327f, kernelContext_16);


                if(_S119 > 0.0f)
                {

#line 645
                    directIrrOverPi_0 = directIrrOverPi_0 + le_0 * float3((area_0 * cosl_0 * cosi_1 * _S119 / (_S117 * _S116 * 3.1415927410125732f))) ;

#line 645
                }

#line 642
            }

#line 625
        }

#line 618
    }

#line 652
    float3 diffuseOut_0 = hitAlb_0 * float3((1.0f - hitMetal_0))  * (directIrrOverPi_0 + cachedIndirect_0);
    if(includeEmission_0)
    {

#line 653
        directIrrOverPi_0 = hitEm_0;

#line 653
    }
    else
    {

#line 653
        directIrrOverPi_0 = _S109;

#line 653
    }

#line 653
    return directIrrOverPi_0 + diffuseOut_0;
}

float3 shadeOpaqueHit_0(uint instIdx_2, float3 hitP_1, float3 nOut_1, float3 hitN_1, float3 hitAlb_1, float3 hitEm_1, float hitMetal_1, float3 camOrg_3, float baseCell_4, bool useHashCache_0, bool includeEmission_1, uint seed_2, KernelContext_0 thread* kernelContext_17)
{

#line 670
    float3 _S120 = float3(0.0f) ;

#line 670
    thread float3 cachedIndirect_1 = _S120;

#line 670
    bool cacheHit_0;

    if(useHashCache_0)
    {

#line 672
        bool _S121 = hashQuery_0(hitP_1, hitN_1, camOrg_3, baseCell_4, float2(hash01_0(seed_2 + 131U), hash01_0(seed_2 + 173U)), &cachedIndirect_1, kernelContext_17);

#line 672
        cacheHit_0 = _S121;

#line 672
    }
    else
    {

#line 672
        cacheHit_0 = false;

#line 672
    }

#line 680
    if(!cacheHit_0)
    {

#line 680
        cacheHit_0 = kernelContext_17->params_0[6U] == 0U;

#line 680
    }
    else
    {

#line 680
        cacheHit_0 = false;

#line 680
    }

#line 680
    if(cacheHit_0)
    {

#line 680
        bool hasEnv_0;

        if(kernelContext_17->params_0[7U] > 0U)
        {

#line 682
            hasEnv_0 = kernelContext_17->params_0[8U] > 0U;

#line 682
        }
        else
        {

#line 682
            hasEnv_0 = false;

#line 682
        }

#line 682
        float _S122 = pf_0(14U, kernelContext_17);

#line 682
        float _S123 = pf_0(15U, kernelContext_17);

#line 682
        float _S124 = pf_0(16U, kernelContext_17);
        float3 skyCol_0 = float3(_S122, _S123, _S124);
        if(hasEnv_0)
        {

#line 684
            cacheHit_0 = true;

#line 684
        }
        else
        {

#line 684
            cacheHit_0 = any(skyCol_0 > _S120);

#line 684
        }

#line 684
        if(cacheHit_0)
        {
            float3 wiSky_0 = cosineHemisphere_0(hash01_0(seed_2 + 197U), hash01_0(seed_2 + 223U), hitN_1);

#line 686
            float _S125 = shadowTransmittanceGi_0(hitP_1 + nOut_1 * float3(0.0010000000474974513f) , wiSky_0, 1.00000001504746622e+30f, kernelContext_17);

            if(_S125 > 0.0f)
            {

#line 688
                float3 _S126;
                if(hasEnv_0)
                {

#line 689
                    float3 _S127 = envRadiance_0(wiSky_0, kernelContext_17);

#line 689
                    _S126 = _S127;

#line 689
                }
                else
                {

#line 689
                    _S126 = skyCol_0;

#line 689
                }

#line 689
                cachedIndirect_1 = _S126 * float3(_S125) ;

#line 688
            }

#line 684
        }

#line 680
    }

#line 680
    float3 _S128 = shadeOpaqueHitIndirect_0(instIdx_2, hitP_1, nOut_1, hitN_1, hitAlb_1, hitEm_1, hitMetal_1, cachedIndirect_1, includeEmission_1, seed_2, kernelContext_17);

#line 692
    return _S128;
}


#line 699
float3 traceRtBounce_0(float3 origin_1, float3 dir_1, float3 camOrg_4, float baseCell_5, bool useHashCache_1, bool includeEmission_2, uint seed_3, KernelContext_0 thread* kernelContext_18)
{

#line 706
    bool hit_0;

    bool _S129 = kernelContext_18->params_0[9U] != 0U;



    float2 _S130 = float2(0.0f) ;

#line 712
    uint instIdx_3 = 0U;

#line 712
    uint prim_1 = 0U;

#line 712
    float2 bary_1 = _S130;

#line 712
    uint skip_0 = 0U;

#line 712
    float3 curO_0 = origin_1;

    for(;;)
    {

#line 714
        if(skip_0 < 6U)
        {
        }
        else
        {

#line 714
            hit_0 = false;

#line 714
            break;
        }
        thread RayDesc_0 ray_1;
        (&ray_1)->Origin_0 = curO_0;
        (&ray_1)->Direction_0 = dir_1;
        (&ray_1)->TMin_0 = 0.0f;
        (&ray_1)->TMax_0 = 1.00000001504746622e+30f;
        thread raytracing::intersection_query<raytracing::triangle_data, raytracing::instancing> q_1;
        (&q_1)->reset({ (ray_1.Origin_0), (ray_1.Direction_0), (ray_1.TMin_0), (ray_1.TMax_0) }, (kernelContext_18->scene_0), (255U), _slang_ray_flags_to_intersection_params((1U)));
        for(;;)
        {

#line 723
            bool _S131 = ((&q_1)->next());

#line 723
            if(_S131)
            {
            }
            else
            {

#line 723
                break;
            }

#line 723
        }
        uint _S132 = (_slang_committed_intersection_type_to_uint((&q_1)->get_committed_intersection_type()));

#line 724
        if(_S132 != 1U)
        {

#line 724
            hit_0 = false;
            break;
        }

#line 726
        uint instIdx_4 = ((&q_1)->get_committed_instance_id());
        uint prim_2 = ((&q_1)->get_committed_primitive_id());
        float2 bary_2 = ((&q_1)->get_committed_triangle_barycentric_coord());
        if(_S129)
        {

#line 729
            float _S133 = opacityAtGi_0(instIdx_4, prim_2, bary_2, kernelContext_18);


            if(_S133 < 0.05000000074505806f)
            {

#line 732
                hit_0 = true;

#line 732
            }
            else
            {

#line 732
                if(_S133 < 0.99000000953674316f)
                {

#line 732
                    hit_0 = (hash01_0(seed_3 + 311U + skip_0 * 37U)) > _S133;

#line 732
                }
                else
                {

#line 732
                    hit_0 = false;

#line 732
                }

#line 732
            }

#line 732
            if(hit_0)
            {
                float _S134 = ((&q_1)->get_committed_distance());

#line 734
                float3 curO_1 = curO_0 + dir_1 * float3((_S134 + 0.0010000000474974513f)) ;

#line 714
                uint _S135 = skip_0 + 1U;

#line 714
                instIdx_3 = instIdx_4;

#line 714
                prim_1 = prim_2;

#line 714
                bary_1 = bary_2;

#line 714
                skip_0 = _S135;

#line 714
                curO_0 = curO_1;

#line 714
                continue;
            }

#line 729
        }

#line 729
        hit_0 = true;

#line 729
        instIdx_3 = instIdx_4;

#line 729
        prim_1 = prim_2;

#line 729
        bary_1 = bary_2;

#line 739
        break;
    }

    if(!hit_0)
    {

#line 742
        bool hasEnv_1;

        if(kernelContext_18->params_0[7U] > 0U)
        {

#line 744
            hasEnv_1 = kernelContext_18->params_0[8U] > 0U;

#line 744
        }
        else
        {

#line 744
            hasEnv_1 = false;

#line 744
        }
        if(hasEnv_1)
        {

#line 745
            float3 _S136 = envRadiance_0(dir_1, kernelContext_18);

#line 745
            curO_0 = _S136;

#line 745
        }
        else
        {

#line 745
            float _S137 = pf_0(14U, kernelContext_18);

#line 745
            float _S138 = pf_0(15U, kernelContext_18);

#line 745
            float _S139 = pf_0(16U, kernelContext_18);

#line 745
            curO_0 = float3(_S137, _S138, _S139);

#line 745
        }

#line 745
        return curO_0;
    }
    uint inst_2 = instIdx_3 * 16U;
    uint vo_1 = kernelContext_18->instances_0[inst_2];
    uint tri_1 = kernelContext_18->instances_0[inst_2 + 1U] + 3U * prim_1;
    uint mi_1 = kernelContext_18->instances_0[inst_2 + 2U] * 36U;

    uint i0_0 = kernelContext_18->indices_0[tri_1] + vo_1;
    uint i1_0 = kernelContext_18->indices_0[tri_1 + 1U] + vo_1;
    uint i2_0 = kernelContext_18->indices_0[tri_1 + 2U] + vo_1;

#line 754
    InstXform_0 _S140 = loadInstXform_0(inst_2 + 4U, kernelContext_18);

#line 754
    float3 _S141 = vertexPos_0(i0_0, kernelContext_18);

#line 754
    thread InstXform_0 _S142 = _S140;

#line 754
    float3 _S143 = xformPoint_0(&_S142, _S141);

#line 754
    float3 _S144 = vertexPos_0(i1_0, kernelContext_18);

#line 754
    thread InstXform_0 _S145 = _S140;

#line 754
    float3 _S146 = xformPoint_0(&_S145, _S144);

#line 754
    float3 _S147 = vertexPos_0(i2_0, kernelContext_18);

#line 754
    thread InstXform_0 _S148 = _S140;

#line 754
    float3 _S149 = xformPoint_0(&_S148, _S147);

#line 759
    float b1_1 = bary_1.x;
    float b2_1 = bary_1.y;
    float b0_0 = 1.0f - b1_1 - b2_1;

#line 761
    float3 _S150 = float3(b0_0) ;

#line 761
    float3 _S151 = float3(b1_1) ;

#line 761
    float3 _S152 = float3(b2_1) ;
    float3 hitP_2 = _S150 * _S143 + _S151 * _S146 + _S152 * _S149;

    float3 ng_1 = normalize(cross(_S146 - _S143, _S149 - _S143));
    bool outside_0 = (dot(ng_1, dir_1)) <= 0.0f;

#line 765
    float3 nOut_2;
    if(outside_0)
    {

#line 766
        nOut_2 = ng_1;

#line 766
    }
    else
    {

#line 766
        nOut_2 = - ng_1;

#line 766
    }

#line 766
    float3 _S153 = vertexNormal_0(i0_0, kernelContext_18);

#line 766
    float3 _S154 = vertexNormal_0(i1_0, kernelContext_18);

#line 766
    float3 _S155 = vertexNormal_0(i2_0, kernelContext_18);

#line 771
    float3 nsObj_0 = _S150 * _S153 + _S151 * _S154 + _S152 * _S155;

#line 771
    float3 ns_0;

#line 771
    float3 hitP_3;
    if((dot(nsObj_0, nsObj_0)) > 9.999999960041972e-13f)
    {

#line 772
        thread InstXform_0 _S156 = _S140;

#line 772
        NormalXform_0 _S157 = makeNormalXform_0(&_S156);

#line 772
        thread NormalXform_0 _S158 = _S157;

#line 772
        float3 _S159 = xformNormal_0(&_S158, _S153);

#line 772
        thread NormalXform_0 _S160 = _S157;

#line 772
        float3 _S161 = xformNormal_0(&_S160, _S154);

#line 772
        thread NormalXform_0 _S162 = _S157;

#line 772
        float3 _S163 = xformNormal_0(&_S162, _S155);

#line 778
        float3 ns_1 = normalize(_S150 * _S159 + _S151 * _S161 + _S152 * _S163);
        if((dot(ns_1, ng_1)) < 0.0f)
        {

#line 779
            ns_0 = - ns_1;

#line 779
        }
        else
        {

#line 779
            ns_0 = ns_1;

#line 779
        }

#line 779
        hitP_3 = shadingPointOffset_0(hitP_2, _S143, _S146, _S149, _S159, _S161, _S163, b1_1, b2_1, nOut_2);

#line 772
    }
    else
    {

#line 772
        ns_0 = ng_1;

#line 772
        hitP_3 = hitP_2;

#line 772
    }

#line 772
    float3 hitN_2;

#line 784
    if(outside_0)
    {

#line 784
        hitN_2 = ns_0;

#line 784
    }
    else
    {

#line 784
        hitN_2 = - ns_0;

#line 784
    }

    float3 hitAlb_2 = float3(kernelContext_18->materials_0[mi_1], kernelContext_18->materials_0[mi_1 + 1U], kernelContext_18->materials_0[mi_1 + 2U]);
    float3 hitEm_2 = float3(kernelContext_18->materials_0[mi_1 + 3U], kernelContext_18->materials_0[mi_1 + 4U], kernelContext_18->materials_0[mi_1 + 5U]);
    float hitMetal_2 = kernelContext_18->materials_0[mi_1 + 6U];
    uint texBase_0 = uint(kernelContext_18->materials_0[mi_1 + 10U]);
    uint texMR_0 = uint(kernelContext_18->materials_0[mi_1 + 11U]);
    uint texEm_0 = uint(kernelContext_18->materials_0[mi_1 + 12U]);
    bool _S164 = texBase_0 > 0U;

#line 792
    if(_S164)
    {

#line 792
        hit_0 = true;

#line 792
    }
    else
    {

#line 792
        hit_0 = texMR_0 > 0U;

#line 792
    }

#line 792
    if(hit_0)
    {

#line 792
        hit_0 = true;

#line 792
    }
    else
    {

#line 792
        hit_0 = texEm_0 > 0U;

#line 792
    }

#line 792
    float3 hitAlb_3;

#line 792
    float3 hitEm_3;

#line 792
    float hitMetal_3;

#line 792
    if(hit_0)
    {
        uint _S165 = 2U * i0_0;
        uint _S166 = 2U * i1_0;
        uint _S167 = 2U * i2_0;
        float2 uv_1 = float2(b0_0)  * float2(kernelContext_18->uvs_0[_S165], kernelContext_18->uvs_0[_S165 + 1U]) + float2(b1_1)  * float2(kernelContext_18->uvs_0[_S166], kernelContext_18->uvs_0[_S166 + 1U]) + float2(b2_1)  * float2(kernelContext_18->uvs_0[_S167], kernelContext_18->uvs_0[_S167 + 1U]);
        if(_S164)
        {

#line 798
            hitAlb_3 = hitAlb_2 * (((&kernelContext_18->texHeap_0->textures_0)->data_0[texBase_0 - 1U]).sample((kernelContext_18->texHeap_0->linearSampler_0), (uv_1), level((2.0f)))).xyz;

#line 798
        }
        else
        {

#line 798
            hitAlb_3 = hitAlb_2;

#line 798
        }

#line 804
        if(texMR_0 > 0U)
        {

#line 804
            hitMetal_3 = hitMetal_2 * (((&kernelContext_18->texHeap_0->textures_0)->data_0[texMR_0 - 1U]).sample((kernelContext_18->texHeap_0->linearSampler_0), (uv_1), level((2.0f)))).z;

#line 804
        }
        else
        {

#line 804
            hitMetal_3 = hitMetal_2;

#line 804
        }

#line 810
        if(texEm_0 > 0U)
        {

#line 810
            hitEm_3 = hitEm_2 * (((&kernelContext_18->texHeap_0->textures_0)->data_0[texEm_0 - 1U]).sample((kernelContext_18->texHeap_0->linearSampler_0), (uv_1), level((2.0f)))).xyz;

#line 810
        }
        else
        {

#line 810
            hitEm_3 = hitEm_2;

#line 810
        }

#line 792
    }
    else
    {

#line 792
        hitAlb_3 = hitAlb_2;

#line 792
        hitEm_3 = hitEm_2;

#line 792
        hitMetal_3 = hitMetal_2;

#line 792
    }

#line 792
    float3 _S168 = shadeOpaqueHit_0(instIdx_3, hitP_3, nOut_2, hitN_2, hitAlb_3, hitEm_3, hitMetal_3, camOrg_4, baseCell_5, useHashCache_1, includeEmission_2, seed_3, kernelContext_18);

#line 818
    return _S168;
}


#line 65
float lum_0(float3 c_1)
{

#line 65
    return dot(c_1, float3(0.2125999927520752f, 0.71520000696182251f, 0.072200000286102295f));
}


#line 1046
float3 clampFirefly_0(float3 c_2, float maxRad_0)
{
    if(maxRad_0 <= 0.0f)
    {

#line 1049
        return c_2;
    }

#line 1050
    float l_1 = lum_0(c_2);

#line 1050
    float3 _S169;
    if(l_1 > maxRad_0)
    {

#line 1051
        _S169 = c_2 * float3((maxRad_0 / l_1)) ;

#line 1051
    }
    else
    {

#line 1051
        _S169 = c_2;

#line 1051
    }

#line 1051
    return _S169;
}


#line 383
void hashDeposit_0(float3 pos_3, float3 n_8, float3 camOrg_5, float baseCell_6, float3 rad_2, KernelContext_0 thread* kernelContext_19)
{

#line 383
    bool _S170;

    if(any(isnan(rad_2)))
    {

#line 385
        _S170 = true;

#line 385
    }
    else
    {

#line 385
        _S170 = any(isinf(rad_2));

#line 385
    }

#line 385
    if(_S170)
    {

#line 386
        return;
    }

#line 387
    thread uint sig_2;
    uint _S171 = hashCell_0(pos_3, n_8, camOrg_5, baseCell_6, &sig_2);

#line 388
    uint probe_1 = 0U;
    for(;;)
    {

#line 389
        if(probe_1 < 4U)
        {
        }
        else
        {

#line 389
            break;
        }
        uint idx_1 = (_S171 + probe_1) & 262143U;

        uint prev_0;
        {
        uint _metal_cas_comparand = 0U;
        atomic_compare_exchange_weak_explicit(((atomic_uint device*)(kernelContext_19->hashKeys_0+idx_1)), &_metal_cas_comparand, sig_2, memory_order_relaxed, memory_order_relaxed);
        prev_0 = _metal_cas_comparand;
        }

#line 394
        if(prev_0 == 0U)
        {

#line 394
            _S170 = true;

#line 394
        }
        else
        {

#line 394
            _S170 = prev_0 == sig_2;

#line 394
        }

#line 394
        if(_S170)
        {
            uint b_4 = idx_1 * 4U;
            uint _S172 = b_4 + 3U;
            if((*(kernelContext_19->hashAccum_0+_S172)) < 32768U)
            {
                float3 clamped_0 = clamp(rad_2, float3(0.0f) , float3(64.0f) );

                uint _S173 = atomic_fetch_add_explicit(((atomic_uint device*)(kernelContext_19->hashAccum_0+b_4)), uint(clamped_0.x * 1024.0f + 0.5f), memory_order_relaxed);
                uint _S174 = atomic_fetch_add_explicit(((atomic_uint device*)(kernelContext_19->hashAccum_0+(b_4 + 1U))), uint(clamped_0.y * 1024.0f + 0.5f), memory_order_relaxed);
                uint _S175 = atomic_fetch_add_explicit(((atomic_uint device*)(kernelContext_19->hashAccum_0+(b_4 + 2U))), uint(clamped_0.z * 1024.0f + 0.5f), memory_order_relaxed);
                uint _S176 = atomic_fetch_add_explicit(((atomic_uint device*)(kernelContext_19->hashAccum_0+_S172)), 1U, memory_order_relaxed);

#line 398
            }

#line 407
            return;
        }

#line 389
        probe_1 = probe_1 + 1U;

#line 389
    }

#line 410
    return;
}


#line 1065
float evalGtao_0(uint2 tid_0, float3 p_3, float3 n_9, float depth_0, uint w_4, uint h_4, float aspect_3, float tanHalf_2, float3 camOrg_6, float aoRadius_0, float aoStrength_0, uint seed_4, KernelContext_0 thread* kernelContext_20)
{

#line 1077
    bool _S177;

    if(aoStrength_0 <= 9.9999997473787516e-05f)
    {

#line 1079
        _S177 = true;

#line 1079
    }
    else
    {

#line 1079
        _S177 = aoRadius_0 <= 9.9999997473787516e-05f;

#line 1079
    }

#line 1079
    if(_S177)
    {

#line 1080
        return 1.0f;
    }

#line 1081
    float _S178 = float(h_4);

#line 1081
    float pxRadius_0 = clamp(aoRadius_0 * _S178 / max(2.0f * tanHalf_2 * depth_0, 9.9999997473787516e-05f), 1.5f, 28.0f);
    if(pxRadius_0 < 1.5f)
    {

#line 1083
        return 1.0f;
    }
    float _S179 = 1.0f / (aoRadius_0 * aoRadius_0);
    float2 aoBn_0 = stBlueNoise2_0(tid_0, kernelContext_20->params_0[4U], 5U);
    float _S180 = aoBn_0.x;
    float _S181 = 0.64999997615814209f + 0.34999999403953552f * aoBn_0.y;

#line 1088
    float _S182 = pf_0(21U, kernelContext_20);

#line 1088
    float _S183 = pf_0(25U, kernelContext_20);

#line 1088
    float _S184 = pf_0(29U, kernelContext_20);

#line 1094
    float3 camR_0 = float3(_S182, _S183, _S184);

#line 1094
    float _S185 = pf_0(22U, kernelContext_20);

#line 1094
    float _S186 = pf_0(26U, kernelContext_20);

#line 1094
    float _S187 = pf_0(30U, kernelContext_20);
    float3 camU_0 = float3(_S185, _S186, _S187);

#line 1095
    float _S188 = pf_0(23U, kernelContext_20);

#line 1095
    float _S189 = pf_0(27U, kernelContext_20);

#line 1095
    float _S190 = pf_0(31U, kernelContext_20);
    float3 camF_0 = float3(_S188, _S189, _S190);
    float sx_0 = 2.0f * aspect_3 * tanHalf_2 / float(w_4);
    float sy_0 = -2.0f * tanHalf_2 / _S178;
    float3 _S191 = camR_0 * float3(sx_0) ;
    float3 _S192 = camU_0 * float3(sy_0) ;

#line 1100
    float _S193 = pf_0(17U, kernelContext_20);
    float3 _S194 = camR_0 * float3(((-1.0f + _S193) * aspect_3 * tanHalf_2 + 0.5f * sx_0)) ;

#line 1101
    float _S195 = pf_0(18U, kernelContext_20);

    float3 _S196 = _S194 + camU_0 * float3(((1.0f + _S195) * tanHalf_2 + 0.5f * sy_0))  - camF_0;

#line 1103
    uint s_4 = 0U;

#line 1103
    float occSum_0 = 0.0f;



    for(;;)
    {

#line 1107
        if(s_4 < 4U)
        {
        }
        else
        {

#line 1107
            break;
        }
        float phi_1 = (float(s_4) + _S180) * 0.78539818525314331f;
        float2 _S197 = float2(cos(phi_1), sin(phi_1));

#line 1110
        float maxOccPos_0 = 0.0f;

#line 1110
        float maxOccNeg_0 = 0.0f;

#line 1110
        uint k_2 = 0U;



        for(;;)
        {

#line 1114
            if(k_2 < 3U)
            {
            }
            else
            {

#line 1114
                break;
            }


            float2 _S198 = float2(tid_0);

#line 1118
            float2 _S199 = _S197 * float2(max(pxRadius_0 * STEP_FRACS_0[k_2] * _S181, 1.0f)) ;

#line 1118
            int2 _S200 = int2(round(_S198 + _S199));
            int _S201 = _S200.x;

#line 1119
            if(_S201 >= int(0))
            {

#line 1119
                _S177 = _S201 < int(w_4);

#line 1119
            }
            else
            {

#line 1119
                _S177 = false;

#line 1119
            }

#line 1119
            bool _S202;

#line 1119
            if(_S177)
            {

#line 1119
                _S202 = (_S200.y) >= int(0);

#line 1119
            }
            else
            {

#line 1119
                _S202 = false;

#line 1119
            }

#line 1119
            bool _S203;

#line 1119
            if(_S202)
            {

#line 1119
                _S203 = (_S200.y) < int(h_4);

#line 1119
            }
            else
            {

#line 1119
                _S203 = false;

#line 1119
            }

#line 1119
            bool _S204;

#line 1119
            float maxOccPos_1;

#line 1119
            if(_S203)
            {
                int3 _S205 = int3(_S200, int(0));

#line 1121
                float qZ_0 = ((kernelContext_20->curGuide_0).read(vec<uint,2>(((_S205)).xy), uint(((_S205)).z))).w;
                if(qZ_0 > 9.9999997473787516e-06f)
                {

                    float3 d_4 = camOrg_6 + float3(qZ_0)  * (_S196 + float3(float(_S201))  * _S191 + float3(float(_S200.y))  * _S192) - p_3;
                    float d2_0 = dot(d_4, d_4);
                    float falloff_0 = saturate(1.0f - d2_0 * _S179);
                    if(falloff_0 > 0.0f)
                    {

#line 1128
                        _S204 = d2_0 > 9.99999993922529029e-09f;

#line 1128
                    }
                    else
                    {

#line 1128
                        _S204 = false;

#line 1128
                    }

#line 1128
                    if(_S204)
                    {

#line 1128
                        maxOccPos_1 = max(maxOccPos_0, saturate(dot(d_4, n_9) * rsqrt(d2_0) - 0.05000000074505806f) * falloff_0);

#line 1128
                    }
                    else
                    {

#line 1128
                        maxOccPos_1 = maxOccPos_0;

#line 1128
                    }

#line 1122
                }
                else
                {

#line 1122
                    maxOccPos_1 = maxOccPos_0;

#line 1122
                }

#line 1119
            }
            else
            {

#line 1119
                maxOccPos_1 = maxOccPos_0;

#line 1119
            }

#line 1136
            int2 _S206 = int2(round(_S198 - _S199));
            int _S207 = _S206.x;

#line 1137
            if(_S207 >= int(0))
            {

#line 1137
                _S204 = _S207 < int(w_4);

#line 1137
            }
            else
            {

#line 1137
                _S204 = false;

#line 1137
            }

#line 1137
            bool _S208;

#line 1137
            if(_S204)
            {

#line 1137
                _S208 = (_S206.y) >= int(0);

#line 1137
            }
            else
            {

#line 1137
                _S208 = false;

#line 1137
            }

#line 1137
            bool _S209;

#line 1137
            if(_S208)
            {

#line 1137
                _S209 = (_S206.y) < int(h_4);

#line 1137
            }
            else
            {

#line 1137
                _S209 = false;

#line 1137
            }

#line 1137
            float maxOccNeg_1;

#line 1137
            if(_S209)
            {
                int3 _S210 = int3(_S206, int(0));

#line 1139
                float qZ_1 = ((kernelContext_20->curGuide_0).read(vec<uint,2>(((_S210)).xy), uint(((_S210)).z))).w;
                if(qZ_1 > 9.9999997473787516e-06f)
                {

                    float3 d_5 = camOrg_6 + float3(qZ_1)  * (_S196 + float3(float(_S207))  * _S191 + float3(float(_S206.y))  * _S192) - p_3;
                    float d2_1 = dot(d_5, d_5);
                    float falloff_1 = saturate(1.0f - d2_1 * _S179);

#line 1145
                    bool _S211;
                    if(falloff_1 > 0.0f)
                    {

#line 1146
                        _S211 = d2_1 > 9.99999993922529029e-09f;

#line 1146
                    }
                    else
                    {

#line 1146
                        _S211 = false;

#line 1146
                    }

#line 1146
                    if(_S211)
                    {

#line 1146
                        maxOccNeg_1 = max(maxOccNeg_0, saturate(dot(d_5, n_9) * rsqrt(d2_1) - 0.05000000074505806f) * falloff_1);

#line 1146
                    }
                    else
                    {

#line 1146
                        maxOccNeg_1 = maxOccNeg_0;

#line 1146
                    }

#line 1140
                }
                else
                {

#line 1140
                    maxOccNeg_1 = maxOccNeg_0;

#line 1140
                }

#line 1137
            }
            else
            {

#line 1137
                maxOccNeg_1 = maxOccNeg_0;

#line 1137
            }

#line 1114
            uint _S212 = k_2 + 1U;

#line 1114
            maxOccPos_0 = maxOccPos_1;

#line 1114
            maxOccNeg_0 = maxOccNeg_1;

#line 1114
            k_2 = _S212;

#line 1114
        }

#line 1154
        float occSum_1 = occSum_0 + (maxOccPos_0 + maxOccNeg_0);

#line 1107
        s_4 = s_4 + 1U;

#line 1107
        occSum_0 = occSum_1;

#line 1107
    }

#line 1158
    return pow(saturate(1.0f - occSum_0 * 0.18999999761581421f), aoStrength_0);
}


#line 1055
float3 gtaoMultiBounce_0(float ao_0, float3 albedo_0)
{



    float3 _S213 = float3(ao_0) ;

#line 1060
    return max(_S213, ((_S213 * (float3(2.0404000282287598f)  * albedo_0 - float3(0.33239999413490295f) ) + (float3(-4.795100212097168f)  * albedo_0 + float3(0.64170002937316895f) )) * _S213 + (float3(2.7551999092102051f)  * albedo_0 + float3(0.69029998779296875f) )) * _S213);
}


#line 246
float3 sampleVndfWorld_0(float3 wo_0, float3 n_10, float alpha_1, float u1_2, float u2_2)
{
    thread float3 t_7;

#line 248
    thread float3 b_5;
    basis_0(n_10, &t_7, &b_5);

    float3 vh_0 = normalize(float3(alpha_1 * dot(wo_0, t_7), alpha_1 * dot(wo_0, b_5), max(dot(wo_0, n_10), 9.9999997473787516e-05f)));
    float _S214 = vh_0.x;

#line 252
    float _S215 = vh_0.y;

#line 252
    float lensq_0 = _S214 * _S214 + _S215 * _S215;

#line 252
    float3 t1_0;
    if(lensq_0 > 0.0f)
    {

#line 253
        t1_0 = float3(- _S215, _S214, 0.0f) * float3(rsqrt(lensq_0)) ;

#line 253
    }
    else
    {

#line 253
        t1_0 = float3(1.0f, 0.0f, 0.0f);

#line 253
    }

    float r_4 = sqrt(max(u1_2, 0.0f));
    float phi_2 = 6.2831854820251465f * u2_2;
    float a_3 = r_4 * cos(phi_2);

    float s_5 = 0.5f * (1.0f + vh_0.z);
    float _S216 = 1.0f - a_3 * a_3;

#line 260
    float bs_0 = (1.0f - s_5) * sqrt(max(_S216, 0.0f)) + s_5 * (r_4 * sin(phi_2));
    float3 nh_0 = float3(a_3)  * t1_0 + float3(bs_0)  * cross(vh_0, t1_0) + float3(sqrt(max(0.0f, _S216 - bs_0 * bs_0)))  * vh_0;
    float3 hL_0 = normalize(float3(alpha_1 * nh_0.x, alpha_1 * nh_0.y, max(0.0f, nh_0.z)));
    return normalize(t_7 * float3(hL_0.x)  + b_5 * float3(hL_0.y)  + n_10 * float3(hL_0.z) );
}


#line 98
float G1_0(float cosT_0, float alpha_2)
{
    float a2_0 = alpha_2 * alpha_2;

    return 2.0f * cosT_0 / (cosT_0 + sqrt(a2_0 + (1.0f - a2_0) * (cosT_0 * cosT_0)));
}


#line 277
float3 schlick_0(float3 f0_0, float c_3)
{
    float m_0 = 1.0f - c_3;
    float m2_0 = m_0 * m_0;
    return f0_0 + (float3(1.0f)  - f0_0) * float3((m2_0 * m2_0 * m_0)) ;
}


#line 825
float3 traceSpecularChain_0(float3 curOrg_0, float3 curDir_0, float3 thr_0, float3 camOrg_7, float baseCell_7, bool useHashCache_2, uint seed_5, KernelContext_0 thread* kernelContext_21)
{

#line 832
    bool cacheHit_1;

    if(kernelContext_21->params_0[7U] > 0U)
    {

#line 834
        cacheHit_1 = kernelContext_21->params_0[8U] > 0U;

#line 834
    }
    else
    {

#line 834
        cacheHit_1 = false;

#line 834
    }

#line 834
    float _S217 = pf_0(14U, kernelContext_21);

#line 834
    float _S218 = pf_0(15U, kernelContext_21);

#line 834
    float _S219 = pf_0(16U, kernelContext_21);
    float3 _S220 = float3(_S217, _S218, _S219);

    bool _S221 = kernelContext_21->params_0[9U] != 0U;

#line 837
    float3 hitP_4 = curDir_0;

#line 837
    uint bounce_0 = 0U;

#line 837
    float3 bgInc_0 = curOrg_0;

#line 837
    float3 _S222 = thr_0;
    for(;;)
    {

#line 838
        if(bounce_0 < 8U)
        {
        }
        else
        {

#line 838
            break;
        }
        thread RayDesc_0 ray_2;
        (&ray_2)->Origin_0 = bgInc_0;
        (&ray_2)->Direction_0 = hitP_4;
        (&ray_2)->TMin_0 = 0.0f;
        (&ray_2)->TMax_0 = 1.00000001504746622e+30f;
        thread raytracing::intersection_query<raytracing::triangle_data, raytracing::instancing> q_2;
        (&q_2)->reset({ (ray_2.Origin_0), (ray_2.Direction_0), (ray_2.TMin_0), (ray_2.TMax_0) }, (kernelContext_21->scene_0), (255U), _slang_ray_flags_to_intersection_params((1U)));
        for(;;)
        {

#line 847
            bool _S223 = ((&q_2)->next());

#line 847
            if(_S223)
            {
            }
            else
            {

#line 847
                break;
            }

#line 847
        }

        uint _S224 = (_slang_committed_intersection_type_to_uint((&q_2)->get_committed_intersection_type()));

#line 849
        if(_S224 != 1U)
        {

#line 850
            if(cacheHit_1)
            {

#line 850
                float3 _S225 = envRadiance_0(hitP_4, kernelContext_21);

#line 850
                hitP_4 = _S225;

#line 850
            }
            else
            {

#line 850
                hitP_4 = _S220;

#line 850
            }

#line 850
            return _S222 * hitP_4;
        }
        uint instIdx_5 = ((&q_2)->get_committed_instance_id());
        uint prim_3 = ((&q_2)->get_committed_primitive_id());
        float2 bary_3 = ((&q_2)->get_committed_triangle_barycentric_coord());

#line 854
        bool _S226;
        if(_S221)
        {

#line 855
            float _S227 = opacityAtGi_0(instIdx_5, prim_3, bary_3, kernelContext_21);


            if(_S227 < 0.05000000074505806f)
            {

#line 858
                _S226 = true;

#line 858
            }
            else
            {

#line 858
                if(_S227 < 0.99000000953674316f)
                {

#line 858
                    _S226 = (hash01_0(seed_5 + 401U + bounce_0 * 53U)) > _S227;

#line 858
                }
                else
                {

#line 858
                    _S226 = false;

#line 858
                }

#line 858
            }

#line 858
            if(_S226)
            {
                float _S228 = ((&q_2)->get_committed_distance());

#line 860
                bgInc_0 = bgInc_0 + hitP_4 * float3((_S228 + 0.0010000000474974513f)) ;
                bounce_0 = bounce_0 + 1U;

#line 838
                continue;
            }

#line 855
        }

#line 864
        uint inst_3 = instIdx_5 * 16U;
        uint vo_2 = kernelContext_21->instances_0[inst_3];
        uint tri_2 = kernelContext_21->instances_0[inst_3 + 1U] + 3U * prim_3;
        uint mi_2 = kernelContext_21->instances_0[inst_3 + 2U] * 36U;

        uint i0_1 = kernelContext_21->indices_0[tri_2] + vo_2;
        uint i1_1 = kernelContext_21->indices_0[tri_2 + 1U] + vo_2;
        uint i2_1 = kernelContext_21->indices_0[tri_2 + 2U] + vo_2;

#line 871
        InstXform_0 _S229 = loadInstXform_0(inst_3 + 4U, kernelContext_21);

#line 871
        float3 _S230 = vertexPos_0(i0_1, kernelContext_21);

#line 871
        thread InstXform_0 _S231 = _S229;

#line 871
        float3 _S232 = xformPoint_0(&_S231, _S230);

#line 871
        float3 _S233 = vertexPos_0(i1_1, kernelContext_21);

#line 871
        thread InstXform_0 _S234 = _S229;

#line 871
        float3 _S235 = xformPoint_0(&_S234, _S233);

#line 871
        float3 _S236 = vertexPos_0(i2_1, kernelContext_21);

#line 871
        thread InstXform_0 _S237 = _S229;

#line 871
        float3 _S238 = xformPoint_0(&_S237, _S236);

#line 876
        float b1_2 = bary_3.x;
        float b2_2 = bary_3.y;
        float b0_1 = 1.0f - b1_2 - b2_2;

#line 878
        float3 _S239 = float3(b0_1) ;

#line 878
        float3 _S240 = float3(b1_2) ;

#line 878
        float3 _S241 = float3(b2_2) ;
        float3 hitP_5 = _S239 * _S232 + _S240 * _S235 + _S241 * _S238;

        float3 ng_2 = normalize(cross(_S235 - _S232, _S238 - _S232));
        bool outside_1 = (dot(ng_2, hitP_4)) <= 0.0f;

#line 882
        float3 ngFace_0;
        if(outside_1)
        {

#line 883
            ngFace_0 = ng_2;

#line 883
        }
        else
        {

#line 883
            ngFace_0 = - ng_2;

#line 883
        }

#line 883
        float3 _S242 = vertexNormal_0(i0_1, kernelContext_21);

#line 883
        float3 _S243 = vertexNormal_0(i1_1, kernelContext_21);

#line 883
        float3 _S244 = vertexNormal_0(i2_1, kernelContext_21);

#line 888
        float3 nsObj_1 = _S239 * _S242 + _S240 * _S243 + _S241 * _S244;
        float3 _S245 = float3(0.0f) ;


        bool hasSmooth_0 = (dot(nsObj_1, nsObj_1)) > 9.999999960041972e-13f;

#line 892
        float3 ns_2;

#line 892
        float3 wn0_0;

#line 892
        float3 wn1_0;

#line 892
        float3 wn2_0;
        if(hasSmooth_0)
        {

#line 893
            thread InstXform_0 _S246 = _S229;

#line 893
            NormalXform_0 _S247 = makeNormalXform_0(&_S246);

#line 893
            thread NormalXform_0 _S248 = _S247;

#line 893
            float3 _S249 = xformNormal_0(&_S248, _S242);

#line 893
            thread NormalXform_0 _S250 = _S247;

#line 893
            float3 _S251 = xformNormal_0(&_S250, _S243);

#line 893
            thread NormalXform_0 _S252 = _S247;

#line 893
            float3 _S253 = xformNormal_0(&_S252, _S244);

#line 899
            float3 ns_3 = normalize(_S239 * _S249 + _S240 * _S251 + _S241 * _S253);
            if((dot(ns_3, ng_2)) < 0.0f)
            {

#line 900
                ns_2 = - ns_3;

#line 900
            }
            else
            {

#line 900
                ns_2 = ns_3;

#line 900
            }

#line 900
            wn0_0 = _S249;

#line 900
            wn1_0 = _S251;

#line 900
            wn2_0 = _S253;

#line 893
        }
        else
        {

#line 893
            ns_2 = ng_2;

#line 893
            wn0_0 = _S245;

#line 893
            wn1_0 = _S245;

#line 893
            wn2_0 = _S245;

#line 893
        }

#line 893
        float3 nFace_0;

#line 903
        if(outside_1)
        {

#line 903
            nFace_0 = ns_2;

#line 903
        }
        else
        {

#line 903
            nFace_0 = - ns_2;

#line 903
        }

        float3 hitAlb_4 = float3(kernelContext_21->materials_0[mi_2], kernelContext_21->materials_0[mi_2 + 1U], kernelContext_21->materials_0[mi_2 + 2U]);
        float3 hitEm_4 = float3(kernelContext_21->materials_0[mi_2 + 3U], kernelContext_21->materials_0[mi_2 + 4U], kernelContext_21->materials_0[mi_2 + 5U]);
        float hitMetal_4 = kernelContext_21->materials_0[mi_2 + 6U];
        float hitRough_0 = kernelContext_21->materials_0[mi_2 + 7U];
        uint texBase_1 = uint(kernelContext_21->materials_0[mi_2 + 10U]);
        uint texMR_1 = uint(kernelContext_21->materials_0[mi_2 + 11U]);
        uint texEm_1 = uint(kernelContext_21->materials_0[mi_2 + 12U]);
        bool _S254 = texBase_1 > 0U;

#line 912
        if(_S254)
        {

#line 912
            _S226 = true;

#line 912
        }
        else
        {

#line 912
            _S226 = texMR_1 > 0U;

#line 912
        }

#line 912
        bool _S255;

#line 912
        if(_S226)
        {

#line 912
            _S255 = true;

#line 912
        }
        else
        {

#line 912
            _S255 = texEm_1 > 0U;

#line 912
        }

#line 912
        float3 hitAlb_5;

#line 912
        float3 hitEm_5;

#line 912
        float hitMetal_5;

#line 912
        float hitRough_1;

#line 912
        if(_S255)
        {
            uint _S256 = 2U * i0_1;
            uint _S257 = 2U * i1_1;
            uint _S258 = 2U * i2_1;
            float2 uv_2 = float2(b0_1)  * float2(kernelContext_21->uvs_0[_S256], kernelContext_21->uvs_0[_S256 + 1U]) + float2(b1_2)  * float2(kernelContext_21->uvs_0[_S257], kernelContext_21->uvs_0[_S257 + 1U]) + float2(b2_2)  * float2(kernelContext_21->uvs_0[_S258], kernelContext_21->uvs_0[_S258 + 1U]);
            if(_S254)
            {

#line 918
                hitAlb_5 = hitAlb_4 * (((&kernelContext_21->texHeap_0->textures_0)->data_0[texBase_1 - 1U]).sample((kernelContext_21->texHeap_0->linearSampler_0), (uv_2), level((2.0f)))).xyz;

#line 918
            }
            else
            {

#line 918
                hitAlb_5 = hitAlb_4;

#line 918
            }

#line 924
            if(texMR_1 > 0U)
            {


                float2 hRM_0 = (((&kernelContext_21->texHeap_0->textures_0)->data_0[texMR_1 - 1U]).sample((kernelContext_21->texHeap_0->linearSampler_0), (uv_2), level((2.0f)))).yz;
                float hitRough_2 = hitRough_0 * hRM_0.x;

#line 929
                hitMetal_5 = hitMetal_4 * hRM_0.y;

#line 929
                hitRough_1 = hitRough_2;

#line 924
            }
            else
            {

#line 924
                hitMetal_5 = hitMetal_4;

#line 924
                hitRough_1 = hitRough_0;

#line 924
            }

#line 932
            if(texEm_1 > 0U)
            {

#line 932
                hitEm_5 = hitEm_4 * (((&kernelContext_21->texHeap_0->textures_0)->data_0[texEm_1 - 1U]).sample((kernelContext_21->texHeap_0->linearSampler_0), (uv_2), level((2.0f)))).xyz;

#line 932
            }
            else
            {

#line 932
                hitEm_5 = hitEm_4;

#line 932
            }

#line 912
        }
        else
        {

#line 912
            hitMetal_5 = hitMetal_4;

#line 912
            hitRough_1 = hitRough_0;

#line 912
            hitAlb_5 = hitAlb_4;

#line 912
            hitEm_5 = hitEm_4;

#line 912
        }

#line 939
        float hitTrans_0 = kernelContext_21->materials_0[mi_2 + 8U];
        float _S259 = max(kernelContext_21->materials_0[mi_2 + 9U], 1.0010000467300415f);
        uint bSeed_0 = seed_5 + bounce_0 * 97U;

#line 941
        bool _S260;


        if(hitTrans_0 > 0.0099999997764825821f)
        {

#line 944
            _S260 = (hash01_0(bSeed_0 + 19U)) < (hitTrans_0 * (1.0f - hitMetal_5));

#line 944
        }
        else
        {

#line 944
            _S260 = false;

#line 944
        }

#line 944
        bool _S261;

#line 944
        float3 hHit_0;

#line 944
        float3 hHit_1;

#line 944
        float3 refl_0;

#line 944
        float eta_1;

#line 944
        if(_S260)
        {
            if(outside_1)
            {

#line 946
                eta_1 = _S259;

#line 946
            }
            else
            {

#line 946
                eta_1 = 1.0f / _S259;

#line 946
            }
            float3 woHit_0 = - hitP_4;
            float _S262 = max(hitRough_1 * hitRough_1, 0.0010000000474974513f);

            if(hitRough_1 > 0.019999999552965164f)
            {

#line 950
                hHit_0 = sampleVndfWorld_0(woHit_0, nFace_0, _S262, hash01_0(bSeed_0 + 31U), hash01_0(bSeed_0 + 47U));

#line 950
            }
            else
            {

#line 950
                hHit_0 = nFace_0;

#line 950
            }

            if((dot(woHit_0, hHit_0)) <= 0.0f)
            {

#line 952
                hHit_1 = nFace_0;

#line 952
            }
            else
            {

#line 952
                hHit_1 = hHit_0;

#line 952
            }

            float _S263 = max(dot(woHit_0, hHit_1), 9.9999997473787516e-05f);
            float fHit_0 = fresnelDielectric_0(_S263, eta_1);
            float rHit_0 = 1.0f / eta_1;
            float _S264 = rHit_0 * rHit_0;

#line 957
            float kHit_0 = 1.0f - _S264 * (1.0f - _S263 * _S263);

            if(kHit_0 <= 0.0f)
            {

#line 959
                _S261 = true;

#line 959
            }
            else
            {

#line 959
                _S261 = (hash01_0(bSeed_0 + 67U)) < fHit_0;

#line 959
            }

#line 959
            float3 _S265;

#line 959
            float3 _S266;

#line 959
            if(_S261)
            {
                float3 refl_1 = normalize(reflect(hitP_4, hHit_1));
                if((dot(refl_1, ngFace_0)) <= 0.0f)
                {

#line 962
                    refl_0 = normalize(reflect(hitP_4, ngFace_0));

#line 962
                }
                else
                {

#line 962
                    refl_0 = refl_1;

#line 962
                }

#line 962
                _S265 = hitP_5 + ngFace_0 * float3(0.0010000000474974513f) ;

#line 962
                _S266 = _S222;

#line 959
            }
            else
            {

#line 969
                float3 _S267 = - woHit_0 * float3(rHit_0) ;

#line 969
                float3 refr_0 = normalize(_S267 + float3((rHit_0 * _S263 - sqrt(kHit_0)))  * hHit_1);
                if((dot(refr_0, ngFace_0)) >= 0.0f)
                {
                    float _S268 = max(dot(woHit_0, ngFace_0), 9.9999997473787516e-05f);
                    float kG_0 = 1.0f - _S264 * (1.0f - _S268 * _S268);
                    if(kG_0 <= 0.0f)
                    {

                        float3 _S269 = hitP_5 + ngFace_0 * float3(0.0010000000474974513f) ;

#line 977
                        hitP_4 = normalize(reflect(hitP_4, ngFace_0));

#line 977
                        bgInc_0 = _S269;
                        bounce_0 = bounce_0 + 1U;

#line 838
                        continue;
                    }

#line 838
                    refl_0 = normalize(_S267 + float3((rHit_0 * _S268 - sqrt(kG_0)))  * ngFace_0);

#line 970
                }
                else
                {

#line 970
                    refl_0 = refr_0;

#line 970
                }

#line 984
                float3 _S270 = _S222 * (hitAlb_5 * float3(_S264) );

#line 984
                _S265 = hitP_5 - ngFace_0 * float3(0.0010000000474974513f) ;

#line 984
                _S266 = _S270;

#line 959
            }

#line 959
            hitP_4 = refl_0;

#line 959
            bgInc_0 = _S265;

#line 959
            _S222 = _S266;

#line 986
            bounce_0 = bounce_0 + 1U;

#line 838
            continue;
        }

#line 990
        if(hitMetal_5 > 0.69999998807907104f)
        {

#line 990
            _S261 = hitRough_1 < 0.34999999403953552f;

#line 990
        }
        else
        {

#line 990
            _S261 = false;

#line 990
        }

#line 990
        bool _S271;

#line 990
        if(_S261)
        {

#line 990
            _S271 = bounce_0 < 7U;

#line 990
        }
        else
        {

#line 990
            _S271 = false;

#line 990
        }

#line 990
        if(_S271)
        {
            float3 woHit_1 = - hitP_4;
            float _S272 = max(hitRough_1 * hitRough_1, 0.0010000000474974513f);
            bool _S273 = hitRough_1 > 0.019999999552965164f;
            if(_S273)
            {

#line 995
                hHit_0 = sampleVndfWorld_0(woHit_1, nFace_0, _S272, hash01_0(bSeed_0 + 31U), hash01_0(bSeed_0 + 47U));

#line 995
            }
            else
            {

#line 995
                hHit_0 = nFace_0;

#line 995
            }

            float3 refl_2 = normalize(reflect(hitP_4, hHit_0));
            if((dot(refl_2, ngFace_0)) <= 0.0f)
            {

#line 998
                hHit_1 = normalize(reflect(hitP_4, ngFace_0));

#line 998
            }
            else
            {

#line 998
                hHit_1 = refl_2;

#line 998
            }

            float _S274 = max(dot(hHit_1, nFace_0), 9.9999997473787516e-05f);
            if(_S273)
            {

#line 1001
                eta_1 = G1_0(_S274, _S272);

#line 1001
            }
            else
            {

#line 1001
                eta_1 = 1.0f;

#line 1001
            }

#line 1001
            bool _S275;
            if(kernelContext_21->params_0[10U] != 0U)
            {

#line 1002
                _S275 = _S273;

#line 1002
            }
            else
            {

#line 1002
                _S275 = false;

#line 1002
            }
            if(_S275)
            {

#line 1003
                float _S276 = ggxAlbedo_0(max(dot(woHit_1, nFace_0), 9.9999997473787516e-05f), _S272, kernelContext_21);

#line 1003
                refl_0 = float3(1.0f)  + hitAlb_5 * float3((1.0f / max(_S276, 0.05000000074505806f) - 1.0f)) ;

#line 1003
            }
            else
            {

#line 1003
                refl_0 = float3(1.0f) ;

#line 1003
            }

            float3 _S277 = _S222 * (schlick_0(hitAlb_5, max(dot(woHit_1, hHit_0), 0.0f)) * float3(eta_1)  * refl_0);

            float3 _S278 = hitP_5 + ngFace_0 * float3(0.0010000000474974513f) ;

#line 1007
            hitP_4 = hHit_1;

#line 1007
            bgInc_0 = _S278;

#line 1007
            _S222 = _S277;
            bounce_0 = bounce_0 + 1U;

#line 838
            continue;
        }

#line 1013
        if(hasSmooth_0)
        {

#line 1013
            hitP_4 = shadingPointOffset_0(hitP_5, _S232, _S235, _S238, wn0_0, wn1_0, wn2_0, b1_2, b2_2, ngFace_0);

#line 1013
        }
        else
        {

#line 1013
            hitP_4 = hitP_5;

#line 1013
        }



        thread float3 cachedIndirect_2 = _S245;
        float2 hj_0 = float2(hash01_0(bSeed_0 + 61U), hash01_0(bSeed_0 + 67U));
        if(useHashCache_2)
        {

#line 1019
            bool _S279 = hashQuery_0(hitP_4, nFace_0, camOrg_7, baseCell_7, hj_0, &cachedIndirect_2, kernelContext_21);

#line 1019
            cacheHit_1 = _S279;

#line 1019
        }
        else
        {

#line 1019
            cacheHit_1 = false;

#line 1019
        }
        bool _S280 = !cacheHit_1;

#line 1020
        if(_S280)
        {

#line 1020
            cacheHit_1 = true;

#line 1020
        }
        else
        {

#line 1020
            if(useHashCache_2)
            {

#line 1020
                cacheHit_1 = (hash01_0(bSeed_0 + 71U)) < 0.25f;

#line 1020
            }
            else
            {

#line 1020
                cacheHit_1 = false;

#line 1020
            }

#line 1020
        }

#line 1020
        if(cacheHit_1)
        {

#line 1020
            float3 _S281 = traceRtBounce_0(hitP_4 + ngFace_0 * float3(0.0010000000474974513f) , cosineHemisphere_0(hash01_0(bSeed_0 + 79U), hash01_0(bSeed_0 + 83U), nFace_0), camOrg_7, baseCell_7, useHashCache_2, false, bSeed_0 + 89U, kernelContext_21);

#line 1020
            float _S282 = pf_0(54U, kernelContext_21);

#line 1026
            if(_S282 > 0.0f)
            {
                float l_2 = lum_0(_S281);
                if(l_2 > _S282)
                {

#line 1029
                    bgInc_0 = _S281 * float3((_S282 / l_2)) ;

#line 1029
                }
                else
                {

#line 1029
                    bgInc_0 = _S281;

#line 1029
                }

#line 1026
            }
            else
            {

#line 1026
                bgInc_0 = _S281;

#line 1026
            }

#line 1032
            float3 _S283 = max(bgInc_0, _S245);
            if(useHashCache_2)
            {

#line 1033
                hashDeposit_0(hitP_4, nFace_0, camOrg_7, baseCell_7, _S283, kernelContext_21);

#line 1033
            }

            if(_S280)
            {

#line 1036
                cachedIndirect_2 = _S283;

#line 1035
            }

#line 1020
        }

#line 1020
        float3 _S284 = shadeOpaqueHitIndirect_0(instIdx_5, hitP_4, ngFace_0, nFace_0, hitAlb_5, hitEm_5, hitMetal_5, cachedIndirect_2, true, bSeed_0 + 13U, kernelContext_21);

#line 1038
        return _S222 * _S284;
    }



    return float3(0.0f) ;
}


#line 1163
[[kernel]] void gi_trace(uint3 tid_1 [[thread_position_in_grid]], uint device* params_1 [[buffer(13)]], texture2d<uint, access::sample> curIds_1 [[texture(1)]], texture2d<float, access::sample> curGuide_1 [[texture(0)]], float device* albedoDepth_1 [[buffer(12)]], texture2d<float, access::read_write> texSpecOut_1 [[texture(7)]], float device* materials_1 [[buffer(5)]], texture2d<float, access::read_write> texIndirectOut_1 [[texture(6)]], uint device* lights_1 [[buffer(6)]], float device* curMotion_1 [[buffer(19)]], texture2d<float, access::sample> prevDirect_1 [[texture(2)]], texture2d<float, access::sample> prevIndirect_1 [[texture(3)]], texture2d<float, access::sample> prevSpec_1 [[texture(4)]], texture2d<float, access::sample> prevEmissive_1 [[texture(5)]], metal::raytracing::acceleration_structure<metal::raytracing::instancing> scene_1 [[buffer(1)]], uint device* instances_1 [[buffer(4)]], uint device* indices_1 [[buffer(3)]], float device* uvs_1 [[buffer(10)]], TexHeap_default_0 constant* texHeap_1 [[buffer(0)]], float device* envPixels_1 [[buffer(9)]], float device* positions_1 [[buffer(2)]], float device* vnormals_1 [[buffer(11)]], uint device* hashKeys_1 [[buffer(14)]], float device* hashRadiance_1 [[buffer(16)]], float device* emitCdf_1 [[buffer(8)]], float device* emitters_1 [[buffer(7)]], uint device* hashAccum_1 [[buffer(15)]], float device* beautyOut_1 [[buffer(17)]], float device* lightingOut_1 [[buffer(18)]])
{

#line 1163
    thread KernelContext_0 kernelContext_22;

#line 1163
    (&kernelContext_22)->params_0 = params_1;

#line 1163
    (&kernelContext_22)->curIds_0 = curIds_1;

#line 1163
    (&kernelContext_22)->curGuide_0 = curGuide_1;

#line 1163
    (&kernelContext_22)->albedoDepth_0 = albedoDepth_1;

#line 1163
    (&kernelContext_22)->texSpecOut_0 = texSpecOut_1;

#line 1163
    (&kernelContext_22)->materials_0 = materials_1;

#line 1163
    (&kernelContext_22)->texIndirectOut_0 = texIndirectOut_1;

#line 1163
    (&kernelContext_22)->lights_0 = lights_1;

#line 1163
    (&kernelContext_22)->curMotion_0 = curMotion_1;

#line 1163
    (&kernelContext_22)->prevDirect_0 = prevDirect_1;

#line 1163
    (&kernelContext_22)->prevIndirect_0 = prevIndirect_1;

#line 1163
    (&kernelContext_22)->prevSpec_0 = prevSpec_1;

#line 1163
    (&kernelContext_22)->prevEmissive_0 = prevEmissive_1;

#line 1163
    (&kernelContext_22)->scene_0 = scene_1;

#line 1163
    (&kernelContext_22)->instances_0 = instances_1;

#line 1163
    (&kernelContext_22)->indices_0 = indices_1;

#line 1163
    (&kernelContext_22)->uvs_0 = uvs_1;

#line 1163
    (&kernelContext_22)->texHeap_0 = texHeap_1;

#line 1163
    (&kernelContext_22)->envPixels_0 = envPixels_1;

#line 1163
    (&kernelContext_22)->positions_0 = positions_1;

#line 1163
    (&kernelContext_22)->vnormals_0 = vnormals_1;

#line 1163
    (&kernelContext_22)->hashKeys_0 = hashKeys_1;

#line 1163
    (&kernelContext_22)->hashRadiance_0 = hashRadiance_1;

#line 1163
    (&kernelContext_22)->emitCdf_0 = emitCdf_1;

#line 1163
    (&kernelContext_22)->emitters_0 = emitters_1;

#line 1163
    (&kernelContext_22)->hashAccum_0 = hashAccum_1;

#line 1163
    (&kernelContext_22)->beautyOut_0 = beautyOut_1;

#line 1163
    (&kernelContext_22)->lightingOut_0 = lightingOut_1;

    uint w_5 = params_1[0U];
    uint h_5 = params_1[1U];
    uint _S285 = tid_1.x;

#line 1167
    bool useSS_0;

#line 1167
    if(_S285 >= w_5)
    {

#line 1167
        useSS_0 = true;

#line 1167
    }
    else
    {

#line 1167
        useSS_0 = (tid_1.y) >= h_5;

#line 1167
    }

#line 1167
    if(useSS_0)
    {

#line 1168
        return;
    }
    uint2 _S286 = tid_1.xy;

#line 1170
    int2 _S287 = int2(_S286);
    int3 _S288 = int3(_S287, int(0));

#line 1171
    uint2 hid_0 = (((&kernelContext_22)->curIds_0).read(vec<uint,2>(((_S288)).xy), uint(((_S288)).z)).xy);
    uint _S289 = hid_0.x;

#line 1172
    if(_S289 == 0U)
    {

#line 1173
        return;
    }
    uint _S290 = tid_1.y;

#line 1175
    uint pixel_0 = _S290 * w_5 + _S285;
    float4 guide_0 = (((&kernelContext_22)->curGuide_0).read(vec<uint,2>(((_S288)).xy), uint(((_S288)).z)));


    uint _S291 = 4U * pixel_0;

#line 1179
    float depth_1 = (&kernelContext_22)->albedoDepth_0[_S291 + 3U];
    if(depth_1 <= 9.9999997473787516e-06f)
    {

#line 1181
        return;
    }
    uint _S292 = max((&kernelContext_22)->params_0[48U], 1U);
    uint _S293 = max((&kernelContext_22)->params_0[49U], 1U);

#line 1184
    float _S294 = pf_0(2U, &kernelContext_22);

    float aspect_4 = float(_S292) / float(_S293);

#line 1186
    float _S295 = pf_0(50U, &kernelContext_22);

#line 1186
    float _S296 = pf_0(51U, &kernelContext_22);

    if(_S292 == w_5)
    {

#line 1188
        useSS_0 = _S293 == h_5;

#line 1188
    }
    else
    {

#line 1188
        useSS_0 = false;

#line 1188
    }

#line 1188
    uint2 vbufCoord_0;
    if(useSS_0)
    {

#line 1189
        vbufCoord_0 = _S286;

#line 1189
    }
    else
    {

#line 1191
        uint _S297 = (_S285 * 2U + 1U) * _S292 / (2U * w_5);

#line 1191
        uint _S298 = min(_S297, _S292 - 1U);
        uint _S299 = (_S290 * 2U + 1U) * _S293 / (2U * h_5);

#line 1192
        vbufCoord_0 = uint2(_S298, min(_S299, _S293 - 1U));

#line 1189
    }



    float2 pxRay_0 = float2(float(vbufCoord_0.x) + 0.5f - _S295, float(vbufCoord_0.y) + 0.5f - _S296);

#line 1193
    float _S300 = pf_0(24U, &kernelContext_22);

#line 1193
    float _S301 = pf_0(28U, &kernelContext_22);

#line 1193
    float _S302 = pf_0(32U, &kernelContext_22);
    float3 camOrg_8 = float3(_S300, _S301, _S302);
    thread float3 camDir_1;

#line 1195
    float3 _S303 = pixelRayDir_0(pxRay_0, _S292, _S293, _S294, aspect_4, &camDir_1, &kernelContext_22);


    float3 p_4 = camOrg_8 + _S303 * float3((depth_1 / max(- camDir_1.z, 9.9999997473787516e-05f))) ;
    float3 wo_1 = - _S303;
    float3 n_11 = normalize(guide_0.xyz);

#line 1200
    float3 n_12;
    if((dot(wo_1, n_11)) < 0.0f)
    {

#line 1201
        n_12 = - n_11;

#line 1201
    }
    else
    {

#line 1201
        n_12 = n_11;

#line 1201
    }


    float3 albedo_1 = float3((&kernelContext_22)->albedoDepth_0[_S291], (&kernelContext_22)->albedoDepth_0[_S291 + 1U], (&kernelContext_22)->albedoDepth_0[_S291 + 2U]);

    uint mi_3 = (hid_0.y - 1U) * 36U;
    float4 _S304 = (((&kernelContext_22)->texSpecOut_0).read(vec<uint,2>(((_S287)).xy)));
    float _S305 = (&kernelContext_22)->materials_0[mi_3 + 6U];
    float _S306 = (&kernelContext_22)->materials_0[mi_3 + 7U];
    float _S307 = _S304.w;

#line 1210
    float rough_0;

#line 1210
    float metallic_0;

#line 1210
    if(_S307 >= 0.0f)
    {
        uint code_0 = uint(round(_S307));
        float sr_0 = float(code_0 & 63U) * 0.01587301678955555f;

        float _S308 = float((code_0 >> 6U) & 31U) * 0.032258063554763794f;

#line 1215
        rough_0 = sr_0 * sr_0;

#line 1215
        metallic_0 = _S308;

#line 1210
    }
    else
    {

#line 1210
        rough_0 = _S306;

#line 1210
        metallic_0 = _S305;

#line 1210
    }

#line 1217
    float transmission_0 = (&kernelContext_22)->materials_0[mi_3 + 8U];
    float _S309 = max((&kernelContext_22)->materials_0[mi_3 + 9U], 1.0010000467300415f);
    float coat_0 = (&kernelContext_22)->materials_0[mi_3 + 15U];
    float coatRough_0 = (&kernelContext_22)->materials_0[mi_3 + 16U];
    float volDensity_0 = (&kernelContext_22)->materials_0[mi_3 + 31U];
    float4 _S310 = (((&kernelContext_22)->texIndirectOut_0).read(vec<uint,2>(((_S287)).xy)));
    float giW_0 = _S310.w;

    uint giFlags_0 = (&kernelContext_22)->params_0[52U];
    if((giFlags_0 & 1U) != 0U)
    {

#line 1226
        useSS_0 = (&kernelContext_22)->params_0[55U] != 0U;

#line 1226
    }
    else
    {

#line 1226
        useSS_0 = false;

#line 1226
    }
    bool useSpec_0 = (giFlags_0 & 2U) != 0U;
    bool useCache_0 = (giFlags_0 & 4U) != 0U;
    bool useAo_0 = (giFlags_0 & 8U) != 0U;

#line 1229
    float _S311 = pf_0(53U, &kernelContext_22);
    float _S312 = max(_S311, 0.019999999552965164f);

#line 1230
    float _S313 = pf_0(54U, &kernelContext_22);

#line 1230
    float _S314 = pf_0(56U, &kernelContext_22);

    float _S315 = max(_S314, 0.05000000074505806f);

#line 1232
    float _S316 = pf_0(57U, &kernelContext_22);
    float aoStrength_1 = clamp(_S316, 0.0f, 2.0f);
    bool multiscatter_0 = (&kernelContext_22)->params_0[10U] != 0U;

    uint frameIdx_0 = (&kernelContext_22)->params_0[4U];
    uint seed_6 = ((pixel_0 * 747796405U) ^ (frameIdx_0 * 2654435761U)) ^ 1337U;
    float3 giOrigin_0 = p_4 + n_12 * float3(max(_S312 * 0.05000000074505806f, 0.0020000000949949026f)) ;

    float _S317 = max(dot(wo_1, n_12), 9.9999997473787516e-05f);
    float _S318 = max(rough_0 * rough_0, 0.0010000000474974513f);
    float _S319 = max(coatRough_0 * coatRough_0, 0.0010000000474974513f);
    float fSel_0 = fresnelDielectric_0(_S317, _S309);

#line 1243
    bool willTraceSpec_0;
    if(multiscatter_0)
    {

#line 1244
        willTraceSpec_0 = transmission_0 < 1.0f;

#line 1244
    }
    else
    {

#line 1244
        willTraceSpec_0 = false;

#line 1244
    }

#line 1244
    float fSelEval_0;
    if(willTraceSpec_0)
    {

#line 1245
        float _S320 = ggxAlbedo_0(_S317, _S318, &kernelContext_22);

#line 1245
        fSelEval_0 = fSel_0 * _S320;

#line 1245
    }
    else
    {

#line 1245
        fSelEval_0 = fSel_0;

#line 1245
    }

    float coatP_0 = coat_0 * fresnelDielectric_0(_S317, 1.5f);
    if(multiscatter_0)
    {

#line 1248
        willTraceSpec_0 = coat_0 > 0.0f;

#line 1248
    }
    else
    {

#line 1248
        willTraceSpec_0 = false;

#line 1248
    }

#line 1248
    float coatAtten_0;
    if(willTraceSpec_0)
    {

#line 1249
        float _S321 = ggxAlbedo_0(_S317, _S319, &kernelContext_22);

#line 1249
        coatAtten_0 = coatP_0 * _S321;

#line 1249
    }
    else
    {

#line 1249
        coatAtten_0 = coatP_0;

#line 1249
    }

    if(useSpec_0)
    {

#line 1251
        if(rough_0 < 0.44999998807907104f)
        {

#line 1251
            willTraceSpec_0 = true;

#line 1251
        }
        else
        {

#line 1251
            willTraceSpec_0 = metallic_0 > 0.25f;

#line 1251
        }

#line 1251
        if(willTraceSpec_0)
        {

#line 1251
            willTraceSpec_0 = true;

#line 1251
        }
        else
        {

#line 1251
            willTraceSpec_0 = coat_0 > 0.10000000149011612f;

#line 1251
        }

#line 1251
        if(willTraceSpec_0)
        {

#line 1251
            willTraceSpec_0 = true;

#line 1251
        }
        else
        {

#line 1251
            willTraceSpec_0 = transmission_0 > 0.0099999997764825821f;

#line 1251
        }

#line 1251
    }
    else
    {

#line 1251
        willTraceSpec_0 = false;

#line 1251
    }
    float _S322 = 1.0f - metallic_0;

#line 1252
    float _S323 = 1.0f - coatAtten_0;

#line 1252
    float kD_0 = _S322 * (1.0f - transmission_0) * (1.0f - fSelEval_0) * _S323;


    float3 diffBrdfWeight_0 = float3(kD_0)  * albedo_1;

#line 1255
    bool ssrHit_0;
    if(!willTraceSpec_0)
    {

#line 1256
        ssrHit_0 = transmission_0 < 0.0099999997764825821f;

#line 1256
    }
    else
    {

#line 1256
        ssrHit_0 = false;

#line 1256
    }

#line 1256
    float3 diffBrdfWeight_1;

#line 1256
    if(ssrHit_0)
    {

#line 1256
        diffBrdfWeight_1 = diffBrdfWeight_0 + float3((_S322 * fSelEval_0 * _S323)) ;

#line 1256
    }
    else
    {

#line 1256
        diffBrdfWeight_1 = diffBrdfWeight_0;

#line 1256
    }

#line 1261
    float3 _S324 = float3(0.0f) ;
    float3 _S325 = float3(0.0010000000474974513f) ;

#line 1262
    if(any(diffBrdfWeight_1 > _S325))
    {

#line 1262
        ssrHit_0 = giW_0 > 0.0010000000474974513f;

#line 1262
    }
    else
    {

#line 1262
        ssrHit_0 = false;

#line 1262
    }

#line 1262
    if(ssrHit_0)
    {

#line 1262
        ssrHit_0 = volDensity_0 <= 0.0f;

#line 1262
    }
    else
    {

#line 1262
        ssrHit_0 = false;

#line 1262
    }

#line 1262
    float3 indirectDiffuse_0;

#line 1262
    if(ssrHit_0)
    {
        float2 bnDiff_0 = stBlueNoise2_0(_S286, frameIdx_0, 0U);
        float3 wiDiff_0 = cosineHemisphere_0(bnDiff_0.x, bnDiff_0.y, n_12);

        thread float3 incomingDiff_0 = _S324;

        if(useSS_0)
        {

#line 1269
            bool _S326 = screenSpaceTrace_0(giOrigin_0, wiDiff_0, float(w_5), float(h_5), aspect_4, _S294, _S312, false, stBlueNoise2_0(_S286, frameIdx_0, 1U).x, &incomingDiff_0, &kernelContext_22);

#line 1269
            ssrHit_0 = _S326;

#line 1269
        }
        else
        {

#line 1269
            ssrHit_0 = false;

#line 1269
        }

#line 1275
        if(!ssrHit_0)
        {

#line 1275
            float3 _S327 = traceRtBounce_0(giOrigin_0, wiDiff_0, camOrg_8, _S312, useCache_0, false, seed_6 + 17U, &kernelContext_22);

            incomingDiff_0 = _S327;

#line 1275
        }



        incomingDiff_0 = clampFirefly_0(max(incomingDiff_0, _S324), _S313);



        if(useCache_0)
        {

#line 1283
            hashDeposit_0(p_4, n_12, camOrg_8, _S312, incomingDiff_0, &kernelContext_22);

#line 1283
        }

#line 1283
        indirectDiffuse_0 = diffBrdfWeight_1 * incomingDiff_0;

#line 1262
    }
    else
    {

#line 1262
        indirectDiffuse_0 = _S324;

#line 1262
    }

#line 1288
    float sssMat_0 = (&kernelContext_22)->materials_0[mi_3 + 24U];

    if(sssMat_0 > 0.0010000000474974513f)
    {

#line 1290
        ssrHit_0 = kD_0 > 0.0010000000474974513f;

#line 1290
    }
    else
    {

#line 1290
        ssrHit_0 = false;

#line 1290
    }

#line 1290
    if(ssrHit_0)
    {

#line 1290
        ssrHit_0 = giW_0 > 0.0010000000474974513f;

#line 1290
    }
    else
    {

#line 1290
        ssrHit_0 = false;

#line 1290
    }

#line 1290
    if(ssrHit_0)
    {

#line 1290
        ssrHit_0 = volDensity_0 <= 0.0f;

#line 1290
    }
    else
    {

#line 1290
        ssrHit_0 = false;

#line 1290
    }

#line 1290
    float3 hT_0;

#line 1290
    float3 addedSpec_0;

#line 1290
    float3 indirectDiffuse_1;

#line 1290
    float gtao_0;

#line 1290
    if(ssrHit_0)
    {

        float3 aSss_0 = clamp(albedo_1, _S325, float3(0.99900001287460327f) );

        float3 sssDiffLen_0 = float3((&kernelContext_22)->materials_0[mi_3 + 25U], (&kernelContext_22)->materials_0[mi_3 + 26U], (&kernelContext_22)->materials_0[mi_3 + 27U]) * rsqrt(max(float3(1.0f)  - (float3(1.0f)  - exp(aSss_0 * (float3(-5.094059944152832f)  + aSss_0 * (float3(2.6118800640106201f)  - aSss_0 * float3(4.3180499076843262f) )))), float3(0.014999999664723873f) )) * float3(1.1499999761581421f) ;
        float _S328 = max(sssDiffLen_0.x, max(sssDiffLen_0.y, sssDiffLen_0.z));
        if(_S328 > 9.9999997473787516e-05f)
        {
            uint targetInst_0 = _S289 - 1U;

#line 1299
            uint _S329 = recvMask_0(targetInst_0, &kernelContext_22);

            uint _S330 = (&kernelContext_22)->params_0[5U];

#line 1301
            uint li_1 = 0U;
            for(;;)
            {

#line 1302
                if(li_1 < _S330)
                {
                }
                else
                {

#line 1302
                    break;
                }
                uint o_6 = li_1 * 16U;
                uint kind_1 = (&kernelContext_22)->lights_0[o_6];
                if(kind_1 == 3U)
                {

#line 1306
                    ssrHit_0 = true;

#line 1306
                }
                else
                {

#line 1306
                    ssrHit_0 = ((&kernelContext_22)->lights_0[o_6 + 14U] & _S329) == 0U;

#line 1306
                }

#line 1306
                if(ssrHit_0)
                {

#line 1306
                    indirectDiffuse_1 = indirectDiffuse_0;
                    li_1 = li_1 + 1U;

#line 1307
                    indirectDiffuse_0 = indirectDiffuse_1;

#line 1302
                    continue;
                }

#line 1308
                float3 col_1 = float3((as_type<float>(((&kernelContext_22)->lights_0[o_6 + 1U]))), (as_type<float>(((&kernelContext_22)->lights_0[o_6 + 2U]))), (as_type<float>(((&kernelContext_22)->lights_0[o_6 + 3U])))) * float3((as_type<float>(((&kernelContext_22)->lights_0[o_6 + 4U])))) ;
                float3 vec_1 = float3((as_type<float>(((&kernelContext_22)->lights_0[o_6 + 5U]))), (as_type<float>(((&kernelContext_22)->lights_0[o_6 + 6U]))), (as_type<float>(((&kernelContext_22)->lights_0[o_6 + 7U]))));



                if(kind_1 == 1U)
                {

#line 1313
                    hT_0 = - normalize(vec_1);

#line 1313
                    gtao_0 = 1.00000001504746622e+30f;

#line 1313
                    addedSpec_0 = col_1;

#line 1313
                }
                else
                {

#line 1321
                    float3 toL_2 = vec_1 - p_4;
                    float d2_2 = dot(toL_2, toL_2);
                    float dist_3 = sqrt(d2_2);
                    float3 wi_3 = toL_2 / float3(max(dist_3, 9.9999997473787516e-06f)) ;
                    float3 liRad_2 = col_1 / float3(max(d2_2, 9.9999997473787516e-05f)) ;
                    if(kind_1 == 2U)
                    {

                        float att_1 = saturate(dot(float3((as_type<float>(((&kernelContext_22)->lights_0[o_6 + 8U]))), (as_type<float>(((&kernelContext_22)->lights_0[o_6 + 9U]))), (as_type<float>(((&kernelContext_22)->lights_0[o_6 + 10U])))), - wi_3) * (as_type<float>(((&kernelContext_22)->lights_0[o_6 + 11U]))) + (as_type<float>(((&kernelContext_22)->lights_0[o_6 + 12U]))));

#line 1329
                        hT_0 = liRad_2 * float3((att_1 * att_1)) ;

#line 1326
                    }
                    else
                    {

#line 1326
                        hT_0 = liRad_2;

#line 1326
                    }

#line 1312
                    float3 _S331 = hT_0;

#line 1312
                    hT_0 = wi_3;

#line 1312
                    gtao_0 = dist_3;

#line 1312
                    addedSpec_0 = _S331;
                }

#line 1333
                if((dot(n_12, hT_0)) < 0.05000000074505806f)
                {

                    thread RayDesc_0 sr_1;
                    (&sr_1)->Origin_0 = p_4 - n_12 * float3(0.0040000001899898052f) ;
                    (&sr_1)->Direction_0 = hT_0;
                    (&sr_1)->TMin_0 = 0.0f;
                    (&sr_1)->TMax_0 = _S328 * 3.0f;
                    thread raytracing::intersection_query<raytracing::triangle_data, raytracing::instancing> sq_0;
                    (&sq_0)->reset({ (sr_1.Origin_0), (sr_1.Direction_0), (sr_1.TMin_0), (sr_1.TMax_0) }, ((&kernelContext_22)->scene_0), (255U), _slang_ray_flags_to_intersection_params((1U)));
                    for(;;)
                    {

#line 1343
                        bool _S332 = ((&sq_0)->next());

#line 1343
                        if(_S332)
                        {
                        }
                        else
                        {

#line 1343
                            break;
                        }

#line 1343
                    }
                    uint _S333 = (_slang_committed_intersection_type_to_uint((&sq_0)->get_committed_intersection_type()));

#line 1344
                    bool _S334;

#line 1344
                    if(_S333 == 1U)
                    {

#line 1344
                        uint _S335 = ((&sq_0)->get_committed_instance_id());

#line 1344
                        _S334 = _S335 == targetInst_0;

#line 1344
                    }
                    else
                    {

#line 1344
                        _S334 = false;

#line 1344
                    }

#line 1344
                    if(_S334)
                    {
                        float thick_0 = ((&sq_0)->get_committed_distance());
                        if(thick_0 > 0.0040000001899898052f)
                        {
                            uint ei_0 = targetInst_0 * 16U;
                            uint _S336 = (&kernelContext_22)->instances_0[ei_0 + 1U];

#line 1350
                            uint _S337 = ((&sq_0)->get_committed_primitive_id());

#line 1350
                            uint etri_0 = _S336 + 3U * _S337;
                            uint evo_0 = (&kernelContext_22)->instances_0[ei_0];

#line 1351
                            InstXform_0 _S338 = loadInstXform_0(ei_0 + 4U, &kernelContext_22);

#line 1351
                            float3 _S339 = vertexPos_0((&kernelContext_22)->indices_0[etri_0] + evo_0, &kernelContext_22);

#line 1351
                            thread InstXform_0 _S340 = _S338;

#line 1351
                            float3 _S341 = xformPoint_0(&_S340, _S339);

#line 1351
                            float3 _S342 = vertexPos_0((&kernelContext_22)->indices_0[etri_0 + 1U] + evo_0, &kernelContext_22);

#line 1351
                            thread InstXform_0 _S343 = _S338;

#line 1351
                            float3 _S344 = xformPoint_0(&_S343, _S342);

#line 1351
                            float3 _S345 = vertexPos_0((&kernelContext_22)->indices_0[etri_0 + 2U] + evo_0, &kernelContext_22);

#line 1351
                            thread InstXform_0 _S346 = _S338;

#line 1351
                            float3 _S347 = xformPoint_0(&_S346, _S345);

#line 1356
                            float3 nExit_0 = normalize(cross(_S344 - _S341, _S347 - _S341));
                            if((dot(hT_0, nExit_0)) > 0.0f)
                            {

#line 1357
                                float _S348 = shadowTransmittanceGi_0((&sr_1)->Origin_0 + hT_0 * float3(thick_0)  + nExit_0 * float3(0.0030000000260770321f) , hT_0, gtao_0 * 0.99900001287460327f, &kernelContext_22);



                                if(_S348 > 0.0f)
                                {

#line 1361
                                    indirectDiffuse_1 = indirectDiffuse_0 + diffBrdfWeight_0 / float3(3.1415927410125732f)  * float3(sssMat_0)  * exp(float3(- thick_0)  / max(sssDiffLen_0, _S325)) * float3(_S348)  * float3((0.30000001192092896f + 0.69999998807907104f * saturate(dot(nExit_0, hT_0))))  * addedSpec_0;

#line 1361
                                }
                                else
                                {

#line 1361
                                    indirectDiffuse_1 = indirectDiffuse_0;

#line 1361
                                }

#line 1357
                            }
                            else
                            {

#line 1357
                                indirectDiffuse_1 = indirectDiffuse_0;

#line 1357
                            }

#line 1347
                        }
                        else
                        {

#line 1347
                            indirectDiffuse_1 = indirectDiffuse_0;

#line 1347
                        }

#line 1344
                    }
                    else
                    {

#line 1344
                        indirectDiffuse_1 = indirectDiffuse_0;

#line 1344
                    }

#line 1333
                }
                else
                {

#line 1333
                    indirectDiffuse_1 = indirectDiffuse_0;

#line 1333
                }

#line 1302
                li_1 = li_1 + 1U;

#line 1302
                indirectDiffuse_0 = indirectDiffuse_1;

#line 1302
            }

#line 1302
            indirectDiffuse_1 = indirectDiffuse_0;

#line 1297
        }
        else
        {

#line 1297
            indirectDiffuse_1 = indirectDiffuse_0;

#line 1297
        }

#line 1290
    }
    else
    {

#line 1290
        indirectDiffuse_1 = indirectDiffuse_0;

#line 1290
    }

#line 1374
    float effAoStrength_0 = aoStrength_1 * (1.0f - 0.55000001192092896f * clamp(sssMat_0, 0.0f, 1.0f));
    if(useAo_0)
    {

#line 1375
        ssrHit_0 = effAoStrength_0 > 0.0010000000474974513f;

#line 1375
    }
    else
    {

#line 1375
        ssrHit_0 = false;

#line 1375
    }

#line 1375
    if(ssrHit_0)
    {

#line 1375
        ssrHit_0 = giW_0 > 0.0010000000474974513f;

#line 1375
    }
    else
    {

#line 1375
        ssrHit_0 = false;

#line 1375
    }

#line 1375
    if(ssrHit_0)
    {

#line 1375
        ssrHit_0 = volDensity_0 <= 0.0f;

#line 1375
    }
    else
    {

#line 1375
        ssrHit_0 = false;

#line 1375
    }
    if(ssrHit_0)
    {

#line 1376
        float _S349 = evalGtao_0(_S286, p_4, n_12, depth_1, w_5, h_5, aspect_4, _S294, camOrg_8, _S315, effAoStrength_0, seed_6, &kernelContext_22);

#line 1376
        gtao_0 = _S349;

#line 1376
    }
    else
    {

#line 1376
        gtao_0 = 1.0f;

#line 1376
    }

    bool _S350 = gtao_0 < 0.99900001287460327f;

#line 1378
    if(_S350)
    {

#line 1378
        indirectDiffuse_1 = indirectDiffuse_1 * gtaoMultiBounce_0(gtao_0, albedo_1);

#line 1378
    }

#line 1378
    float3 _S351 = float3(giW_0) ;



    float3 finalInd_0 = _S310.xyz + _S351 * indirectDiffuse_1;
    (&kernelContext_22)->texIndirectOut_0.write(float4(finalInd_0, 0.0f),_S286);

#line 1383
    float effRough_0;



    if(coat_0 > 0.34999999403953552f)
    {

#line 1387
        effRough_0 = min(rough_0, coatRough_0);

#line 1387
    }
    else
    {

#line 1387
        effRough_0 = rough_0;

#line 1387
    }
    float _S352 = max(effRough_0 * effRough_0, 0.0010000000474974513f);

#line 1388
    float specMaxRad_0;
    if(_S313 > 0.0f)
    {

#line 1389
        specMaxRad_0 = _S313 * 4.0f;

#line 1389
    }
    else
    {

#line 1389
        specMaxRad_0 = 0.0f;

#line 1389
    }
    if(willTraceSpec_0)
    {
        float2 bnSpec_0 = stBlueNoise2_0(_S286, frameIdx_0, 2U);

        if(effRough_0 < 0.02500000037252903f)
        {

#line 1394
            hT_0 = n_12;

#line 1394
        }
        else
        {

#line 1394
            hT_0 = sampleVndfWorld_0(wo_1, n_12, _S352, bnSpec_0.x, bnSpec_0.y);

#line 1394
        }

        float3 wiSpec_0 = normalize(reflect(- wo_1, hT_0));
        float wiN_0 = dot(wiSpec_0, n_12);
        if(wiN_0 > 0.0f)
        {
            thread float3 specRad_0 = _S324;

            if(useSS_0)
            {

#line 1402
                useSS_0 = transmission_0 < 0.05000000074505806f;

#line 1402
            }
            else
            {

#line 1402
                useSS_0 = false;

#line 1402
            }

#line 1402
            if(useSS_0)
            {

#line 1402
                bool _S353 = screenSpaceTrace_0(giOrigin_0, wiSpec_0, float(w_5), float(h_5), aspect_4, _S294, _S312, true, stBlueNoise2_0(_S286, frameIdx_0, 3U).x, &specRad_0, &kernelContext_22);

#line 1402
                ssrHit_0 = _S353;

#line 1402
            }
            else
            {

#line 1402
                ssrHit_0 = false;

#line 1402
            }

#line 1408
            if(!ssrHit_0)
            {

#line 1408
                float3 _S354 = traceSpecularChain_0(giOrigin_0, wiSpec_0, float3(1.0f) , camOrg_8, _S312, useCache_0, seed_6 + 89U, &kernelContext_22);

                specRad_0 = _S354;

#line 1408
            }

#line 1413
            specRad_0 = clampFirefly_0(max(specRad_0, _S324), specMaxRad_0);
            float _S355 = max(dot(wo_1, hT_0), 9.9999997473787516e-05f);

#line 1414
            float gBase_0;
            if(rough_0 < 0.02500000037252903f)
            {

#line 1415
                gBase_0 = 1.0f;

#line 1415
            }
            else
            {

#line 1415
                gBase_0 = G1_0(wiN_0, _S318);

#line 1415
            }

#line 1415
            float gCoat_0;
            if(coatRough_0 < 0.02500000037252903f)
            {

#line 1416
                gCoat_0 = 1.0f;

#line 1416
            }
            else
            {

#line 1416
                gCoat_0 = G1_0(wiN_0, _S319);

#line 1416
            }
            if(multiscatter_0)
            {

#line 1417
                useSS_0 = metallic_0 > 0.0f;

#line 1417
            }
            else
            {

#line 1417
                useSS_0 = false;

#line 1417
            }

#line 1417
            if(useSS_0)
            {

#line 1417
                useSS_0 = rough_0 >= 0.02500000037252903f;

#line 1417
            }
            else
            {

#line 1417
                useSS_0 = false;

#line 1417
            }
            if(useSS_0)
            {

#line 1418
                float _S356 = ggxAlbedo_0(_S317, _S318, &kernelContext_22);

#line 1418
                addedSpec_0 = float3(1.0f)  + albedo_1 * float3((1.0f / max(_S356, 0.05000000074505806f) - 1.0f)) ;

#line 1418
            }
            else
            {

#line 1418
                addedSpec_0 = float3(1.0f) ;

#line 1418
            }

#line 1424
            float3 F_0 = mix(float3(fresnelDielectric_0(_S355, _S309)) , schlick_0(albedo_1, _S355) * addedSpec_0, float3(metallic_0) ) * float3(gBase_0)  * float3(_S323)  + float3((coat_0 * fresnelDielectric_0(_S355, 1.5f) * gCoat_0)) ;

#line 1424
            float specAo_0;


            if(_S350)
            {

#line 1427
                specAo_0 = mix(1.0f, saturate(pow(_S317 + gtao_0, exp2(-16.0f * effRough_0 - 1.0f)) - 1.0f + gtao_0), clamp(aoStrength_1 * 0.64999997615814209f, 0.0f, 1.0f));

#line 1427
            }
            else
            {

#line 1427
                specAo_0 = 1.0f;

#line 1427
            }

#line 1427
            addedSpec_0 = F_0 * specRad_0 * float3(specAo_0) ;

#line 1398
        }
        else
        {

#line 1398
            addedSpec_0 = _S324;

#line 1398
        }

#line 1390
    }
    else
    {

#line 1390
        addedSpec_0 = _S324;

#line 1390
    }

#line 1434
    if(transmission_0 > 0.0010000000474974513f)
    {

#line 1434
        useSS_0 = metallic_0 < 0.99900001287460327f;

#line 1434
    }
    else
    {

#line 1434
        useSS_0 = false;

#line 1434
    }

#line 1434
    if(useSS_0)
    {
        float2 bnTr_0 = stBlueNoise2_0(_S286, frameIdx_0, 4U);

        if(rough_0 > 0.019999999552965164f)
        {

#line 1438
            hT_0 = sampleVndfWorld_0(wo_1, n_12, _S318, bnTr_0.x, bnTr_0.y);

#line 1438
        }
        else
        {

#line 1438
            hT_0 = n_12;

#line 1438
        }

        if((dot(wo_1, hT_0)) <= 0.0f)
        {

#line 1440
            hT_0 = n_12;

#line 1440
        }

        float _S357 = max(dot(wo_1, hT_0), 9.9999997473787516e-05f);
        float fEntry_0 = fresnelDielectric_0(_S357, _S309);
        float r_5 = 1.0f / _S309;
        float _S358 = r_5 * r_5;

#line 1445
        float k_3 = 1.0f - _S358 * (1.0f - _S357 * _S357);
        if(k_3 > 0.0f)
        {
            float3 _S359 = - wo_1 * float3(r_5) ;

#line 1448
            float3 wiTrans_0 = normalize(_S359 + float3((r_5 * _S357 - sqrt(k_3)))  * hT_0);

#line 1448
            float3 wiTrans_1;
            if((dot(wiTrans_0, n_12)) >= 0.0f)
            {

#line 1449
                wiTrans_1 = normalize(_S359 + float3((r_5 * _S317 - sqrt(max(1.0f - _S358 * (1.0f - _S317 * _S317), 0.0f))))  * n_12);

#line 1449
            }
            else
            {

#line 1449
                wiTrans_1 = wiTrans_0;

#line 1449
            }

#line 1449
            float3 _S360 = traceSpecularChain_0(p_4 - n_12 * float3(max(_S312 * 0.019999999552965164f, 0.0020000000949949026f)) , wiTrans_1, albedo_1 * float3(_S322)  * float3(transmission_0)  * float3((1.0f - fEntry_0))  * float3(_S358) , camOrg_8, _S312, useCache_0, seed_6 + 193U, &kernelContext_22);

#line 1449
            addedSpec_0 = addedSpec_0 + clampFirefly_0(max(_S360, _S324), specMaxRad_0);

#line 1446
        }

#line 1434
    }

#line 1463
    float3 finalSpecAdd_0 = _S351 * addedSpec_0;
    if(any(finalSpecAdd_0 > _S324))
    {

#line 1464
        useSS_0 = true;

#line 1464
    }
    else
    {

#line 1464
        useSS_0 = _S307 != 0.0f;

#line 1464
    }

#line 1464
    if(useSS_0)
    {
        (&kernelContext_22)->texSpecOut_0.write(float4(_S304.xyz + finalSpecAdd_0, 0.0f),_S286);

#line 1464
    }

#line 1470
    if((&kernelContext_22)->params_0[47U] == 0U)
    {
        uint _S361 = 3U * pixel_0;

#line 1472
        float device* _S362 = (&kernelContext_22)->beautyOut_0+_S361;

#line 1472
        float _S363 = finalSpecAdd_0.x;

#line 1472
        *_S362 = *_S362 + (giW_0 * indirectDiffuse_1.x + _S363);
        float device* _S364 = (&kernelContext_22)->beautyOut_0+(_S361 + 1U);

#line 1473
        float _S365 = finalSpecAdd_0.y;

#line 1473
        *_S364 = *_S364 + (giW_0 * indirectDiffuse_1.y + _S365);
        float device* _S366 = (&kernelContext_22)->beautyOut_0+(_S361 + 2U);

#line 1474
        float _S367 = finalSpecAdd_0.z;

#line 1474
        *_S366 = *_S366 + (giW_0 * indirectDiffuse_1.z + _S367);
        if((&kernelContext_22)->params_0[12U] != 0U)
        {
            uint lo_1 = 65U * pixel_0;
            *((&kernelContext_22)->lightingOut_0+(lo_1 + 3U)) = finalInd_0.x;
            *((&kernelContext_22)->lightingOut_0+(lo_1 + 4U)) = finalInd_0.y;
            *((&kernelContext_22)->lightingOut_0+(lo_1 + 5U)) = finalInd_0.z;
            float device* _S368 = (&kernelContext_22)->lightingOut_0+(lo_1 + 6U);

#line 1481
            *_S368 = *_S368 + _S363;
            float device* _S369 = (&kernelContext_22)->lightingOut_0+(lo_1 + 7U);

#line 1482
            *_S369 = *_S369 + _S365;
            float device* _S370 = (&kernelContext_22)->lightingOut_0+(lo_1 + 8U);

#line 1483
            *_S370 = *_S370 + _S367;

#line 1475
        }

#line 1470
    }

#line 1486
    return;
}

