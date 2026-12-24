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
            

#line 1133 "shaders/aerion/gi_trace.slang"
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


#line 479
bool screenSpaceTrace_0(float3 origin_0, float3 dir_0, float w_2, float h_2, float aspect_2, float tanHalf_1, float baseCell_0, bool includeEmissiveAndSpec_0, float jitter_0, float3 thread* outRad_0, KernelContext_0 thread* kernelContext_5)
{

#line 491
    *outRad_0 = float3(0.0f) ;

    float _S39 = max(baseCell_0 * 0.34999999403953552f, 0.019999999552965164f) * (0.5f + jitter_0);

    int _S40 = int(w_2);
    int _S41 = int(h_2);

#line 496
    float tPrev_0 = 0.0f;

#line 496
    uint s_1 = 0U;

#line 496
    float t_3 = _S39;
    for(;;)
    {

#line 497
        if(s_1 < 8U)
        {
        }
        else
        {

#line 497
            break;
        }

        thread float2 sp_0;
        thread float rayZ_0;

#line 501
        bool _S42 = projectCurScreen_0(origin_0 + dir_0 * float3(t_3) , w_2, h_2, aspect_2, tanHalf_1, &sp_0, &rayZ_0, kernelContext_5);
        if(!_S42)
        {

#line 503
            return false;
        }

#line 504
        int2 ip_0 = int2(int(sp_0.x), int(sp_0.y));
        int3 _S43 = int3(ip_0, int(0));
        if((((kernelContext_5->curIds_0).read(vec<uint,2>(((_S43)).xy), uint(((_S43)).z)).xy).x) != 0U)
        {
            float4 hG_0 = ((kernelContext_5->curGuide_0).read(vec<uint,2>(((_S43)).xy), uint(((_S43)).z)));

            float dz_0 = rayZ_0 - hG_0.w;
            float _S44 = max(t_3 * 0.34999999403953552f, baseCell_0 * 0.75f);

#line 511
            bool _S45;
            if(dz_0 > 0.0099999997764825821f)
            {

#line 512
                _S45 = dz_0 < _S44;

#line 512
            }
            else
            {

#line 512
                _S45 = false;

#line 512
            }

#line 512
            bool _S46;

#line 512
            if(_S45)
            {

#line 512
                _S46 = (dot(hG_0.xyz, dir_0)) < 0.15000000596046448f;

#line 512
            }
            else
            {

#line 512
                _S46 = false;

#line 512
            }

#line 512
            if(_S46)
            {

#line 512
                float lo_0 = tPrev_0;

#line 512
                float hi_0 = t_3;

#line 512
                int2 bestIp_0 = ip_0;

#line 512
                uint r_3 = 0U;

#line 518
                for(;;)
                {

#line 518
                    if(r_3 < 2U)
                    {
                    }
                    else
                    {

#line 518
                        break;
                    }
                    float mid_0 = 0.5f * (lo_0 + hi_0);
                    thread float2 msp_0;
                    thread float mZ_0;

#line 522
                    bool _S47 = projectCurScreen_0(origin_0 + dir_0 * float3(mid_0) , w_2, h_2, aspect_2, tanHalf_1, &msp_0, &mZ_0, kernelContext_5);
                    if(_S47)
                    {
                        int2 mip_0 = int2(int(msp_0.x), int(msp_0.y));
                        int3 _S48 = int3(mip_0, int(0));
                        if((((kernelContext_5->curIds_0).read(vec<uint,2>(((_S48)).xy), uint(((_S48)).z)).xy).x) != 0U)
                        {

                            if((mZ_0 - ((kernelContext_5->curGuide_0).read(vec<uint,2>(((_S48)).xy), uint(((_S48)).z))).w) > 0.004999999888241291f)
                            {

#line 530
                                hi_0 = mid_0;

#line 530
                                bestIp_0 = mip_0;



                                r_3 = r_3 + 1U;

#line 518
                                continue;
                            }

#line 527
                        }

#line 523
                    }

#line 523
                    lo_0 = mid_0;

#line 518
                    r_3 = r_3 + 1U;

#line 518
                }

#line 542
                int _S49 = bestIp_0.y;

#line 542
                int _S50 = bestIp_0.x;

#line 542
                uint hitPx_0 = uint(_S49) * uint(_S40) + uint(_S50);

#line 542
                float2 mv_0;

                if(kernelContext_5->params_0[3U] != 0U)
                {

#line 544
                    uint _S51 = 2U * hitPx_0;

#line 544
                    mv_0 = float2(kernelContext_5->curMotion_0[_S51], kernelContext_5->curMotion_0[_S51 + 1U]);

#line 544
                }
                else
                {

#line 544
                    mv_0 = float2(0.0f) ;

#line 544
                }

#line 549
                int3 _S52 = int3(bestIp_0, int(0));

#line 549
                int3 _S53 = int3(int2(clamp(int(round(float(_S50) + mv_0.x)), int(0), _S40 - int(1)), clamp(int(round(float(_S49) + mv_0.y)), int(0), _S41 - int(1))), int(0));

#line 549
                float3 rad_0 = ((kernelContext_5->prevDirect_0).read(vec<uint,2>(((_S52)).xy), uint(((_S52)).z))).xyz + ((kernelContext_5->prevIndirect_0).read(vec<uint,2>(((_S53)).xy), uint(((_S53)).z))).xyz;

#line 549
                float3 rad_1;
                if(includeEmissiveAndSpec_0)
                {

#line 550
                    rad_1 = rad_0 + (((kernelContext_5->prevSpec_0).read(vec<uint,2>(((_S53)).xy), uint(((_S53)).z))).xyz + ((kernelContext_5->prevEmissive_0).read(vec<uint,2>(((_S52)).xy), uint(((_S52)).z))).xyz);

#line 550
                }
                else
                {

#line 550
                    rad_1 = rad_0;

#line 550
                }

                *outRad_0 = rad_1;
                return true;
            }

#line 506
        }

#line 557
        float t_4 = t_3 * 1.5499999523162842f;

#line 497
        uint _S54 = s_1 + 1U;

#line 497
        tPrev_0 = t_3;

#line 497
        t_3 = t_4;

#line 497
        s_1 = _S54;

#line 497
    }

#line 559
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

#line 436
    float _S88;

    if(kernelContext_13->params_0[9U] == 0U)
    {

        thread RayDesc_0 ray_0;
        (&ray_0)->Origin_0 = o_4;
        (&ray_0)->Direction_0 = d_2;
        (&ray_0)->TMin_0 = 0.0f;
        (&ray_0)->TMax_0 = tmax_0;
        thread raytracing::intersection_query<raytracing::triangle_data, raytracing::instancing> q_0;
        (&q_0)->reset({ (ray_0.Origin_0), (ray_0.Direction_0), (ray_0.TMin_0), (ray_0.TMax_0) }, (kernelContext_13->scene_0), (255U), _slang_ray_flags_to_intersection_params((5U)));
        for(;;)
        {

#line 448
            bool _S89 = ((&q_0)->next());

#line 448
            if(_S89)
            {
            }
            else
            {

#line 448
                break;
            }

#line 448
        }
        uint _S90 = (_slang_committed_intersection_type_to_uint((&q_0)->get_committed_intersection_type()));

#line 449
        if(_S90 == 1U)
        {

#line 449
            _S88 = 0.0f;

#line 449
        }
        else
        {

#line 449
            _S88 = 1.0f;

#line 449
        }

#line 449
        return _S88;
    }

#line 449
    uint layer_0 = 0U;

#line 449
    float3 _S91 = o_4;

#line 449
    _S88 = tmax_0;

#line 449
    float trans_0 = 1.0f;


    for(;;)
    {

#line 452
        if(layer_0 < 6U)
        {
        }
        else
        {

#line 452
            break;
        }
        thread RayDesc_0 ray_1;
        (&ray_1)->Origin_0 = _S91;
        (&ray_1)->Direction_0 = d_2;
        (&ray_1)->TMin_0 = 0.0f;
        (&ray_1)->TMax_0 = _S88;
        thread raytracing::intersection_query<raytracing::triangle_data, raytracing::instancing> q_1;
        (&q_1)->reset({ (ray_1.Origin_0), (ray_1.Direction_0), (ray_1.TMin_0), (ray_1.TMax_0) }, (kernelContext_13->scene_0), (255U), _slang_ray_flags_to_intersection_params((5U)));
        for(;;)
        {

#line 461
            bool _S92 = ((&q_1)->next());

#line 461
            if(_S92)
            {
            }
            else
            {

#line 461
                break;
            }

#line 461
        }
        uint _S93 = (_slang_committed_intersection_type_to_uint((&q_1)->get_committed_intersection_type()));

#line 462
        if(_S93 != 1U)
        {

#line 463
            return trans_0;
        }

#line 464
        uint _S94 = ((&q_1)->get_committed_instance_id());

#line 464
        uint _S95 = ((&q_1)->get_committed_primitive_id());

#line 464
        float2 _S96 = ((&q_1)->get_committed_triangle_barycentric_coord());

#line 464
        float _S97 = opacityAtGi_0(_S94, _S95, _S96, kernelContext_13);
        float trans_1 = trans_0 * (1.0f - _S97);
        if(trans_1 < 0.0099999997764825821f)
        {

#line 467
            return 0.0f;
        }

#line 468
        float _S98 = ((&q_1)->get_committed_distance());

#line 468
        float adv_0 = _S98 + 9.9999997473787516e-05f;
        float3 _S99 = _S91 + d_2 * float3(adv_0) ;
        float _S100 = _S88 - adv_0;
        if(_S100 <= 0.0f)
        {

#line 472
            return trans_1;
        }

#line 452
        layer_0 = layer_0 + 1U;

#line 452
        _S91 = _S99;

#line 452
        _S88 = _S100;

#line 452
        trans_0 = trans_1;

#line 452
    }

#line 474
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

    float _S101 = dot(d_3, float3((as_type<float>((kernelContext_15->lights_0[po_0]))), (as_type<float>((kernelContext_15->lights_0[po_0 + 1U]))), (as_type<float>((kernelContext_15->lights_0[po_0 + 2U])))));
    float _S102 = dot(d_3, float3((as_type<float>((kernelContext_15->lights_0[po_0 + 3U]))), (as_type<float>((kernelContext_15->lights_0[po_0 + 4U]))), (as_type<float>((kernelContext_15->lights_0[po_0 + 5U])))));

    float th_0 = degrees_0(acos(clamp(- dot(d_3, float3((as_type<float>((kernelContext_15->lights_0[po_0 + 6U]))), (as_type<float>((kernelContext_15->lights_0[po_0 + 7U]))), (as_type<float>((kernelContext_15->lights_0[po_0 + 8U]))))), -1.0f, 1.0f)));

#line 129
    float ph_0;
    if((abs(_S101) + abs(_S102)) > 1.00000001168609742e-07f)
    {

#line 130
        ph_0 = degrees_0(atan2(_S102, _S101));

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

    uint _S103 = min(uint(th_0), 179U);
    uint _S104 = min(uint(ph_0), 359U);
    float ft_0 = th_0 - float(_S103);

    uint t_6 = po_0 + 9U;
    uint _S105 = t_6 + _S104 * 181U + _S103;
    uint _S106 = t_6 + (_S104 + 1U) * 181U + _S103;
    return mix(mix((as_type<float>((kernelContext_15->lights_0[_S105]))), (as_type<float>((kernelContext_15->lights_0[_S105 + 1U]))), ft_0), mix((as_type<float>((kernelContext_15->lights_0[_S106]))), (as_type<float>((kernelContext_15->lights_0[_S106 + 1U]))), ft_0), ph_0 - float(_S104));
}


#line 169
uint sampleAlias_0(float device* table_0, uint base_1, uint n_7, float u_1)
{
    float x_3 = u_1 * float(n_7);
    uint _S107 = min(uint(x_3), n_7 - 1U);

    uint _S108 = base_1 + 2U * _S107;

#line 174
    uint _S109;

#line 174
    if((x_3 - float(_S107)) < table_0[_S108])
    {

#line 174
        _S109 = _S107;

#line 174
    }
    else
    {

#line 174
        _S109 = (as_type<uint>((table_0[_S108 + 1U])));

#line 174
    }

#line 174
    return _S109;
}


#line 564
float3 shadeOpaqueHitIndirect_0(uint instIdx_1, float3 hitP_0, float3 nOut_0, float3 hitN_0, float3 hitAlb_0, float3 hitEm_0, float hitMetal_0, float3 cachedIndirect_0, bool includeEmission_0, uint seed_1, KernelContext_0 thread* kernelContext_16)
{

#line 576
    float3 _S110 = float3(0.0f) ;
    float3 shOrg_0 = hitP_0 + nOut_0 * float3(9.9999997473787516e-05f) ;

#line 577
    uint _S111 = recvMask_0(instIdx_1, kernelContext_16);



    uint _S112 = kernelContext_16->params_0[5U];

#line 581
    uint li_0 = 0U;

#line 581
    float3 directIrrOverPi_0 = _S110;
    for(;;)
    {

#line 582
        if(li_0 < _S112)
        {
        }
        else
        {

#line 582
            break;
        }
        uint o_5 = li_0 * 16U;
        uint kind_0 = kernelContext_16->lights_0[o_5];
        if(kind_0 == 3U)
        {

#line 587
            li_0 = li_0 + 1U;

#line 582
            continue;
        }

#line 588
        if((kernelContext_16->lights_0[o_5 + 14U] & _S111) == 0U)
        {

#line 589
            li_0 = li_0 + 1U;

#line 582
            continue;
        }

#line 590
        float3 col_0 = float3((as_type<float>((kernelContext_16->lights_0[o_5 + 1U]))), (as_type<float>((kernelContext_16->lights_0[o_5 + 2U]))), (as_type<float>((kernelContext_16->lights_0[o_5 + 3U])))) * float3((as_type<float>((kernelContext_16->lights_0[o_5 + 4U])))) ;
        float3 vec_0 = float3((as_type<float>((kernelContext_16->lights_0[o_5 + 5U]))), (as_type<float>((kernelContext_16->lights_0[o_5 + 6U]))), (as_type<float>((kernelContext_16->lights_0[o_5 + 7U]))));

#line 591
        float3 wi_0;

#line 591
        float3 liRad_0;

#line 591
        float dist_0;



        if(kind_0 == 1U)
        {

#line 595
            wi_0 = - normalize(vec_0);

#line 595
            dist_0 = 1.00000001504746622e+30f;

#line 595
            liRad_0 = col_0;

#line 595
        }
        else
        {

#line 603
            float3 toL_0 = vec_0 - hitP_0;
            float _S113 = max(dot(toL_0, toL_0), 9.99999997475242708e-07f);
            float dist_1 = sqrt(_S113);
            float3 wi_1 = toL_0 / float3(dist_1) ;
            float3 liRad_1 = col_0 / float3(_S113) ;
            uint _S114 = o_5 + 15U;

#line 608
            if(kernelContext_16->lights_0[_S114] != 0U)
            {

#line 608
                float _S115 = iesFactor_0(kernelContext_16->lights_0[_S114] - 1U, - wi_1, kernelContext_16);

#line 608
                wi_0 = liRad_1 * float3(_S115) ;

#line 608
            }
            else
            {

#line 608
                wi_0 = liRad_1;

#line 608
            }

            if(kind_0 == 2U)
            {

                float att_0 = saturate(dot(float3((as_type<float>((kernelContext_16->lights_0[o_5 + 8U]))), (as_type<float>((kernelContext_16->lights_0[o_5 + 9U]))), (as_type<float>((kernelContext_16->lights_0[o_5 + 10U])))), - wi_1) * (as_type<float>((kernelContext_16->lights_0[o_5 + 11U]))) + (as_type<float>((kernelContext_16->lights_0[o_5 + 12U]))));

#line 613
                liRad_0 = wi_0 * float3((att_0 * att_0)) ;

#line 610
            }
            else
            {

#line 610
                liRad_0 = wi_0;

#line 610
            }

#line 610
            wi_0 = wi_1;

#line 610
            dist_0 = dist_1;

#line 595
        }

#line 617
        float c_0 = dot(hitN_0, wi_0);

#line 617
        float3 directIrrOverPi_1;
        if(c_0 > 0.0f)
        {

#line 618
            float _S116 = shadowTransmittanceGi_0(shOrg_0, wi_0, dist_0 * 0.99900001287460327f, kernelContext_16);


            if(_S116 > 0.0f)
            {

#line 621
                directIrrOverPi_1 = directIrrOverPi_0 + liRad_0 * float3((c_0 * _S116 / 3.1415927410125732f)) ;

#line 621
            }
            else
            {

#line 621
                directIrrOverPi_1 = directIrrOverPi_0;

#line 621
            }

#line 618
        }
        else
        {

#line 618
            directIrrOverPi_1 = directIrrOverPi_0;

#line 618
        }

#line 618
        directIrrOverPi_0 = directIrrOverPi_1;

#line 582
        li_0 = li_0 + 1U;

#line 582
    }

#line 627
    uint emitterCount_0 = kernelContext_16->params_0[6U];
    if(emitterCount_0 > 0U)
    {

        float u1_1 = hash01_0(seed_1 + 29U);
        float u2_1 = hash01_0(seed_1 + 53U);

        uint e_0 = sampleAlias_0(kernelContext_16->emitCdf_0, 0U, emitterCount_0, hash01_0(seed_1 + 11U)) * 16U;
        if(((as_type<uint>((kernelContext_16->emitters_0[e_0 + 14U]))) & _S111) != 0U)
        {
            float3 a_2 = float3(kernelContext_16->emitters_0[e_0], kernelContext_16->emitters_0[e_0 + 1U], kernelContext_16->emitters_0[e_0 + 2U]);
            float3 b_3 = float3(kernelContext_16->emitters_0[e_0 + 3U], kernelContext_16->emitters_0[e_0 + 4U], kernelContext_16->emitters_0[e_0 + 5U]);
            float3 cTri_0 = float3(kernelContext_16->emitters_0[e_0 + 6U], kernelContext_16->emitters_0[e_0 + 7U], kernelContext_16->emitters_0[e_0 + 8U]);
            float3 le_0 = float3(kernelContext_16->emitters_0[e_0 + 9U], kernelContext_16->emitters_0[e_0 + 10U], kernelContext_16->emitters_0[e_0 + 11U]);
            float area_0 = kernelContext_16->emitters_0[e_0 + 12U];
            float _S117 = max(kernelContext_16->emitters_0[e_0 + 13U], 9.99999993922529029e-09f);

            float su_0 = sqrt(u1_1);

            float3 toL_1 = a_2 * float3((1.0f - su_0))  + b_3 * float3((su_0 * (1.0f - u2_1)))  + cTri_0 * float3((su_0 * u2_1))  - hitP_0;
            float _S118 = max(dot(toL_1, toL_1), 9.9999997473787516e-06f);
            float dist_2 = sqrt(_S118);
            float3 wi_2 = toL_1 / float3(dist_2) ;
            float cosi_1 = dot(hitN_0, wi_2);
            float cosl_0 = abs(dot(normalize(cross(b_3 - a_2, cTri_0 - a_2)), wi_2));

#line 651
            bool _S119;
            if(cosi_1 > 0.0f)
            {

#line 652
                _S119 = cosl_0 > 9.9999997473787516e-06f;

#line 652
            }
            else
            {

#line 652
                _S119 = false;

#line 652
            }

#line 652
            if(_S119)
            {

#line 652
                float _S120 = shadowTransmittanceGi_0(shOrg_0, wi_2, dist_2 * 0.99900001287460327f, kernelContext_16);


                if(_S120 > 0.0f)
                {

#line 655
                    directIrrOverPi_0 = directIrrOverPi_0 + le_0 * float3((area_0 * cosl_0 * cosi_1 * _S120 / (_S118 * _S117 * 3.1415927410125732f))) ;

#line 655
                }

#line 652
            }

#line 635
        }

#line 628
    }

#line 662
    float3 diffuseOut_0 = hitAlb_0 * float3((1.0f - hitMetal_0))  * (directIrrOverPi_0 + cachedIndirect_0);
    if(includeEmission_0)
    {

#line 663
        directIrrOverPi_0 = hitEm_0;

#line 663
    }
    else
    {

#line 663
        directIrrOverPi_0 = _S110;

#line 663
    }

#line 663
    return directIrrOverPi_0 + diffuseOut_0;
}

float3 shadeOpaqueHit_0(uint instIdx_2, float3 hitP_1, float3 nOut_1, float3 hitN_1, float3 hitAlb_1, float3 hitEm_1, float hitMetal_1, float3 camOrg_3, float baseCell_4, bool useHashCache_0, bool includeEmission_1, uint seed_2, KernelContext_0 thread* kernelContext_17)
{

#line 680
    float3 _S121 = float3(0.0f) ;

#line 680
    thread float3 cachedIndirect_1 = _S121;

#line 680
    bool cacheHit_0;

    if(useHashCache_0)
    {

#line 682
        bool _S122 = hashQuery_0(hitP_1, hitN_1, camOrg_3, baseCell_4, float2(hash01_0(seed_2 + 131U), hash01_0(seed_2 + 173U)), &cachedIndirect_1, kernelContext_17);

#line 682
        cacheHit_0 = _S122;

#line 682
    }
    else
    {

#line 682
        cacheHit_0 = false;

#line 682
    }

#line 690
    if(!cacheHit_0)
    {

#line 690
        cacheHit_0 = kernelContext_17->params_0[6U] == 0U;

#line 690
    }
    else
    {

#line 690
        cacheHit_0 = false;

#line 690
    }

#line 690
    if(cacheHit_0)
    {

#line 690
        bool hasEnv_0;

        if(kernelContext_17->params_0[7U] > 0U)
        {

#line 692
            hasEnv_0 = kernelContext_17->params_0[8U] > 0U;

#line 692
        }
        else
        {

#line 692
            hasEnv_0 = false;

#line 692
        }

#line 692
        float _S123 = pf_0(14U, kernelContext_17);

#line 692
        float _S124 = pf_0(15U, kernelContext_17);

#line 692
        float _S125 = pf_0(16U, kernelContext_17);
        float3 skyCol_0 = float3(_S123, _S124, _S125);
        if(hasEnv_0)
        {

#line 694
            cacheHit_0 = true;

#line 694
        }
        else
        {

#line 694
            cacheHit_0 = any(skyCol_0 > _S121);

#line 694
        }

#line 694
        if(cacheHit_0)
        {
            float3 wiSky_0 = cosineHemisphere_0(hash01_0(seed_2 + 197U), hash01_0(seed_2 + 223U), hitN_1);

#line 696
            float _S126 = shadowTransmittanceGi_0(hitP_1 + nOut_1 * float3(0.0010000000474974513f) , wiSky_0, 1.00000001504746622e+30f, kernelContext_17);

            if(_S126 > 0.0f)
            {

#line 698
                float3 _S127;
                if(hasEnv_0)
                {

#line 699
                    float3 _S128 = envRadiance_0(wiSky_0, kernelContext_17);

#line 699
                    _S127 = _S128;

#line 699
                }
                else
                {

#line 699
                    _S127 = skyCol_0;

#line 699
                }

#line 699
                cachedIndirect_1 = _S127 * float3(_S126) ;

#line 698
            }

#line 694
        }

#line 690
    }

#line 690
    float3 _S129 = shadeOpaqueHitIndirect_0(instIdx_2, hitP_1, nOut_1, hitN_1, hitAlb_1, hitEm_1, hitMetal_1, cachedIndirect_1, includeEmission_1, seed_2, kernelContext_17);

#line 702
    return _S129;
}


#line 709
float3 traceRtBounce_0(float3 origin_1, float3 dir_1, float3 camOrg_4, float baseCell_5, bool useHashCache_1, bool includeEmission_2, uint seed_3, KernelContext_0 thread* kernelContext_18)
{

#line 721
    float2 _S130 = float2(0.0f) ;

#line 721
    uint instIdx_3;

#line 721
    uint prim_1;

#line 721
    float2 bary_1;

#line 721
    float3 nOut_2;

#line 721
    bool hit_0;

    if(!(kernelContext_18->params_0[9U] != 0U))
    {
        thread RayDesc_0 ray_2;
        (&ray_2)->Origin_0 = origin_1;
        (&ray_2)->Direction_0 = dir_1;
        (&ray_2)->TMin_0 = 0.0f;
        (&ray_2)->TMax_0 = 1.00000001504746622e+30f;
        thread raytracing::intersection_query<raytracing::triangle_data, raytracing::instancing> q_2;
        (&q_2)->reset({ (ray_2.Origin_0), (ray_2.Direction_0), (ray_2.TMin_0), (ray_2.TMax_0) }, (kernelContext_18->scene_0), (255U), _slang_ray_flags_to_intersection_params((1U)));
        for(;;)
        {

#line 732
            bool _S131 = ((&q_2)->next());

#line 732
            if(_S131)
            {
            }
            else
            {

#line 732
                break;
            }

#line 732
        }
        uint _S132 = (_slang_committed_intersection_type_to_uint((&q_2)->get_committed_intersection_type()));

#line 733
        bool _S133 = _S132 == 1U;

#line 733
        if(_S133)
        {
            uint _S134 = ((&q_2)->get_committed_instance_id());
            uint _S135 = ((&q_2)->get_committed_primitive_id());
            float2 _S136 = ((&q_2)->get_committed_triangle_barycentric_coord());

#line 737
            instIdx_3 = _S134;

#line 737
            prim_1 = _S135;

#line 737
            bary_1 = _S136;

#line 733
        }
        else
        {

#line 733
            instIdx_3 = 0U;

#line 733
            prim_1 = 0U;

#line 733
            bary_1 = _S130;

#line 733
        }

#line 733
        hit_0 = _S133;

#line 723
    }
    else
    {

#line 723
        instIdx_3 = 0U;

#line 723
        prim_1 = 0U;

#line 723
        bary_1 = _S130;

#line 723
        uint skip_0 = 0U;

#line 723
        nOut_2 = origin_1;

#line 744
        for(;;)
        {

#line 744
            if(skip_0 < 6U)
            {
            }
            else
            {

#line 744
                hit_0 = false;

#line 744
                break;
            }
            thread RayDesc_0 ray_3;
            (&ray_3)->Origin_0 = nOut_2;
            (&ray_3)->Direction_0 = dir_1;
            (&ray_3)->TMin_0 = 0.0f;
            (&ray_3)->TMax_0 = 1.00000001504746622e+30f;
            thread raytracing::intersection_query<raytracing::triangle_data, raytracing::instancing> q_3;
            (&q_3)->reset({ (ray_3.Origin_0), (ray_3.Direction_0), (ray_3.TMin_0), (ray_3.TMax_0) }, (kernelContext_18->scene_0), (255U), _slang_ray_flags_to_intersection_params((1U)));
            for(;;)
            {

#line 753
                bool _S137 = ((&q_3)->next());

#line 753
                if(_S137)
                {
                }
                else
                {

#line 753
                    break;
                }

#line 753
            }
            uint _S138 = (_slang_committed_intersection_type_to_uint((&q_3)->get_committed_intersection_type()));

#line 754
            if(_S138 != 1U)
            {

#line 754
                hit_0 = false;
                break;
            }

#line 756
            uint instIdx_4 = ((&q_3)->get_committed_instance_id());
            uint prim_2 = ((&q_3)->get_committed_primitive_id());
            float2 bary_2 = ((&q_3)->get_committed_triangle_barycentric_coord());

#line 758
            float _S139 = opacityAtGi_0(instIdx_4, prim_2, bary_2, kernelContext_18);

            if(_S139 < 0.05000000074505806f)
            {

#line 760
                hit_0 = true;

#line 760
            }
            else
            {

#line 760
                if(_S139 < 0.99000000953674316f)
                {

#line 760
                    hit_0 = (hash01_0(seed_3 + 311U + skip_0 * 37U)) > _S139;

#line 760
                }
                else
                {

#line 760
                    hit_0 = false;

#line 760
                }

#line 760
            }

#line 760
            if(hit_0)
            {
                float _S140 = ((&q_3)->get_committed_distance());

#line 762
                float3 curO_0 = nOut_2 + dir_1 * float3((_S140 + 0.0010000000474974513f)) ;

#line 744
                uint _S141 = skip_0 + 1U;

#line 744
                instIdx_3 = instIdx_4;

#line 744
                prim_1 = prim_2;

#line 744
                bary_1 = bary_2;

#line 744
                skip_0 = _S141;

#line 744
                nOut_2 = curO_0;

#line 744
                continue;
            }

#line 744
            hit_0 = true;

#line 744
            instIdx_3 = instIdx_4;

#line 744
            prim_1 = prim_2;

#line 744
            bary_1 = bary_2;

#line 766
            break;
        }

#line 723
    }

#line 770
    if(!hit_0)
    {

#line 770
        bool hasEnv_1;

        if(kernelContext_18->params_0[7U] > 0U)
        {

#line 772
            hasEnv_1 = kernelContext_18->params_0[8U] > 0U;

#line 772
        }
        else
        {

#line 772
            hasEnv_1 = false;

#line 772
        }
        if(hasEnv_1)
        {

#line 773
            float3 _S142 = envRadiance_0(dir_1, kernelContext_18);

#line 773
            nOut_2 = _S142;

#line 773
        }
        else
        {

#line 773
            float _S143 = pf_0(14U, kernelContext_18);

#line 773
            float _S144 = pf_0(15U, kernelContext_18);

#line 773
            float _S145 = pf_0(16U, kernelContext_18);

#line 773
            nOut_2 = float3(_S143, _S144, _S145);

#line 773
        }

#line 773
        return nOut_2;
    }
    uint inst_2 = instIdx_3 * 16U;
    uint vo_1 = kernelContext_18->instances_0[inst_2];
    uint tri_1 = kernelContext_18->instances_0[inst_2 + 1U] + 3U * prim_1;
    uint mi_1 = kernelContext_18->instances_0[inst_2 + 2U] * 36U;

    uint i0_0 = kernelContext_18->indices_0[tri_1] + vo_1;
    uint i1_0 = kernelContext_18->indices_0[tri_1 + 1U] + vo_1;
    uint i2_0 = kernelContext_18->indices_0[tri_1 + 2U] + vo_1;

#line 782
    InstXform_0 _S146 = loadInstXform_0(inst_2 + 4U, kernelContext_18);

#line 782
    float3 _S147 = vertexPos_0(i0_0, kernelContext_18);

#line 782
    thread InstXform_0 _S148 = _S146;

#line 782
    float3 _S149 = xformPoint_0(&_S148, _S147);

#line 782
    float3 _S150 = vertexPos_0(i1_0, kernelContext_18);

#line 782
    thread InstXform_0 _S151 = _S146;

#line 782
    float3 _S152 = xformPoint_0(&_S151, _S150);

#line 782
    float3 _S153 = vertexPos_0(i2_0, kernelContext_18);

#line 782
    thread InstXform_0 _S154 = _S146;

#line 782
    float3 _S155 = xformPoint_0(&_S154, _S153);

#line 787
    float b1_1 = bary_1.x;
    float b2_1 = bary_1.y;
    float b0_0 = 1.0f - b1_1 - b2_1;

#line 789
    float3 _S156 = float3(b0_0) ;

#line 789
    float3 _S157 = float3(b1_1) ;

#line 789
    float3 _S158 = float3(b2_1) ;
    float3 hitP_2 = _S156 * _S149 + _S157 * _S152 + _S158 * _S155;

    float3 ng_1 = normalize(cross(_S152 - _S149, _S155 - _S149));
    bool outside_0 = (dot(ng_1, dir_1)) <= 0.0f;
    if(outside_0)
    {

#line 794
        nOut_2 = ng_1;

#line 794
    }
    else
    {

#line 794
        nOut_2 = - ng_1;

#line 794
    }

#line 794
    float3 _S159 = vertexNormal_0(i0_0, kernelContext_18);

#line 794
    float3 _S160 = vertexNormal_0(i1_0, kernelContext_18);

#line 794
    float3 _S161 = vertexNormal_0(i2_0, kernelContext_18);

#line 799
    float3 nsObj_0 = _S156 * _S159 + _S157 * _S160 + _S158 * _S161;

#line 799
    float3 ns_0;

#line 799
    float3 hitP_3;
    if((dot(nsObj_0, nsObj_0)) > 9.999999960041972e-13f)
    {

#line 800
        thread InstXform_0 _S162 = _S146;

#line 800
        NormalXform_0 _S163 = makeNormalXform_0(&_S162);

#line 800
        thread NormalXform_0 _S164 = _S163;

#line 800
        float3 _S165 = xformNormal_0(&_S164, _S159);

#line 800
        thread NormalXform_0 _S166 = _S163;

#line 800
        float3 _S167 = xformNormal_0(&_S166, _S160);

#line 800
        thread NormalXform_0 _S168 = _S163;

#line 800
        float3 _S169 = xformNormal_0(&_S168, _S161);

#line 806
        float3 ns_1 = normalize(_S156 * _S165 + _S157 * _S167 + _S158 * _S169);
        if((dot(ns_1, ng_1)) < 0.0f)
        {

#line 807
            ns_0 = - ns_1;

#line 807
        }
        else
        {

#line 807
            ns_0 = ns_1;

#line 807
        }

#line 807
        hitP_3 = shadingPointOffset_0(hitP_2, _S149, _S152, _S155, _S165, _S167, _S169, b1_1, b2_1, nOut_2);

#line 800
    }
    else
    {

#line 800
        ns_0 = ng_1;

#line 800
        hitP_3 = hitP_2;

#line 800
    }

#line 800
    float3 hitN_2;

#line 812
    if(outside_0)
    {

#line 812
        hitN_2 = ns_0;

#line 812
    }
    else
    {

#line 812
        hitN_2 = - ns_0;

#line 812
    }

    float3 hitAlb_2 = float3(kernelContext_18->materials_0[mi_1], kernelContext_18->materials_0[mi_1 + 1U], kernelContext_18->materials_0[mi_1 + 2U]);
    float3 hitEm_2 = float3(kernelContext_18->materials_0[mi_1 + 3U], kernelContext_18->materials_0[mi_1 + 4U], kernelContext_18->materials_0[mi_1 + 5U]);
    float hitMetal_2 = kernelContext_18->materials_0[mi_1 + 6U];
    uint texBase_0 = uint(kernelContext_18->materials_0[mi_1 + 10U]);
    uint texMR_0 = uint(kernelContext_18->materials_0[mi_1 + 11U]);
    uint texEm_0 = uint(kernelContext_18->materials_0[mi_1 + 12U]);
    bool _S170 = texBase_0 > 0U;

#line 820
    if(_S170)
    {

#line 820
        hit_0 = true;

#line 820
    }
    else
    {

#line 820
        hit_0 = texMR_0 > 0U;

#line 820
    }

#line 820
    if(hit_0)
    {

#line 820
        hit_0 = true;

#line 820
    }
    else
    {

#line 820
        hit_0 = texEm_0 > 0U;

#line 820
    }

#line 820
    float3 hitAlb_3;

#line 820
    float3 hitEm_3;

#line 820
    float hitMetal_3;

#line 820
    if(hit_0)
    {
        uint _S171 = 2U * i0_0;
        uint _S172 = 2U * i1_0;
        uint _S173 = 2U * i2_0;
        float2 uv_1 = float2(b0_0)  * float2(kernelContext_18->uvs_0[_S171], kernelContext_18->uvs_0[_S171 + 1U]) + float2(b1_1)  * float2(kernelContext_18->uvs_0[_S172], kernelContext_18->uvs_0[_S172 + 1U]) + float2(b2_1)  * float2(kernelContext_18->uvs_0[_S173], kernelContext_18->uvs_0[_S173 + 1U]);
        if(_S170)
        {

#line 826
            hitAlb_3 = hitAlb_2 * (((&kernelContext_18->texHeap_0->textures_0)->data_0[texBase_0 - 1U]).sample((kernelContext_18->texHeap_0->linearSampler_0), (uv_1), level((2.0f)))).xyz;

#line 826
        }
        else
        {

#line 826
            hitAlb_3 = hitAlb_2;

#line 826
        }

#line 832
        if(texMR_0 > 0U)
        {

#line 832
            hitMetal_3 = hitMetal_2 * (((&kernelContext_18->texHeap_0->textures_0)->data_0[texMR_0 - 1U]).sample((kernelContext_18->texHeap_0->linearSampler_0), (uv_1), level((2.0f)))).z;

#line 832
        }
        else
        {

#line 832
            hitMetal_3 = hitMetal_2;

#line 832
        }

#line 838
        if(texEm_0 > 0U)
        {

#line 838
            hitEm_3 = hitEm_2 * (((&kernelContext_18->texHeap_0->textures_0)->data_0[texEm_0 - 1U]).sample((kernelContext_18->texHeap_0->linearSampler_0), (uv_1), level((2.0f)))).xyz;

#line 838
        }
        else
        {

#line 838
            hitEm_3 = hitEm_2;

#line 838
        }

#line 820
    }
    else
    {

#line 820
        hitAlb_3 = hitAlb_2;

#line 820
        hitEm_3 = hitEm_2;

#line 820
        hitMetal_3 = hitMetal_2;

#line 820
    }

#line 820
    float3 _S174 = shadeOpaqueHit_0(instIdx_3, hitP_3, nOut_2, hitN_2, hitAlb_3, hitEm_3, hitMetal_3, camOrg_4, baseCell_5, useHashCache_1, includeEmission_2, seed_3, kernelContext_18);

#line 846
    return _S174;
}


#line 65
float lum_0(float3 c_1)
{

#line 65
    return dot(c_1, float3(0.2125999927520752f, 0.71520000696182251f, 0.072200000286102295f));
}


#line 1074
float3 clampFirefly_0(float3 c_2, float maxRad_0)
{
    if(maxRad_0 <= 0.0f)
    {

#line 1077
        return c_2;
    }

#line 1078
    float l_1 = lum_0(c_2);

#line 1078
    float3 _S175;
    if(l_1 > maxRad_0)
    {

#line 1079
        _S175 = c_2 * float3((maxRad_0 / l_1)) ;

#line 1079
    }
    else
    {

#line 1079
        _S175 = c_2;

#line 1079
    }

#line 1079
    return _S175;
}


#line 383
void hashDeposit_0(float3 pos_3, float3 n_8, float3 camOrg_5, float baseCell_6, float3 rad_2, KernelContext_0 thread* kernelContext_19)
{

#line 383
    bool _S176;

    if(any(isnan(rad_2)))
    {

#line 385
        _S176 = true;

#line 385
    }
    else
    {

#line 385
        _S176 = any(isinf(rad_2));

#line 385
    }

#line 385
    if(_S176)
    {

#line 386
        return;
    }

#line 387
    thread uint sig_2;
    uint _S177 = hashCell_0(pos_3, n_8, camOrg_5, baseCell_6, &sig_2);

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
        uint idx_1 = (_S177 + probe_1) & 262143U;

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
            _S176 = true;

#line 394
        }
        else
        {

#line 394
            _S176 = prev_0 == sig_2;

#line 394
        }

#line 394
        if(_S176)
        {
            uint b_4 = idx_1 * 4U;
            uint _S178 = b_4 + 3U;
            if((*(kernelContext_19->hashAccum_0+_S178)) < 32768U)
            {
                float3 clamped_0 = clamp(rad_2, float3(0.0f) , float3(64.0f) );

                uint _S179 = atomic_fetch_add_explicit(((atomic_uint device*)(kernelContext_19->hashAccum_0+b_4)), uint(clamped_0.x * 1024.0f + 0.5f), memory_order_relaxed);
                uint _S180 = atomic_fetch_add_explicit(((atomic_uint device*)(kernelContext_19->hashAccum_0+(b_4 + 1U))), uint(clamped_0.y * 1024.0f + 0.5f), memory_order_relaxed);
                uint _S181 = atomic_fetch_add_explicit(((atomic_uint device*)(kernelContext_19->hashAccum_0+(b_4 + 2U))), uint(clamped_0.z * 1024.0f + 0.5f), memory_order_relaxed);
                uint _S182 = atomic_fetch_add_explicit(((atomic_uint device*)(kernelContext_19->hashAccum_0+_S178)), 1U, memory_order_relaxed);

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


#line 1093
float evalGtao_0(uint2 tid_0, float3 p_3, float3 n_9, float depth_0, uint w_4, uint h_4, float aspect_3, float tanHalf_2, float3 camOrg_6, float aoRadius_0, float aoStrength_0, uint seed_4, KernelContext_0 thread* kernelContext_20)
{

#line 1105
    bool _S183;

    if(aoStrength_0 <= 9.9999997473787516e-05f)
    {

#line 1107
        _S183 = true;

#line 1107
    }
    else
    {

#line 1107
        _S183 = aoRadius_0 <= 9.9999997473787516e-05f;

#line 1107
    }

#line 1107
    if(_S183)
    {

#line 1108
        return 1.0f;
    }

#line 1109
    float _S184 = float(h_4);

#line 1109
    float pxRadius_0 = clamp(aoRadius_0 * _S184 / max(2.0f * tanHalf_2 * depth_0, 9.9999997473787516e-05f), 1.5f, 28.0f);
    if(pxRadius_0 < 1.5f)
    {

#line 1111
        return 1.0f;
    }
    float _S185 = 1.0f / (aoRadius_0 * aoRadius_0);
    float2 aoBn_0 = stBlueNoise2_0(tid_0, kernelContext_20->params_0[4U], 5U);
    float _S186 = aoBn_0.x;
    float _S187 = 0.64999997615814209f + 0.34999999403953552f * aoBn_0.y;

#line 1116
    float _S188 = pf_0(21U, kernelContext_20);

#line 1116
    float _S189 = pf_0(25U, kernelContext_20);

#line 1116
    float _S190 = pf_0(29U, kernelContext_20);

#line 1122
    float3 camR_0 = float3(_S188, _S189, _S190);

#line 1122
    float _S191 = pf_0(22U, kernelContext_20);

#line 1122
    float _S192 = pf_0(26U, kernelContext_20);

#line 1122
    float _S193 = pf_0(30U, kernelContext_20);
    float3 camU_0 = float3(_S191, _S192, _S193);

#line 1123
    float _S194 = pf_0(23U, kernelContext_20);

#line 1123
    float _S195 = pf_0(27U, kernelContext_20);

#line 1123
    float _S196 = pf_0(31U, kernelContext_20);
    float3 camF_0 = float3(_S194, _S195, _S196);
    float sx_0 = 2.0f * aspect_3 * tanHalf_2 / float(w_4);
    float sy_0 = -2.0f * tanHalf_2 / _S184;
    float3 _S197 = camR_0 * float3(sx_0) ;
    float3 _S198 = camU_0 * float3(sy_0) ;

#line 1128
    float _S199 = pf_0(17U, kernelContext_20);
    float3 _S200 = camR_0 * float3(((-1.0f + _S199) * aspect_3 * tanHalf_2 + 0.5f * sx_0)) ;

#line 1129
    float _S201 = pf_0(18U, kernelContext_20);

    float3 _S202 = _S200 + camU_0 * float3(((1.0f + _S201) * tanHalf_2 + 0.5f * sy_0))  - camF_0;

#line 1131
    uint s_4 = 0U;

#line 1131
    float occSum_0 = 0.0f;

#line 1136
    for(;;)
    {

#line 1136
        if(s_4 < 2U)
        {
        }
        else
        {

#line 1136
            break;
        }
        float phi_1 = (float(s_4) + _S186) * 1.5707963705062866f;
        float2 _S203 = float2(cos(phi_1), sin(phi_1));

#line 1139
        float maxOccPos_0 = 0.0f;

#line 1139
        float maxOccNeg_0 = 0.0f;

#line 1139
        uint k_2 = 0U;



        for(;;)
        {

#line 1143
            if(k_2 < 3U)
            {
            }
            else
            {

#line 1143
                break;
            }


            float2 _S204 = float2(tid_0);

#line 1147
            float2 _S205 = _S203 * float2(max(pxRadius_0 * STEP_FRACS_0[k_2] * _S187, 1.0f)) ;

#line 1147
            int2 _S206 = int2(round(_S204 + _S205));
            int _S207 = _S206.x;

#line 1148
            if(_S207 >= int(0))
            {

#line 1148
                _S183 = _S207 < int(w_4);

#line 1148
            }
            else
            {

#line 1148
                _S183 = false;

#line 1148
            }

#line 1148
            bool _S208;

#line 1148
            if(_S183)
            {

#line 1148
                _S208 = (_S206.y) >= int(0);

#line 1148
            }
            else
            {

#line 1148
                _S208 = false;

#line 1148
            }

#line 1148
            bool _S209;

#line 1148
            if(_S208)
            {

#line 1148
                _S209 = (_S206.y) < int(h_4);

#line 1148
            }
            else
            {

#line 1148
                _S209 = false;

#line 1148
            }

#line 1148
            bool _S210;

#line 1148
            float maxOccPos_1;

#line 1148
            if(_S209)
            {
                int3 _S211 = int3(_S206, int(0));

#line 1150
                float qZ_0 = ((kernelContext_20->curGuide_0).read(vec<uint,2>(((_S211)).xy), uint(((_S211)).z))).w;
                if(qZ_0 > 9.9999997473787516e-06f)
                {

                    float3 d_4 = camOrg_6 + float3(qZ_0)  * (_S202 + float3(float(_S207))  * _S197 + float3(float(_S206.y))  * _S198) - p_3;
                    float d2_0 = dot(d_4, d_4);
                    float falloff_0 = saturate(1.0f - d2_0 * _S185);
                    if(falloff_0 > 0.0f)
                    {

#line 1157
                        _S210 = d2_0 > 9.99999993922529029e-09f;

#line 1157
                    }
                    else
                    {

#line 1157
                        _S210 = false;

#line 1157
                    }

#line 1157
                    if(_S210)
                    {

#line 1157
                        maxOccPos_1 = max(maxOccPos_0, saturate(dot(d_4, n_9) * rsqrt(d2_0) - 0.05000000074505806f) * falloff_0);

#line 1157
                    }
                    else
                    {

#line 1157
                        maxOccPos_1 = maxOccPos_0;

#line 1157
                    }

#line 1151
                }
                else
                {

#line 1151
                    maxOccPos_1 = maxOccPos_0;

#line 1151
                }

#line 1148
            }
            else
            {

#line 1148
                maxOccPos_1 = maxOccPos_0;

#line 1148
            }

#line 1165
            int2 _S212 = int2(round(_S204 - _S205));
            int _S213 = _S212.x;

#line 1166
            if(_S213 >= int(0))
            {

#line 1166
                _S210 = _S213 < int(w_4);

#line 1166
            }
            else
            {

#line 1166
                _S210 = false;

#line 1166
            }

#line 1166
            bool _S214;

#line 1166
            if(_S210)
            {

#line 1166
                _S214 = (_S212.y) >= int(0);

#line 1166
            }
            else
            {

#line 1166
                _S214 = false;

#line 1166
            }

#line 1166
            bool _S215;

#line 1166
            if(_S214)
            {

#line 1166
                _S215 = (_S212.y) < int(h_4);

#line 1166
            }
            else
            {

#line 1166
                _S215 = false;

#line 1166
            }

#line 1166
            float maxOccNeg_1;

#line 1166
            if(_S215)
            {
                int3 _S216 = int3(_S212, int(0));

#line 1168
                float qZ_1 = ((kernelContext_20->curGuide_0).read(vec<uint,2>(((_S216)).xy), uint(((_S216)).z))).w;
                if(qZ_1 > 9.9999997473787516e-06f)
                {

                    float3 d_5 = camOrg_6 + float3(qZ_1)  * (_S202 + float3(float(_S213))  * _S197 + float3(float(_S212.y))  * _S198) - p_3;
                    float d2_1 = dot(d_5, d_5);
                    float falloff_1 = saturate(1.0f - d2_1 * _S185);

#line 1174
                    bool _S217;
                    if(falloff_1 > 0.0f)
                    {

#line 1175
                        _S217 = d2_1 > 9.99999993922529029e-09f;

#line 1175
                    }
                    else
                    {

#line 1175
                        _S217 = false;

#line 1175
                    }

#line 1175
                    if(_S217)
                    {

#line 1175
                        maxOccNeg_1 = max(maxOccNeg_0, saturate(dot(d_5, n_9) * rsqrt(d2_1) - 0.05000000074505806f) * falloff_1);

#line 1175
                    }
                    else
                    {

#line 1175
                        maxOccNeg_1 = maxOccNeg_0;

#line 1175
                    }

#line 1169
                }
                else
                {

#line 1169
                    maxOccNeg_1 = maxOccNeg_0;

#line 1169
                }

#line 1166
            }
            else
            {

#line 1166
                maxOccNeg_1 = maxOccNeg_0;

#line 1166
            }

#line 1143
            uint _S218 = k_2 + 1U;

#line 1143
            maxOccPos_0 = maxOccPos_1;

#line 1143
            maxOccNeg_0 = maxOccNeg_1;

#line 1143
            k_2 = _S218;

#line 1143
        }

#line 1183
        float occSum_1 = occSum_0 + (maxOccPos_0 + maxOccNeg_0);

#line 1136
        s_4 = s_4 + 1U;

#line 1136
        occSum_0 = occSum_1;

#line 1136
    }

#line 1187
    return pow(saturate(1.0f - occSum_0 * 0.37999999523162842f), aoStrength_0);
}


#line 1083
float3 gtaoMultiBounce_0(float ao_0, float3 albedo_0)
{



    float3 _S219 = float3(ao_0) ;

#line 1088
    return max(_S219, ((_S219 * (float3(2.0404000282287598f)  * albedo_0 - float3(0.33239999413490295f) ) + (float3(-4.795100212097168f)  * albedo_0 + float3(0.64170002937316895f) )) * _S219 + (float3(2.7551999092102051f)  * albedo_0 + float3(0.69029998779296875f) )) * _S219);
}


#line 246
float3 sampleVndfWorld_0(float3 wo_0, float3 n_10, float alpha_1, float u1_2, float u2_2)
{
    thread float3 t_7;

#line 248
    thread float3 b_5;
    basis_0(n_10, &t_7, &b_5);

    float3 vh_0 = normalize(float3(alpha_1 * dot(wo_0, t_7), alpha_1 * dot(wo_0, b_5), max(dot(wo_0, n_10), 9.9999997473787516e-05f)));
    float _S220 = vh_0.x;

#line 252
    float _S221 = vh_0.y;

#line 252
    float lensq_0 = _S220 * _S220 + _S221 * _S221;

#line 252
    float3 t1_0;
    if(lensq_0 > 0.0f)
    {

#line 253
        t1_0 = float3(- _S221, _S220, 0.0f) * float3(rsqrt(lensq_0)) ;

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
    float _S222 = 1.0f - a_3 * a_3;

#line 260
    float bs_0 = (1.0f - s_5) * sqrt(max(_S222, 0.0f)) + s_5 * (r_4 * sin(phi_2));
    float3 nh_0 = float3(a_3)  * t1_0 + float3(bs_0)  * cross(vh_0, t1_0) + float3(sqrt(max(0.0f, _S222 - bs_0 * bs_0)))  * vh_0;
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


#line 853
float3 traceSpecularChain_0(float3 curOrg_0, float3 curDir_0, float3 thr_0, float3 camOrg_7, float baseCell_7, bool useHashCache_2, uint seed_5, KernelContext_0 thread* kernelContext_21)
{

#line 860
    bool cacheHit_1;

    if(kernelContext_21->params_0[7U] > 0U)
    {

#line 862
        cacheHit_1 = kernelContext_21->params_0[8U] > 0U;

#line 862
    }
    else
    {

#line 862
        cacheHit_1 = false;

#line 862
    }

#line 862
    float _S223 = pf_0(14U, kernelContext_21);

#line 862
    float _S224 = pf_0(15U, kernelContext_21);

#line 862
    float _S225 = pf_0(16U, kernelContext_21);
    float3 _S226 = float3(_S223, _S224, _S225);

    bool _S227 = kernelContext_21->params_0[9U] != 0U;

#line 865
    float3 hitP_4 = curDir_0;

#line 865
    uint bounce_0 = 0U;

#line 865
    float3 bgInc_0 = curOrg_0;

#line 865
    float3 _S228 = thr_0;
    for(;;)
    {

#line 866
        if(bounce_0 < 8U)
        {
        }
        else
        {

#line 866
            break;
        }
        thread RayDesc_0 ray_4;
        (&ray_4)->Origin_0 = bgInc_0;
        (&ray_4)->Direction_0 = hitP_4;
        (&ray_4)->TMin_0 = 0.0f;
        (&ray_4)->TMax_0 = 1.00000001504746622e+30f;
        thread raytracing::intersection_query<raytracing::triangle_data, raytracing::instancing> q_4;
        (&q_4)->reset({ (ray_4.Origin_0), (ray_4.Direction_0), (ray_4.TMin_0), (ray_4.TMax_0) }, (kernelContext_21->scene_0), (255U), _slang_ray_flags_to_intersection_params((1U)));
        for(;;)
        {

#line 875
            bool _S229 = ((&q_4)->next());

#line 875
            if(_S229)
            {
            }
            else
            {

#line 875
                break;
            }

#line 875
        }

        uint _S230 = (_slang_committed_intersection_type_to_uint((&q_4)->get_committed_intersection_type()));

#line 877
        if(_S230 != 1U)
        {

#line 878
            if(cacheHit_1)
            {

#line 878
                float3 _S231 = envRadiance_0(hitP_4, kernelContext_21);

#line 878
                hitP_4 = _S231;

#line 878
            }
            else
            {

#line 878
                hitP_4 = _S226;

#line 878
            }

#line 878
            return _S228 * hitP_4;
        }
        uint instIdx_5 = ((&q_4)->get_committed_instance_id());
        uint prim_3 = ((&q_4)->get_committed_primitive_id());
        float2 bary_3 = ((&q_4)->get_committed_triangle_barycentric_coord());

#line 882
        bool _S232;
        if(_S227)
        {

#line 883
            float _S233 = opacityAtGi_0(instIdx_5, prim_3, bary_3, kernelContext_21);


            if(_S233 < 0.05000000074505806f)
            {

#line 886
                _S232 = true;

#line 886
            }
            else
            {

#line 886
                if(_S233 < 0.99000000953674316f)
                {

#line 886
                    _S232 = (hash01_0(seed_5 + 401U + bounce_0 * 53U)) > _S233;

#line 886
                }
                else
                {

#line 886
                    _S232 = false;

#line 886
                }

#line 886
            }

#line 886
            if(_S232)
            {
                float _S234 = ((&q_4)->get_committed_distance());

#line 888
                bgInc_0 = bgInc_0 + hitP_4 * float3((_S234 + 0.0010000000474974513f)) ;
                bounce_0 = bounce_0 + 1U;

#line 866
                continue;
            }

#line 883
        }

#line 892
        uint inst_3 = instIdx_5 * 16U;
        uint vo_2 = kernelContext_21->instances_0[inst_3];
        uint tri_2 = kernelContext_21->instances_0[inst_3 + 1U] + 3U * prim_3;
        uint mi_2 = kernelContext_21->instances_0[inst_3 + 2U] * 36U;

        uint i0_1 = kernelContext_21->indices_0[tri_2] + vo_2;
        uint i1_1 = kernelContext_21->indices_0[tri_2 + 1U] + vo_2;
        uint i2_1 = kernelContext_21->indices_0[tri_2 + 2U] + vo_2;

#line 899
        InstXform_0 _S235 = loadInstXform_0(inst_3 + 4U, kernelContext_21);

#line 899
        float3 _S236 = vertexPos_0(i0_1, kernelContext_21);

#line 899
        thread InstXform_0 _S237 = _S235;

#line 899
        float3 _S238 = xformPoint_0(&_S237, _S236);

#line 899
        float3 _S239 = vertexPos_0(i1_1, kernelContext_21);

#line 899
        thread InstXform_0 _S240 = _S235;

#line 899
        float3 _S241 = xformPoint_0(&_S240, _S239);

#line 899
        float3 _S242 = vertexPos_0(i2_1, kernelContext_21);

#line 899
        thread InstXform_0 _S243 = _S235;

#line 899
        float3 _S244 = xformPoint_0(&_S243, _S242);

#line 904
        float b1_2 = bary_3.x;
        float b2_2 = bary_3.y;
        float b0_1 = 1.0f - b1_2 - b2_2;

#line 906
        float3 _S245 = float3(b0_1) ;

#line 906
        float3 _S246 = float3(b1_2) ;

#line 906
        float3 _S247 = float3(b2_2) ;
        float3 hitP_5 = _S245 * _S238 + _S246 * _S241 + _S247 * _S244;

        float3 ng_2 = normalize(cross(_S241 - _S238, _S244 - _S238));
        bool outside_1 = (dot(ng_2, hitP_4)) <= 0.0f;

#line 910
        float3 ngFace_0;
        if(outside_1)
        {

#line 911
            ngFace_0 = ng_2;

#line 911
        }
        else
        {

#line 911
            ngFace_0 = - ng_2;

#line 911
        }

#line 911
        float3 _S248 = vertexNormal_0(i0_1, kernelContext_21);

#line 911
        float3 _S249 = vertexNormal_0(i1_1, kernelContext_21);

#line 911
        float3 _S250 = vertexNormal_0(i2_1, kernelContext_21);

#line 916
        float3 nsObj_1 = _S245 * _S248 + _S246 * _S249 + _S247 * _S250;
        float3 _S251 = float3(0.0f) ;


        bool hasSmooth_0 = (dot(nsObj_1, nsObj_1)) > 9.999999960041972e-13f;

#line 920
        float3 ns_2;

#line 920
        float3 wn0_0;

#line 920
        float3 wn1_0;

#line 920
        float3 wn2_0;
        if(hasSmooth_0)
        {

#line 921
            thread InstXform_0 _S252 = _S235;

#line 921
            NormalXform_0 _S253 = makeNormalXform_0(&_S252);

#line 921
            thread NormalXform_0 _S254 = _S253;

#line 921
            float3 _S255 = xformNormal_0(&_S254, _S248);

#line 921
            thread NormalXform_0 _S256 = _S253;

#line 921
            float3 _S257 = xformNormal_0(&_S256, _S249);

#line 921
            thread NormalXform_0 _S258 = _S253;

#line 921
            float3 _S259 = xformNormal_0(&_S258, _S250);

#line 927
            float3 ns_3 = normalize(_S245 * _S255 + _S246 * _S257 + _S247 * _S259);
            if((dot(ns_3, ng_2)) < 0.0f)
            {

#line 928
                ns_2 = - ns_3;

#line 928
            }
            else
            {

#line 928
                ns_2 = ns_3;

#line 928
            }

#line 928
            wn0_0 = _S255;

#line 928
            wn1_0 = _S257;

#line 928
            wn2_0 = _S259;

#line 921
        }
        else
        {

#line 921
            ns_2 = ng_2;

#line 921
            wn0_0 = _S251;

#line 921
            wn1_0 = _S251;

#line 921
            wn2_0 = _S251;

#line 921
        }

#line 921
        float3 nFace_0;

#line 931
        if(outside_1)
        {

#line 931
            nFace_0 = ns_2;

#line 931
        }
        else
        {

#line 931
            nFace_0 = - ns_2;

#line 931
        }

        float3 hitAlb_4 = float3(kernelContext_21->materials_0[mi_2], kernelContext_21->materials_0[mi_2 + 1U], kernelContext_21->materials_0[mi_2 + 2U]);
        float3 hitEm_4 = float3(kernelContext_21->materials_0[mi_2 + 3U], kernelContext_21->materials_0[mi_2 + 4U], kernelContext_21->materials_0[mi_2 + 5U]);
        float hitMetal_4 = kernelContext_21->materials_0[mi_2 + 6U];
        float hitRough_0 = kernelContext_21->materials_0[mi_2 + 7U];
        uint texBase_1 = uint(kernelContext_21->materials_0[mi_2 + 10U]);
        uint texMR_1 = uint(kernelContext_21->materials_0[mi_2 + 11U]);
        uint texEm_1 = uint(kernelContext_21->materials_0[mi_2 + 12U]);
        bool _S260 = texBase_1 > 0U;

#line 940
        if(_S260)
        {

#line 940
            _S232 = true;

#line 940
        }
        else
        {

#line 940
            _S232 = texMR_1 > 0U;

#line 940
        }

#line 940
        bool _S261;

#line 940
        if(_S232)
        {

#line 940
            _S261 = true;

#line 940
        }
        else
        {

#line 940
            _S261 = texEm_1 > 0U;

#line 940
        }

#line 940
        float3 hitAlb_5;

#line 940
        float3 hitEm_5;

#line 940
        float hitMetal_5;

#line 940
        float hitRough_1;

#line 940
        if(_S261)
        {
            uint _S262 = 2U * i0_1;
            uint _S263 = 2U * i1_1;
            uint _S264 = 2U * i2_1;
            float2 uv_2 = float2(b0_1)  * float2(kernelContext_21->uvs_0[_S262], kernelContext_21->uvs_0[_S262 + 1U]) + float2(b1_2)  * float2(kernelContext_21->uvs_0[_S263], kernelContext_21->uvs_0[_S263 + 1U]) + float2(b2_2)  * float2(kernelContext_21->uvs_0[_S264], kernelContext_21->uvs_0[_S264 + 1U]);
            if(_S260)
            {

#line 946
                hitAlb_5 = hitAlb_4 * (((&kernelContext_21->texHeap_0->textures_0)->data_0[texBase_1 - 1U]).sample((kernelContext_21->texHeap_0->linearSampler_0), (uv_2), level((2.0f)))).xyz;

#line 946
            }
            else
            {

#line 946
                hitAlb_5 = hitAlb_4;

#line 946
            }

#line 952
            if(texMR_1 > 0U)
            {


                float2 hRM_0 = (((&kernelContext_21->texHeap_0->textures_0)->data_0[texMR_1 - 1U]).sample((kernelContext_21->texHeap_0->linearSampler_0), (uv_2), level((2.0f)))).yz;
                float hitRough_2 = hitRough_0 * hRM_0.x;

#line 957
                hitMetal_5 = hitMetal_4 * hRM_0.y;

#line 957
                hitRough_1 = hitRough_2;

#line 952
            }
            else
            {

#line 952
                hitMetal_5 = hitMetal_4;

#line 952
                hitRough_1 = hitRough_0;

#line 952
            }

#line 960
            if(texEm_1 > 0U)
            {

#line 960
                hitEm_5 = hitEm_4 * (((&kernelContext_21->texHeap_0->textures_0)->data_0[texEm_1 - 1U]).sample((kernelContext_21->texHeap_0->linearSampler_0), (uv_2), level((2.0f)))).xyz;

#line 960
            }
            else
            {

#line 960
                hitEm_5 = hitEm_4;

#line 960
            }

#line 940
        }
        else
        {

#line 940
            hitMetal_5 = hitMetal_4;

#line 940
            hitRough_1 = hitRough_0;

#line 940
            hitAlb_5 = hitAlb_4;

#line 940
            hitEm_5 = hitEm_4;

#line 940
        }

#line 967
        float hitTrans_0 = kernelContext_21->materials_0[mi_2 + 8U];
        float _S265 = max(kernelContext_21->materials_0[mi_2 + 9U], 1.0010000467300415f);
        uint bSeed_0 = seed_5 + bounce_0 * 97U;

#line 969
        bool _S266;


        if(hitTrans_0 > 0.0099999997764825821f)
        {

#line 972
            _S266 = (hash01_0(bSeed_0 + 19U)) < (hitTrans_0 * (1.0f - hitMetal_5));

#line 972
        }
        else
        {

#line 972
            _S266 = false;

#line 972
        }

#line 972
        bool _S267;

#line 972
        float3 hHit_0;

#line 972
        float3 hHit_1;

#line 972
        float3 refl_0;

#line 972
        float eta_1;

#line 972
        if(_S266)
        {
            if(outside_1)
            {

#line 974
                eta_1 = _S265;

#line 974
            }
            else
            {

#line 974
                eta_1 = 1.0f / _S265;

#line 974
            }
            float3 woHit_0 = - hitP_4;
            float _S268 = max(hitRough_1 * hitRough_1, 0.0010000000474974513f);

            if(hitRough_1 > 0.019999999552965164f)
            {

#line 978
                hHit_0 = sampleVndfWorld_0(woHit_0, nFace_0, _S268, hash01_0(bSeed_0 + 31U), hash01_0(bSeed_0 + 47U));

#line 978
            }
            else
            {

#line 978
                hHit_0 = nFace_0;

#line 978
            }

            if((dot(woHit_0, hHit_0)) <= 0.0f)
            {

#line 980
                hHit_1 = nFace_0;

#line 980
            }
            else
            {

#line 980
                hHit_1 = hHit_0;

#line 980
            }

            float _S269 = max(dot(woHit_0, hHit_1), 9.9999997473787516e-05f);
            float fHit_0 = fresnelDielectric_0(_S269, eta_1);
            float rHit_0 = 1.0f / eta_1;
            float _S270 = rHit_0 * rHit_0;

#line 985
            float kHit_0 = 1.0f - _S270 * (1.0f - _S269 * _S269);

            if(kHit_0 <= 0.0f)
            {

#line 987
                _S267 = true;

#line 987
            }
            else
            {

#line 987
                _S267 = (hash01_0(bSeed_0 + 67U)) < fHit_0;

#line 987
            }

#line 987
            float3 _S271;

#line 987
            float3 _S272;

#line 987
            if(_S267)
            {
                float3 refl_1 = normalize(reflect(hitP_4, hHit_1));
                if((dot(refl_1, ngFace_0)) <= 0.0f)
                {

#line 990
                    refl_0 = normalize(reflect(hitP_4, ngFace_0));

#line 990
                }
                else
                {

#line 990
                    refl_0 = refl_1;

#line 990
                }

#line 990
                _S271 = hitP_5 + ngFace_0 * float3(0.0010000000474974513f) ;

#line 990
                _S272 = _S228;

#line 987
            }
            else
            {

#line 997
                float3 _S273 = - woHit_0 * float3(rHit_0) ;

#line 997
                float3 refr_0 = normalize(_S273 + float3((rHit_0 * _S269 - sqrt(kHit_0)))  * hHit_1);
                if((dot(refr_0, ngFace_0)) >= 0.0f)
                {
                    float _S274 = max(dot(woHit_0, ngFace_0), 9.9999997473787516e-05f);
                    float kG_0 = 1.0f - _S270 * (1.0f - _S274 * _S274);
                    if(kG_0 <= 0.0f)
                    {

                        float3 _S275 = hitP_5 + ngFace_0 * float3(0.0010000000474974513f) ;

#line 1005
                        hitP_4 = normalize(reflect(hitP_4, ngFace_0));

#line 1005
                        bgInc_0 = _S275;
                        bounce_0 = bounce_0 + 1U;

#line 866
                        continue;
                    }

#line 866
                    refl_0 = normalize(_S273 + float3((rHit_0 * _S274 - sqrt(kG_0)))  * ngFace_0);

#line 998
                }
                else
                {

#line 998
                    refl_0 = refr_0;

#line 998
                }

#line 1012
                float3 _S276 = _S228 * (hitAlb_5 * float3(_S270) );

#line 1012
                _S271 = hitP_5 - ngFace_0 * float3(0.0010000000474974513f) ;

#line 1012
                _S272 = _S276;

#line 987
            }

#line 987
            hitP_4 = refl_0;

#line 987
            bgInc_0 = _S271;

#line 987
            _S228 = _S272;

#line 1014
            bounce_0 = bounce_0 + 1U;

#line 866
            continue;
        }

#line 1018
        if(hitMetal_5 > 0.69999998807907104f)
        {

#line 1018
            _S267 = hitRough_1 < 0.34999999403953552f;

#line 1018
        }
        else
        {

#line 1018
            _S267 = false;

#line 1018
        }

#line 1018
        bool _S277;

#line 1018
        if(_S267)
        {

#line 1018
            _S277 = bounce_0 < 7U;

#line 1018
        }
        else
        {

#line 1018
            _S277 = false;

#line 1018
        }

#line 1018
        if(_S277)
        {
            float3 woHit_1 = - hitP_4;
            float _S278 = max(hitRough_1 * hitRough_1, 0.0010000000474974513f);
            bool _S279 = hitRough_1 > 0.019999999552965164f;
            if(_S279)
            {

#line 1023
                hHit_0 = sampleVndfWorld_0(woHit_1, nFace_0, _S278, hash01_0(bSeed_0 + 31U), hash01_0(bSeed_0 + 47U));

#line 1023
            }
            else
            {

#line 1023
                hHit_0 = nFace_0;

#line 1023
            }

            float3 refl_2 = normalize(reflect(hitP_4, hHit_0));
            if((dot(refl_2, ngFace_0)) <= 0.0f)
            {

#line 1026
                hHit_1 = normalize(reflect(hitP_4, ngFace_0));

#line 1026
            }
            else
            {

#line 1026
                hHit_1 = refl_2;

#line 1026
            }

            float _S280 = max(dot(hHit_1, nFace_0), 9.9999997473787516e-05f);
            if(_S279)
            {

#line 1029
                eta_1 = G1_0(_S280, _S278);

#line 1029
            }
            else
            {

#line 1029
                eta_1 = 1.0f;

#line 1029
            }

#line 1029
            bool _S281;
            if(kernelContext_21->params_0[10U] != 0U)
            {

#line 1030
                _S281 = _S279;

#line 1030
            }
            else
            {

#line 1030
                _S281 = false;

#line 1030
            }
            if(_S281)
            {

#line 1031
                float _S282 = ggxAlbedo_0(max(dot(woHit_1, nFace_0), 9.9999997473787516e-05f), _S278, kernelContext_21);

#line 1031
                refl_0 = float3(1.0f)  + hitAlb_5 * float3((1.0f / max(_S282, 0.05000000074505806f) - 1.0f)) ;

#line 1031
            }
            else
            {

#line 1031
                refl_0 = float3(1.0f) ;

#line 1031
            }

            float3 _S283 = _S228 * (schlick_0(hitAlb_5, max(dot(woHit_1, hHit_0), 0.0f)) * float3(eta_1)  * refl_0);

            float3 _S284 = hitP_5 + ngFace_0 * float3(0.0010000000474974513f) ;

#line 1035
            hitP_4 = hHit_1;

#line 1035
            bgInc_0 = _S284;

#line 1035
            _S228 = _S283;
            bounce_0 = bounce_0 + 1U;

#line 866
            continue;
        }

#line 1041
        if(hasSmooth_0)
        {

#line 1041
            hitP_4 = shadingPointOffset_0(hitP_5, _S238, _S241, _S244, wn0_0, wn1_0, wn2_0, b1_2, b2_2, ngFace_0);

#line 1041
        }
        else
        {

#line 1041
            hitP_4 = hitP_5;

#line 1041
        }



        thread float3 cachedIndirect_2 = _S251;
        float2 hj_0 = float2(hash01_0(bSeed_0 + 61U), hash01_0(bSeed_0 + 67U));
        if(useHashCache_2)
        {

#line 1047
            bool _S285 = hashQuery_0(hitP_4, nFace_0, camOrg_7, baseCell_7, hj_0, &cachedIndirect_2, kernelContext_21);

#line 1047
            cacheHit_1 = _S285;

#line 1047
        }
        else
        {

#line 1047
            cacheHit_1 = false;

#line 1047
        }
        bool _S286 = !cacheHit_1;

#line 1048
        if(_S286)
        {

#line 1048
            cacheHit_1 = true;

#line 1048
        }
        else
        {

#line 1048
            if(useHashCache_2)
            {

#line 1048
                cacheHit_1 = (hash01_0(bSeed_0 + 71U)) < 0.25f;

#line 1048
            }
            else
            {

#line 1048
                cacheHit_1 = false;

#line 1048
            }

#line 1048
        }

#line 1048
        if(cacheHit_1)
        {

#line 1048
            float3 _S287 = traceRtBounce_0(hitP_4 + ngFace_0 * float3(0.0010000000474974513f) , cosineHemisphere_0(hash01_0(bSeed_0 + 79U), hash01_0(bSeed_0 + 83U), nFace_0), camOrg_7, baseCell_7, useHashCache_2, false, bSeed_0 + 89U, kernelContext_21);

#line 1048
            float _S288 = pf_0(54U, kernelContext_21);

#line 1054
            if(_S288 > 0.0f)
            {
                float l_2 = lum_0(_S287);
                if(l_2 > _S288)
                {

#line 1057
                    bgInc_0 = _S287 * float3((_S288 / l_2)) ;

#line 1057
                }
                else
                {

#line 1057
                    bgInc_0 = _S287;

#line 1057
                }

#line 1054
            }
            else
            {

#line 1054
                bgInc_0 = _S287;

#line 1054
            }

#line 1060
            float3 _S289 = max(bgInc_0, _S251);
            if(useHashCache_2)
            {

#line 1061
                hashDeposit_0(hitP_4, nFace_0, camOrg_7, baseCell_7, _S289, kernelContext_21);

#line 1061
            }

            if(_S286)
            {

#line 1064
                cachedIndirect_2 = _S289;

#line 1063
            }

#line 1048
        }

#line 1048
        float3 _S290 = shadeOpaqueHitIndirect_0(instIdx_5, hitP_4, ngFace_0, nFace_0, hitAlb_5, hitEm_5, hitMetal_5, cachedIndirect_2, true, bSeed_0 + 13U, kernelContext_21);

#line 1066
        return _S228 * _S290;
    }



    return float3(0.0f) ;
}


#line 1192
[[kernel]] void gi_trace(uint3 tid_1 [[thread_position_in_grid]], uint device* params_1 [[buffer(13)]], texture2d<uint, access::sample> curIds_1 [[texture(1)]], texture2d<float, access::sample> curGuide_1 [[texture(0)]], float device* albedoDepth_1 [[buffer(12)]], texture2d<float, access::read_write> texSpecOut_1 [[texture(7)]], float device* materials_1 [[buffer(5)]], texture2d<float, access::read_write> texIndirectOut_1 [[texture(6)]], uint device* lights_1 [[buffer(6)]], float device* curMotion_1 [[buffer(19)]], texture2d<float, access::sample> prevDirect_1 [[texture(2)]], texture2d<float, access::sample> prevIndirect_1 [[texture(3)]], texture2d<float, access::sample> prevSpec_1 [[texture(4)]], texture2d<float, access::sample> prevEmissive_1 [[texture(5)]], metal::raytracing::acceleration_structure<metal::raytracing::instancing> scene_1 [[buffer(1)]], uint device* instances_1 [[buffer(4)]], uint device* indices_1 [[buffer(3)]], float device* uvs_1 [[buffer(10)]], TexHeap_default_0 constant* texHeap_1 [[buffer(0)]], float device* envPixels_1 [[buffer(9)]], float device* positions_1 [[buffer(2)]], float device* vnormals_1 [[buffer(11)]], uint device* hashKeys_1 [[buffer(14)]], float device* hashRadiance_1 [[buffer(16)]], float device* emitCdf_1 [[buffer(8)]], float device* emitters_1 [[buffer(7)]], uint device* hashAccum_1 [[buffer(15)]], float device* beautyOut_1 [[buffer(17)]], float device* lightingOut_1 [[buffer(18)]])
{

#line 1192
    thread KernelContext_0 kernelContext_22;

#line 1192
    (&kernelContext_22)->params_0 = params_1;

#line 1192
    (&kernelContext_22)->curIds_0 = curIds_1;

#line 1192
    (&kernelContext_22)->curGuide_0 = curGuide_1;

#line 1192
    (&kernelContext_22)->albedoDepth_0 = albedoDepth_1;

#line 1192
    (&kernelContext_22)->texSpecOut_0 = texSpecOut_1;

#line 1192
    (&kernelContext_22)->materials_0 = materials_1;

#line 1192
    (&kernelContext_22)->texIndirectOut_0 = texIndirectOut_1;

#line 1192
    (&kernelContext_22)->lights_0 = lights_1;

#line 1192
    (&kernelContext_22)->curMotion_0 = curMotion_1;

#line 1192
    (&kernelContext_22)->prevDirect_0 = prevDirect_1;

#line 1192
    (&kernelContext_22)->prevIndirect_0 = prevIndirect_1;

#line 1192
    (&kernelContext_22)->prevSpec_0 = prevSpec_1;

#line 1192
    (&kernelContext_22)->prevEmissive_0 = prevEmissive_1;

#line 1192
    (&kernelContext_22)->scene_0 = scene_1;

#line 1192
    (&kernelContext_22)->instances_0 = instances_1;

#line 1192
    (&kernelContext_22)->indices_0 = indices_1;

#line 1192
    (&kernelContext_22)->uvs_0 = uvs_1;

#line 1192
    (&kernelContext_22)->texHeap_0 = texHeap_1;

#line 1192
    (&kernelContext_22)->envPixels_0 = envPixels_1;

#line 1192
    (&kernelContext_22)->positions_0 = positions_1;

#line 1192
    (&kernelContext_22)->vnormals_0 = vnormals_1;

#line 1192
    (&kernelContext_22)->hashKeys_0 = hashKeys_1;

#line 1192
    (&kernelContext_22)->hashRadiance_0 = hashRadiance_1;

#line 1192
    (&kernelContext_22)->emitCdf_0 = emitCdf_1;

#line 1192
    (&kernelContext_22)->emitters_0 = emitters_1;

#line 1192
    (&kernelContext_22)->hashAccum_0 = hashAccum_1;

#line 1192
    (&kernelContext_22)->beautyOut_0 = beautyOut_1;

#line 1192
    (&kernelContext_22)->lightingOut_0 = lightingOut_1;

    uint w_5 = params_1[0U];
    uint h_5 = params_1[1U];
    uint _S291 = tid_1.x;

#line 1196
    bool useSS_0;

#line 1196
    if(_S291 >= w_5)
    {

#line 1196
        useSS_0 = true;

#line 1196
    }
    else
    {

#line 1196
        useSS_0 = (tid_1.y) >= h_5;

#line 1196
    }

#line 1196
    if(useSS_0)
    {

#line 1197
        return;
    }
    uint2 _S292 = tid_1.xy;

#line 1199
    int2 _S293 = int2(_S292);
    int3 _S294 = int3(_S293, int(0));

#line 1200
    uint2 hid_0 = (((&kernelContext_22)->curIds_0).read(vec<uint,2>(((_S294)).xy), uint(((_S294)).z)).xy);
    uint _S295 = hid_0.x;

#line 1201
    if(_S295 == 0U)
    {

#line 1202
        return;
    }
    uint _S296 = tid_1.y;

#line 1204
    uint pixel_0 = _S296 * w_5 + _S291;
    float4 guide_0 = (((&kernelContext_22)->curGuide_0).read(vec<uint,2>(((_S294)).xy), uint(((_S294)).z)));


    uint _S297 = 4U * pixel_0;

#line 1208
    float depth_1 = (&kernelContext_22)->albedoDepth_0[_S297 + 3U];
    if(depth_1 <= 9.9999997473787516e-06f)
    {

#line 1210
        return;
    }
    uint _S298 = max((&kernelContext_22)->params_0[48U], 1U);
    uint _S299 = max((&kernelContext_22)->params_0[49U], 1U);

#line 1213
    float _S300 = pf_0(2U, &kernelContext_22);

    float aspect_4 = float(_S298) / float(_S299);

#line 1215
    float _S301 = pf_0(50U, &kernelContext_22);

#line 1215
    float _S302 = pf_0(51U, &kernelContext_22);

    if(_S298 == w_5)
    {

#line 1217
        useSS_0 = _S299 == h_5;

#line 1217
    }
    else
    {

#line 1217
        useSS_0 = false;

#line 1217
    }

#line 1217
    uint2 vbufCoord_0;
    if(useSS_0)
    {

#line 1218
        vbufCoord_0 = _S292;

#line 1218
    }
    else
    {

#line 1220
        uint _S303 = (_S291 * 2U + 1U) * _S298 / (2U * w_5);

#line 1220
        uint _S304 = min(_S303, _S298 - 1U);
        uint _S305 = (_S296 * 2U + 1U) * _S299 / (2U * h_5);

#line 1221
        vbufCoord_0 = uint2(_S304, min(_S305, _S299 - 1U));

#line 1218
    }



    float2 pxRay_0 = float2(float(vbufCoord_0.x) + 0.5f - _S301, float(vbufCoord_0.y) + 0.5f - _S302);

#line 1222
    float _S306 = pf_0(24U, &kernelContext_22);

#line 1222
    float _S307 = pf_0(28U, &kernelContext_22);

#line 1222
    float _S308 = pf_0(32U, &kernelContext_22);
    float3 camOrg_8 = float3(_S306, _S307, _S308);
    thread float3 camDir_1;

#line 1224
    float3 _S309 = pixelRayDir_0(pxRay_0, _S298, _S299, _S300, aspect_4, &camDir_1, &kernelContext_22);


    float3 p_4 = camOrg_8 + _S309 * float3((depth_1 / max(- camDir_1.z, 9.9999997473787516e-05f))) ;
    float3 wo_1 = - _S309;
    float3 n_11 = normalize(guide_0.xyz);

#line 1229
    float3 n_12;
    if((dot(wo_1, n_11)) < 0.0f)
    {

#line 1230
        n_12 = - n_11;

#line 1230
    }
    else
    {

#line 1230
        n_12 = n_11;

#line 1230
    }


    float3 albedo_1 = float3((&kernelContext_22)->albedoDepth_0[_S297], (&kernelContext_22)->albedoDepth_0[_S297 + 1U], (&kernelContext_22)->albedoDepth_0[_S297 + 2U]);

    uint mi_3 = (hid_0.y - 1U) * 36U;
    float4 _S310 = (((&kernelContext_22)->texSpecOut_0).read(vec<uint,2>(((_S293)).xy)));
    float _S311 = (&kernelContext_22)->materials_0[mi_3 + 6U];
    float _S312 = (&kernelContext_22)->materials_0[mi_3 + 7U];
    float _S313 = _S310.w;

#line 1239
    float rough_0;

#line 1239
    float metallic_0;

#line 1239
    if(_S313 >= 0.0f)
    {
        uint code_0 = uint(round(_S313));
        float sr_0 = float(code_0 & 63U) * 0.01587301678955555f;

        float _S314 = float((code_0 >> 6U) & 31U) * 0.032258063554763794f;

#line 1244
        rough_0 = sr_0 * sr_0;

#line 1244
        metallic_0 = _S314;

#line 1239
    }
    else
    {

#line 1239
        rough_0 = _S312;

#line 1239
        metallic_0 = _S311;

#line 1239
    }

#line 1246
    float transmission_0 = (&kernelContext_22)->materials_0[mi_3 + 8U];
    float _S315 = max((&kernelContext_22)->materials_0[mi_3 + 9U], 1.0010000467300415f);
    float coat_0 = (&kernelContext_22)->materials_0[mi_3 + 15U];
    float coatRough_0 = (&kernelContext_22)->materials_0[mi_3 + 16U];
    float volDensity_0 = (&kernelContext_22)->materials_0[mi_3 + 31U];
    float4 _S316 = (((&kernelContext_22)->texIndirectOut_0).read(vec<uint,2>(((_S293)).xy)));
    float giW_0 = _S316.w;

    uint giFlags_0 = (&kernelContext_22)->params_0[52U];
    if((giFlags_0 & 1U) != 0U)
    {

#line 1255
        useSS_0 = (&kernelContext_22)->params_0[55U] != 0U;

#line 1255
    }
    else
    {

#line 1255
        useSS_0 = false;

#line 1255
    }
    bool useSpec_0 = (giFlags_0 & 2U) != 0U;
    bool useCache_0 = (giFlags_0 & 4U) != 0U;
    bool useAo_0 = (giFlags_0 & 8U) != 0U;

#line 1258
    float _S317 = pf_0(53U, &kernelContext_22);
    float _S318 = max(_S317, 0.019999999552965164f);

#line 1259
    float _S319 = pf_0(54U, &kernelContext_22);

#line 1259
    float _S320 = pf_0(56U, &kernelContext_22);

    float _S321 = max(_S320, 0.05000000074505806f);

#line 1261
    float _S322 = pf_0(57U, &kernelContext_22);
    float aoStrength_1 = clamp(_S322, 0.0f, 2.0f);
    bool multiscatter_0 = (&kernelContext_22)->params_0[10U] != 0U;

    uint frameIdx_0 = (&kernelContext_22)->params_0[4U];
    uint seed_6 = ((pixel_0 * 747796405U) ^ (frameIdx_0 * 2654435761U)) ^ 1337U;
    float3 giOrigin_0 = p_4 + n_12 * float3(max(_S318 * 0.05000000074505806f, 0.0020000000949949026f)) ;

    float _S323 = max(dot(wo_1, n_12), 9.9999997473787516e-05f);
    float _S324 = max(rough_0 * rough_0, 0.0010000000474974513f);
    float _S325 = max(coatRough_0 * coatRough_0, 0.0010000000474974513f);
    float fSel_0 = fresnelDielectric_0(_S323, _S315);

#line 1272
    bool willTraceSpec_0;
    if(multiscatter_0)
    {

#line 1273
        willTraceSpec_0 = transmission_0 < 1.0f;

#line 1273
    }
    else
    {

#line 1273
        willTraceSpec_0 = false;

#line 1273
    }

#line 1273
    float fSelEval_0;
    if(willTraceSpec_0)
    {

#line 1274
        float _S326 = ggxAlbedo_0(_S323, _S324, &kernelContext_22);

#line 1274
        fSelEval_0 = fSel_0 * _S326;

#line 1274
    }
    else
    {

#line 1274
        fSelEval_0 = fSel_0;

#line 1274
    }

    float coatP_0 = coat_0 * fresnelDielectric_0(_S323, 1.5f);
    if(multiscatter_0)
    {

#line 1277
        willTraceSpec_0 = coat_0 > 0.0f;

#line 1277
    }
    else
    {

#line 1277
        willTraceSpec_0 = false;

#line 1277
    }

#line 1277
    float coatAtten_0;
    if(willTraceSpec_0)
    {

#line 1278
        float _S327 = ggxAlbedo_0(_S323, _S325, &kernelContext_22);

#line 1278
        coatAtten_0 = coatP_0 * _S327;

#line 1278
    }
    else
    {

#line 1278
        coatAtten_0 = coatP_0;

#line 1278
    }

    if(useSpec_0)
    {

#line 1280
        if(rough_0 < 0.44999998807907104f)
        {

#line 1280
            willTraceSpec_0 = true;

#line 1280
        }
        else
        {

#line 1280
            willTraceSpec_0 = metallic_0 > 0.25f;

#line 1280
        }

#line 1280
        if(willTraceSpec_0)
        {

#line 1280
            willTraceSpec_0 = true;

#line 1280
        }
        else
        {

#line 1280
            willTraceSpec_0 = coat_0 > 0.10000000149011612f;

#line 1280
        }

#line 1280
        if(willTraceSpec_0)
        {

#line 1280
            willTraceSpec_0 = true;

#line 1280
        }
        else
        {

#line 1280
            willTraceSpec_0 = transmission_0 > 0.0099999997764825821f;

#line 1280
        }

#line 1280
    }
    else
    {

#line 1280
        willTraceSpec_0 = false;

#line 1280
    }
    float _S328 = 1.0f - metallic_0;

#line 1281
    float _S329 = 1.0f - coatAtten_0;

#line 1281
    float kD_0 = _S328 * (1.0f - transmission_0) * (1.0f - fSelEval_0) * _S329;


    float3 diffBrdfWeight_0 = float3(kD_0)  * albedo_1;

#line 1284
    bool ssrHit_0;
    if(!willTraceSpec_0)
    {

#line 1285
        ssrHit_0 = transmission_0 < 0.0099999997764825821f;

#line 1285
    }
    else
    {

#line 1285
        ssrHit_0 = false;

#line 1285
    }

#line 1285
    float3 diffBrdfWeight_1;

#line 1285
    if(ssrHit_0)
    {

#line 1285
        diffBrdfWeight_1 = diffBrdfWeight_0 + float3((_S328 * fSelEval_0 * _S329)) ;

#line 1285
    }
    else
    {

#line 1285
        diffBrdfWeight_1 = diffBrdfWeight_0;

#line 1285
    }

#line 1290
    float3 _S330 = float3(0.0f) ;
    float3 _S331 = float3(0.0010000000474974513f) ;

#line 1291
    if(any(diffBrdfWeight_1 > _S331))
    {

#line 1291
        ssrHit_0 = giW_0 > 0.0010000000474974513f;

#line 1291
    }
    else
    {

#line 1291
        ssrHit_0 = false;

#line 1291
    }

#line 1291
    if(ssrHit_0)
    {

#line 1291
        ssrHit_0 = volDensity_0 <= 0.0f;

#line 1291
    }
    else
    {

#line 1291
        ssrHit_0 = false;

#line 1291
    }

#line 1291
    float3 indirectDiffuse_0;

#line 1291
    if(ssrHit_0)
    {
        float2 bnDiff_0 = stBlueNoise2_0(_S292, frameIdx_0, 0U);
        float3 wiDiff_0 = cosineHemisphere_0(bnDiff_0.x, bnDiff_0.y, n_12);

        thread float3 incomingDiff_0 = _S330;

        if(useSS_0)
        {

#line 1298
            bool _S332 = screenSpaceTrace_0(giOrigin_0, wiDiff_0, float(w_5), float(h_5), aspect_4, _S300, _S318, false, stBlueNoise2_0(_S292, frameIdx_0, 1U).x, &incomingDiff_0, &kernelContext_22);

#line 1298
            ssrHit_0 = _S332;

#line 1298
        }
        else
        {

#line 1298
            ssrHit_0 = false;

#line 1298
        }

#line 1304
        if(!ssrHit_0)
        {

#line 1304
            float3 _S333 = traceRtBounce_0(giOrigin_0, wiDiff_0, camOrg_8, _S318, useCache_0, false, seed_6 + 17U, &kernelContext_22);

            incomingDiff_0 = _S333;

#line 1304
        }



        incomingDiff_0 = clampFirefly_0(max(incomingDiff_0, _S330), _S319);



        if(useCache_0)
        {

#line 1312
            hashDeposit_0(p_4, n_12, camOrg_8, _S318, incomingDiff_0, &kernelContext_22);

#line 1312
        }

#line 1312
        indirectDiffuse_0 = diffBrdfWeight_1 * incomingDiff_0;

#line 1291
    }
    else
    {

#line 1291
        indirectDiffuse_0 = _S330;

#line 1291
    }

#line 1317
    float sssMat_0 = (&kernelContext_22)->materials_0[mi_3 + 24U];

    if(sssMat_0 > 0.0010000000474974513f)
    {

#line 1319
        ssrHit_0 = kD_0 > 0.0010000000474974513f;

#line 1319
    }
    else
    {

#line 1319
        ssrHit_0 = false;

#line 1319
    }

#line 1319
    if(ssrHit_0)
    {

#line 1319
        ssrHit_0 = giW_0 > 0.0010000000474974513f;

#line 1319
    }
    else
    {

#line 1319
        ssrHit_0 = false;

#line 1319
    }

#line 1319
    if(ssrHit_0)
    {

#line 1319
        ssrHit_0 = volDensity_0 <= 0.0f;

#line 1319
    }
    else
    {

#line 1319
        ssrHit_0 = false;

#line 1319
    }

#line 1319
    float3 hT_0;

#line 1319
    float3 addedSpec_0;

#line 1319
    float3 indirectDiffuse_1;

#line 1319
    float gtao_0;

#line 1319
    if(ssrHit_0)
    {

        float3 aSss_0 = clamp(albedo_1, _S331, float3(0.99900001287460327f) );

        float3 sssDiffLen_0 = float3((&kernelContext_22)->materials_0[mi_3 + 25U], (&kernelContext_22)->materials_0[mi_3 + 26U], (&kernelContext_22)->materials_0[mi_3 + 27U]) * rsqrt(max(float3(1.0f)  - (float3(1.0f)  - exp(aSss_0 * (float3(-5.094059944152832f)  + aSss_0 * (float3(2.6118800640106201f)  - aSss_0 * float3(4.3180499076843262f) )))), float3(0.014999999664723873f) )) * float3(1.1499999761581421f) ;
        float _S334 = max(sssDiffLen_0.x, max(sssDiffLen_0.y, sssDiffLen_0.z));
        if(_S334 > 9.9999997473787516e-05f)
        {
            uint targetInst_0 = _S295 - 1U;

#line 1328
            uint _S335 = recvMask_0(targetInst_0, &kernelContext_22);

            uint _S336 = (&kernelContext_22)->params_0[5U];

#line 1330
            uint li_1 = 0U;
            for(;;)
            {

#line 1331
                if(li_1 < _S336)
                {
                }
                else
                {

#line 1331
                    break;
                }
                uint o_6 = li_1 * 16U;
                uint kind_1 = (&kernelContext_22)->lights_0[o_6];
                if(kind_1 == 3U)
                {

#line 1335
                    ssrHit_0 = true;

#line 1335
                }
                else
                {

#line 1335
                    ssrHit_0 = ((&kernelContext_22)->lights_0[o_6 + 14U] & _S335) == 0U;

#line 1335
                }

#line 1335
                if(ssrHit_0)
                {

#line 1335
                    indirectDiffuse_1 = indirectDiffuse_0;
                    li_1 = li_1 + 1U;

#line 1336
                    indirectDiffuse_0 = indirectDiffuse_1;

#line 1331
                    continue;
                }

#line 1337
                float3 col_1 = float3((as_type<float>(((&kernelContext_22)->lights_0[o_6 + 1U]))), (as_type<float>(((&kernelContext_22)->lights_0[o_6 + 2U]))), (as_type<float>(((&kernelContext_22)->lights_0[o_6 + 3U])))) * float3((as_type<float>(((&kernelContext_22)->lights_0[o_6 + 4U])))) ;
                float3 vec_1 = float3((as_type<float>(((&kernelContext_22)->lights_0[o_6 + 5U]))), (as_type<float>(((&kernelContext_22)->lights_0[o_6 + 6U]))), (as_type<float>(((&kernelContext_22)->lights_0[o_6 + 7U]))));



                if(kind_1 == 1U)
                {

#line 1342
                    hT_0 = - normalize(vec_1);

#line 1342
                    gtao_0 = 1.00000001504746622e+30f;

#line 1342
                    addedSpec_0 = col_1;

#line 1342
                }
                else
                {

#line 1350
                    float3 toL_2 = vec_1 - p_4;
                    float d2_2 = dot(toL_2, toL_2);
                    float dist_3 = sqrt(d2_2);
                    float3 wi_3 = toL_2 / float3(max(dist_3, 9.9999997473787516e-06f)) ;
                    float3 liRad_2 = col_1 / float3(max(d2_2, 9.9999997473787516e-05f)) ;
                    if(kind_1 == 2U)
                    {

                        float att_1 = saturate(dot(float3((as_type<float>(((&kernelContext_22)->lights_0[o_6 + 8U]))), (as_type<float>(((&kernelContext_22)->lights_0[o_6 + 9U]))), (as_type<float>(((&kernelContext_22)->lights_0[o_6 + 10U])))), - wi_3) * (as_type<float>(((&kernelContext_22)->lights_0[o_6 + 11U]))) + (as_type<float>(((&kernelContext_22)->lights_0[o_6 + 12U]))));

#line 1358
                        hT_0 = liRad_2 * float3((att_1 * att_1)) ;

#line 1355
                    }
                    else
                    {

#line 1355
                        hT_0 = liRad_2;

#line 1355
                    }

#line 1341
                    float3 _S337 = hT_0;

#line 1341
                    hT_0 = wi_3;

#line 1341
                    gtao_0 = dist_3;

#line 1341
                    addedSpec_0 = _S337;
                }

#line 1362
                if((dot(n_12, hT_0)) < 0.05000000074505806f)
                {

                    thread RayDesc_0 sr_1;
                    (&sr_1)->Origin_0 = p_4 - n_12 * float3(0.0040000001899898052f) ;
                    (&sr_1)->Direction_0 = hT_0;
                    (&sr_1)->TMin_0 = 0.0f;
                    (&sr_1)->TMax_0 = _S334 * 3.0f;
                    thread raytracing::intersection_query<raytracing::triangle_data, raytracing::instancing> sq_0;
                    (&sq_0)->reset({ (sr_1.Origin_0), (sr_1.Direction_0), (sr_1.TMin_0), (sr_1.TMax_0) }, ((&kernelContext_22)->scene_0), (255U), _slang_ray_flags_to_intersection_params((1U)));
                    for(;;)
                    {

#line 1372
                        bool _S338 = ((&sq_0)->next());

#line 1372
                        if(_S338)
                        {
                        }
                        else
                        {

#line 1372
                            break;
                        }

#line 1372
                    }
                    uint _S339 = (_slang_committed_intersection_type_to_uint((&sq_0)->get_committed_intersection_type()));

#line 1373
                    bool _S340;

#line 1373
                    if(_S339 == 1U)
                    {

#line 1373
                        uint _S341 = ((&sq_0)->get_committed_instance_id());

#line 1373
                        _S340 = _S341 == targetInst_0;

#line 1373
                    }
                    else
                    {

#line 1373
                        _S340 = false;

#line 1373
                    }

#line 1373
                    if(_S340)
                    {
                        float thick_0 = ((&sq_0)->get_committed_distance());
                        if(thick_0 > 0.0040000001899898052f)
                        {
                            uint ei_0 = targetInst_0 * 16U;
                            uint _S342 = (&kernelContext_22)->instances_0[ei_0 + 1U];

#line 1379
                            uint _S343 = ((&sq_0)->get_committed_primitive_id());

#line 1379
                            uint etri_0 = _S342 + 3U * _S343;
                            uint evo_0 = (&kernelContext_22)->instances_0[ei_0];

#line 1380
                            InstXform_0 _S344 = loadInstXform_0(ei_0 + 4U, &kernelContext_22);

#line 1380
                            float3 _S345 = vertexPos_0((&kernelContext_22)->indices_0[etri_0] + evo_0, &kernelContext_22);

#line 1380
                            thread InstXform_0 _S346 = _S344;

#line 1380
                            float3 _S347 = xformPoint_0(&_S346, _S345);

#line 1380
                            float3 _S348 = vertexPos_0((&kernelContext_22)->indices_0[etri_0 + 1U] + evo_0, &kernelContext_22);

#line 1380
                            thread InstXform_0 _S349 = _S344;

#line 1380
                            float3 _S350 = xformPoint_0(&_S349, _S348);

#line 1380
                            float3 _S351 = vertexPos_0((&kernelContext_22)->indices_0[etri_0 + 2U] + evo_0, &kernelContext_22);

#line 1380
                            thread InstXform_0 _S352 = _S344;

#line 1380
                            float3 _S353 = xformPoint_0(&_S352, _S351);

#line 1385
                            float3 nExit_0 = normalize(cross(_S350 - _S347, _S353 - _S347));
                            if((dot(hT_0, nExit_0)) > 0.0f)
                            {

#line 1386
                                float _S354 = shadowTransmittanceGi_0((&sr_1)->Origin_0 + hT_0 * float3(thick_0)  + nExit_0 * float3(0.0030000000260770321f) , hT_0, gtao_0 * 0.99900001287460327f, &kernelContext_22);



                                if(_S354 > 0.0f)
                                {

#line 1390
                                    indirectDiffuse_1 = indirectDiffuse_0 + diffBrdfWeight_0 / float3(3.1415927410125732f)  * float3(sssMat_0)  * exp(float3(- thick_0)  / max(sssDiffLen_0, _S331)) * float3(_S354)  * float3((0.30000001192092896f + 0.69999998807907104f * saturate(dot(nExit_0, hT_0))))  * addedSpec_0;

#line 1390
                                }
                                else
                                {

#line 1390
                                    indirectDiffuse_1 = indirectDiffuse_0;

#line 1390
                                }

#line 1386
                            }
                            else
                            {

#line 1386
                                indirectDiffuse_1 = indirectDiffuse_0;

#line 1386
                            }

#line 1376
                        }
                        else
                        {

#line 1376
                            indirectDiffuse_1 = indirectDiffuse_0;

#line 1376
                        }

#line 1373
                    }
                    else
                    {

#line 1373
                        indirectDiffuse_1 = indirectDiffuse_0;

#line 1373
                    }

#line 1362
                }
                else
                {

#line 1362
                    indirectDiffuse_1 = indirectDiffuse_0;

#line 1362
                }

#line 1331
                li_1 = li_1 + 1U;

#line 1331
                indirectDiffuse_0 = indirectDiffuse_1;

#line 1331
            }

#line 1331
            indirectDiffuse_1 = indirectDiffuse_0;

#line 1326
        }
        else
        {

#line 1326
            indirectDiffuse_1 = indirectDiffuse_0;

#line 1326
        }

#line 1319
    }
    else
    {

#line 1319
        indirectDiffuse_1 = indirectDiffuse_0;

#line 1319
    }

#line 1403
    float effAoStrength_0 = aoStrength_1 * (1.0f - 0.55000001192092896f * clamp(sssMat_0, 0.0f, 1.0f));
    if(useAo_0)
    {

#line 1404
        ssrHit_0 = effAoStrength_0 > 0.0010000000474974513f;

#line 1404
    }
    else
    {

#line 1404
        ssrHit_0 = false;

#line 1404
    }

#line 1404
    if(ssrHit_0)
    {

#line 1404
        ssrHit_0 = giW_0 > 0.0010000000474974513f;

#line 1404
    }
    else
    {

#line 1404
        ssrHit_0 = false;

#line 1404
    }

#line 1404
    if(ssrHit_0)
    {

#line 1404
        ssrHit_0 = volDensity_0 <= 0.0f;

#line 1404
    }
    else
    {

#line 1404
        ssrHit_0 = false;

#line 1404
    }

#line 1404
    if(ssrHit_0)
    {

#line 1404
        ssrHit_0 = transmission_0 < 0.5f;

#line 1404
    }
    else
    {

#line 1404
        ssrHit_0 = false;

#line 1404
    }
    if(ssrHit_0)
    {

#line 1405
        float _S355 = evalGtao_0(_S292, p_4, n_12, depth_1, w_5, h_5, aspect_4, _S300, camOrg_8, _S321, effAoStrength_0, seed_6, &kernelContext_22);

#line 1405
        gtao_0 = _S355;

#line 1405
    }
    else
    {

#line 1405
        gtao_0 = 1.0f;

#line 1405
    }

    bool _S356 = gtao_0 < 0.99900001287460327f;

#line 1407
    if(_S356)
    {

#line 1407
        indirectDiffuse_1 = indirectDiffuse_1 * gtaoMultiBounce_0(gtao_0, albedo_1);

#line 1407
    }

#line 1407
    float3 _S357 = float3(giW_0) ;



    float3 finalInd_0 = _S316.xyz + _S357 * indirectDiffuse_1;
    (&kernelContext_22)->texIndirectOut_0.write(float4(finalInd_0, 0.0f),_S292);

#line 1412
    float effRough_0;



    if(coat_0 > 0.34999999403953552f)
    {

#line 1416
        effRough_0 = min(rough_0, coatRough_0);

#line 1416
    }
    else
    {

#line 1416
        effRough_0 = rough_0;

#line 1416
    }
    float _S358 = max(effRough_0 * effRough_0, 0.0010000000474974513f);

#line 1417
    float specMaxRad_0;
    if(_S319 > 0.0f)
    {

#line 1418
        specMaxRad_0 = _S319 * 4.0f;

#line 1418
    }
    else
    {

#line 1418
        specMaxRad_0 = 0.0f;

#line 1418
    }
    if(willTraceSpec_0)
    {
        float2 bnSpec_0 = stBlueNoise2_0(_S292, frameIdx_0, 2U);

        if(effRough_0 < 0.02500000037252903f)
        {

#line 1423
            hT_0 = n_12;

#line 1423
        }
        else
        {

#line 1423
            hT_0 = sampleVndfWorld_0(wo_1, n_12, _S358, bnSpec_0.x, bnSpec_0.y);

#line 1423
        }

        float3 wiSpec_0 = normalize(reflect(- wo_1, hT_0));
        float wiN_0 = dot(wiSpec_0, n_12);
        if(wiN_0 > 0.0f)
        {
            thread float3 specRad_0 = _S330;

            if(useSS_0)
            {

#line 1431
                useSS_0 = transmission_0 < 0.05000000074505806f;

#line 1431
            }
            else
            {

#line 1431
                useSS_0 = false;

#line 1431
            }

#line 1431
            if(useSS_0)
            {

#line 1431
                bool _S359 = screenSpaceTrace_0(giOrigin_0, wiSpec_0, float(w_5), float(h_5), aspect_4, _S300, _S318, true, stBlueNoise2_0(_S292, frameIdx_0, 3U).x, &specRad_0, &kernelContext_22);

#line 1431
                ssrHit_0 = _S359;

#line 1431
            }
            else
            {

#line 1431
                ssrHit_0 = false;

#line 1431
            }

#line 1437
            if(!ssrHit_0)
            {

#line 1437
                float3 _S360 = traceSpecularChain_0(giOrigin_0, wiSpec_0, float3(1.0f) , camOrg_8, _S318, useCache_0, seed_6 + 89U, &kernelContext_22);

                specRad_0 = _S360;

#line 1437
            }

#line 1442
            specRad_0 = clampFirefly_0(max(specRad_0, _S330), specMaxRad_0);
            float _S361 = max(dot(wo_1, hT_0), 9.9999997473787516e-05f);

#line 1443
            float gBase_0;
            if(rough_0 < 0.02500000037252903f)
            {

#line 1444
                gBase_0 = 1.0f;

#line 1444
            }
            else
            {

#line 1444
                gBase_0 = G1_0(wiN_0, _S324);

#line 1444
            }

#line 1444
            float gCoat_0;
            if(coatRough_0 < 0.02500000037252903f)
            {

#line 1445
                gCoat_0 = 1.0f;

#line 1445
            }
            else
            {

#line 1445
                gCoat_0 = G1_0(wiN_0, _S325);

#line 1445
            }
            if(multiscatter_0)
            {

#line 1446
                useSS_0 = metallic_0 > 0.0f;

#line 1446
            }
            else
            {

#line 1446
                useSS_0 = false;

#line 1446
            }

#line 1446
            if(useSS_0)
            {

#line 1446
                useSS_0 = rough_0 >= 0.02500000037252903f;

#line 1446
            }
            else
            {

#line 1446
                useSS_0 = false;

#line 1446
            }
            if(useSS_0)
            {

#line 1447
                float _S362 = ggxAlbedo_0(_S323, _S324, &kernelContext_22);

#line 1447
                addedSpec_0 = float3(1.0f)  + albedo_1 * float3((1.0f / max(_S362, 0.05000000074505806f) - 1.0f)) ;

#line 1447
            }
            else
            {

#line 1447
                addedSpec_0 = float3(1.0f) ;

#line 1447
            }

#line 1453
            float3 F_0 = mix(float3(fresnelDielectric_0(_S361, _S315)) , schlick_0(albedo_1, _S361) * addedSpec_0, float3(metallic_0) ) * float3(gBase_0)  * float3(_S329)  + float3((coat_0 * fresnelDielectric_0(_S361, 1.5f) * gCoat_0)) ;

#line 1453
            float specAo_0;


            if(_S356)
            {

#line 1456
                specAo_0 = mix(1.0f, saturate(pow(_S323 + gtao_0, exp2(-16.0f * effRough_0 - 1.0f)) - 1.0f + gtao_0), clamp(aoStrength_1 * 0.64999997615814209f, 0.0f, 1.0f));

#line 1456
            }
            else
            {

#line 1456
                specAo_0 = 1.0f;

#line 1456
            }

#line 1456
            addedSpec_0 = F_0 * specRad_0 * float3(specAo_0) ;

#line 1427
        }
        else
        {

#line 1427
            addedSpec_0 = _S330;

#line 1427
        }

#line 1419
    }
    else
    {

#line 1419
        addedSpec_0 = _S330;

#line 1419
    }

#line 1463
    if(transmission_0 > 0.0010000000474974513f)
    {

#line 1463
        useSS_0 = metallic_0 < 0.99900001287460327f;

#line 1463
    }
    else
    {

#line 1463
        useSS_0 = false;

#line 1463
    }

#line 1463
    if(useSS_0)
    {
        float2 bnTr_0 = stBlueNoise2_0(_S292, frameIdx_0, 4U);

        if(rough_0 > 0.019999999552965164f)
        {

#line 1467
            hT_0 = sampleVndfWorld_0(wo_1, n_12, _S324, bnTr_0.x, bnTr_0.y);

#line 1467
        }
        else
        {

#line 1467
            hT_0 = n_12;

#line 1467
        }

        if((dot(wo_1, hT_0)) <= 0.0f)
        {

#line 1469
            hT_0 = n_12;

#line 1469
        }

        float _S363 = max(dot(wo_1, hT_0), 9.9999997473787516e-05f);
        float fEntry_0 = fresnelDielectric_0(_S363, _S315);
        float r_5 = 1.0f / _S315;
        float _S364 = r_5 * r_5;

#line 1474
        float k_3 = 1.0f - _S364 * (1.0f - _S363 * _S363);
        if(k_3 > 0.0f)
        {
            float3 _S365 = - wo_1 * float3(r_5) ;

#line 1477
            float3 wiTrans_0 = normalize(_S365 + float3((r_5 * _S363 - sqrt(k_3)))  * hT_0);

#line 1477
            float3 wiTrans_1;
            if((dot(wiTrans_0, n_12)) >= 0.0f)
            {

#line 1478
                wiTrans_1 = normalize(_S365 + float3((r_5 * _S323 - sqrt(max(1.0f - _S364 * (1.0f - _S323 * _S323), 0.0f))))  * n_12);

#line 1478
            }
            else
            {

#line 1478
                wiTrans_1 = wiTrans_0;

#line 1478
            }

#line 1478
            float3 _S366 = traceSpecularChain_0(p_4 - n_12 * float3(max(_S318 * 0.019999999552965164f, 0.0020000000949949026f)) , wiTrans_1, albedo_1 * float3(_S328)  * float3(transmission_0)  * float3((1.0f - fEntry_0))  * float3(_S364) , camOrg_8, _S318, useCache_0, seed_6 + 193U, &kernelContext_22);

#line 1478
            addedSpec_0 = addedSpec_0 + clampFirefly_0(max(_S366, _S330), specMaxRad_0);

#line 1475
        }

#line 1463
    }

#line 1492
    float3 finalSpecAdd_0 = _S357 * addedSpec_0;
    if(any(finalSpecAdd_0 > _S330))
    {

#line 1493
        useSS_0 = true;

#line 1493
    }
    else
    {

#line 1493
        useSS_0 = _S313 != 0.0f;

#line 1493
    }

#line 1493
    if(useSS_0)
    {
        (&kernelContext_22)->texSpecOut_0.write(float4(_S310.xyz + finalSpecAdd_0, 0.0f),_S292);

#line 1493
    }

#line 1499
    if((&kernelContext_22)->params_0[47U] == 0U)
    {
        uint _S367 = 3U * pixel_0;

#line 1501
        float device* _S368 = (&kernelContext_22)->beautyOut_0+_S367;

#line 1501
        float _S369 = finalSpecAdd_0.x;

#line 1501
        *_S368 = *_S368 + (giW_0 * indirectDiffuse_1.x + _S369);
        float device* _S370 = (&kernelContext_22)->beautyOut_0+(_S367 + 1U);

#line 1502
        float _S371 = finalSpecAdd_0.y;

#line 1502
        *_S370 = *_S370 + (giW_0 * indirectDiffuse_1.y + _S371);
        float device* _S372 = (&kernelContext_22)->beautyOut_0+(_S367 + 2U);

#line 1503
        float _S373 = finalSpecAdd_0.z;

#line 1503
        *_S372 = *_S372 + (giW_0 * indirectDiffuse_1.z + _S373);
        if((&kernelContext_22)->params_0[12U] != 0U)
        {
            uint lo_1 = 65U * pixel_0;
            *((&kernelContext_22)->lightingOut_0+(lo_1 + 3U)) = finalInd_0.x;
            *((&kernelContext_22)->lightingOut_0+(lo_1 + 4U)) = finalInd_0.y;
            *((&kernelContext_22)->lightingOut_0+(lo_1 + 5U)) = finalInd_0.z;
            float device* _S374 = (&kernelContext_22)->lightingOut_0+(lo_1 + 6U);

#line 1510
            *_S374 = *_S374 + _S369;
            float device* _S375 = (&kernelContext_22)->lightingOut_0+(lo_1 + 7U);

#line 1511
            *_S375 = *_S375 + _S371;
            float device* _S376 = (&kernelContext_22)->lightingOut_0+(lo_1 + 8U);

#line 1512
            *_S376 = *_S376 + _S373;

#line 1504
        }

#line 1499
    }

#line 1515
    return;
}

