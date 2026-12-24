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
            

#line 1163 "shaders/aerion/gi_trace.slang"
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
float3 pixelRay_0(float2 px_0, uint w_0, uint h_0, float t_0, float aspect_0, bool isOrtho_0, float3 thread* org_0, float3 thread* camDir_0, KernelContext_0 thread* kernelContext_1)
{
    float _S1 = 2.0f * px_0.x / float(w_0) - 1.0f;

#line 286
    float _S2 = pf_0(17U, kernelContext_1);

#line 286
    float u_0 = (_S1 + _S2) * aspect_0 * t_0;
    float _S3 = 1.0f - 2.0f * px_0.y / float(h_0);

#line 287
    float _S4 = pf_0(18U, kernelContext_1);

#line 287
    float v_0 = (_S3 + _S4) * t_0;

#line 287
    float3 _S5;
    if(isOrtho_0)
    {

#line 288
        _S5 = float3(0.0f, 0.0f, -1.0f);

#line 288
    }
    else
    {

#line 288
        _S5 = normalize(float3(u_0, v_0, -1.0f));

#line 288
    }

#line 288
    *camDir_0 = _S5;
    if(isOrtho_0)
    {

#line 289
        _S5 = float3(u_0, v_0, 0.0f);

#line 289
    }
    else
    {

#line 289
        _S5 = float3(0.0f) ;

#line 289
    }
    thread float3 worldDir_0;

#line 290
    uint r_0 = 0U;
    for(;;)
    {

#line 291
        if(r_0 < 3U)
        {
        }
        else
        {

#line 291
            break;
        }
        uint o_0 = 21U + 4U * r_0;

#line 293
        uint _S6 = r_0;

#line 293
        float _S7 = pf_0(o_0, kernelContext_1);
        float _S8 = _S7 * (*camDir_0).x;

#line 294
        uint _S9 = o_0 + 1U;

#line 294
        float _S10 = pf_0(_S9, kernelContext_1);

#line 294
        float _S11 = _S8 + _S10 * (*camDir_0).y;

#line 294
        uint _S12 = o_0 + 2U;

#line 294
        float _S13 = pf_0(_S12, kernelContext_1);

#line 294
        worldDir_0[_S6] = _S11 + _S13 * (*camDir_0).z;

#line 294
        uint _S14 = r_0;

#line 294
        float _S15 = pf_0(o_0, kernelContext_1);
        float _S16 = _S15 * _S5.x;

#line 295
        float _S17 = pf_0(_S9, kernelContext_1);

#line 295
        float _S18 = _S16 + _S17 * _S5.y;

#line 295
        float _S19 = pf_0(_S12, kernelContext_1);

#line 295
        float _S20 = _S18 + _S19 * _S5.z;

#line 295
        float _S21 = pf_0(o_0 + 3U, kernelContext_1);

#line 295
        (*org_0)[_S14] = _S20 + _S21;

#line 291
        r_0 = r_0 + 1U;

#line 291
    }

#line 297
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
    float _S22 = eta_0 * cost_0;

#line 272
    float rs_0 = (cosi_0 - _S22) / (cosi_0 + _S22);
    float _S23 = eta_0 * cosi_0;

#line 273
    float rp_0 = (_S23 - cost_0) / (_S23 + cost_0);
    return 0.5f * (rs_0 * rs_0 + rp_0 * rp_0);
}


#line 81
float albedoAt_0(uint i_1, KernelContext_0 thread* kernelContext_2)
{

#line 81
    return (as_type<float>((kernelContext_2->lights_0[kernelContext_2->params_0[5U] * 20U + i_1])));
}

float ggxAlbedo_0(float cosO_0, float alpha_0, KernelContext_0 thread* kernelContext_3)
{
    float x_1 = clamp(cosO_0, 0.0f, 1.0f) * 31.0f;
    float y_0 = clamp(sqrt(alpha_0), 0.0f, 1.0f) * 31.0f;
    uint _S24 = min(uint(x_1), 30U);
    uint _S25 = min(uint(y_0), 30U);
    float fx_0 = x_1 - float(_S24);
    float fy_0 = y_0 - float(_S25);
    uint o_1 = _S25 * 32U + _S24;

#line 92
    float _S26 = albedoAt_0(o_1, kernelContext_3);

#line 92
    float _S27 = albedoAt_0(o_1 + 1U, kernelContext_3);
    float a_0 = mix(_S26, _S27, fx_0);
    uint _S28 = o_1 + 32U;

#line 94
    float _S29 = albedoAt_0(_S28, kernelContext_3);

#line 94
    float _S30 = albedoAt_0(_S28 + 1U, kernelContext_3);
    return mix(a_0, mix(_S29, _S30, fx_0), fy_0);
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
    float _S31 = float(dim_0);

    float n_0 = float((frame_0 + dim_0 * 13U) & 4095U);
    return float2(fract(ignNoise_0(fp_0 + float2(_S31 * 17.0f, _S31 * 31.0f)) + n_0 * 0.75487768650054932f), fract(ignNoise_0(fp_0 + float2(_S31 * 43.0f + 11.0f, _S31 * 23.0f + 7.0f)) + n_0 * 0.56984031200408936f));
}


#line 224
void basis_0(float3 n_1, float3 thread* t_1, float3 thread* b_0)
{
    float _S32 = n_1.z;

#line 226
    float s_0;

#line 226
    if(_S32 >= 0.0f)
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
    float a_1 = -1.0f / (s_0 + _S32);
    float _S33 = n_1.x;

#line 228
    float _S34 = n_1.y;

#line 228
    float k_0 = _S33 * _S34 * a_1;
    *t_1 = float3(1.0f + s_0 * _S33 * _S33 * a_1, s_0 * k_0, - s_0 * _S33);
    *b_0 = float3(k_0, s_0 + _S34 * _S34 * a_1, - _S34);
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


#line 301
bool projectCurScreen_0(float3 pWorld_0, float w_1, float h_1, float aspect_1, float tanHalf_0, float2 thread* px_2, float thread* linZ_0, KernelContext_0 thread* kernelContext_4)
{
    bool isOrtho_1 = (kernelContext_4->params_0[58U] & 1U) != 0U;
    thread float3 pc_0;

#line 304
    uint r_2 = 0U;
    for(;;)
    {

#line 305
        if(r_2 < 3U)
        {
        }
        else
        {

#line 305
            break;
        }
        uint o_2 = 33U + 4U * r_2;

#line 307
        uint _S35 = r_2;

#line 307
        float _S36 = pf_0(o_2, kernelContext_4);
        float _S37 = _S36 * pWorld_0.x;

#line 308
        float _S38 = pf_0(o_2 + 1U, kernelContext_4);

#line 308
        float _S39 = _S37 + _S38 * pWorld_0.y;

#line 308
        float _S40 = pf_0(o_2 + 2U, kernelContext_4);

#line 308
        float _S41 = _S39 + _S40 * pWorld_0.z;

#line 308
        float _S42 = pf_0(o_2 + 3U, kernelContext_4);

#line 308
        pc_0[_S35] = _S41 + _S42;

#line 305
        r_2 = r_2 + 1U;

#line 305
    }

#line 310
    float _S43 = - pc_0.z;

#line 310
    *linZ_0 = _S43;
    if(_S43 <= 9.9999997473787516e-05f)
    {
        *px_2 = float2(-1.0f) ;
        return false;
    }

#line 314
    float u_1;

    if(isOrtho_1)
    {

#line 316
        u_1 = pc_0.x;

#line 316
    }
    else
    {

#line 316
        u_1 = pc_0.x / *linZ_0;

#line 316
    }

#line 316
    float v_1;
    if(isOrtho_1)
    {

#line 317
        v_1 = pc_0.y;

#line 317
    }
    else
    {

#line 317
        v_1 = pc_0.y / *linZ_0;

#line 317
    }
    float _S44 = u_1 / (aspect_1 * tanHalf_0);

#line 318
    float _S45 = pf_0(17U, kernelContext_4);

#line 318
    float ndcX_0 = _S44 - _S45;
    float _S46 = v_1 / tanHalf_0;

#line 319
    float _S47 = pf_0(18U, kernelContext_4);
    float _S48 = 0.5f * (ndcX_0 + 1.0f) * w_1;

#line 320
    *px_2 = float2(_S48, 0.5f * (1.0f - (_S46 - _S47)) * h_1);

#line 320
    bool _S49;
    if(_S48 >= 0.0f)
    {

#line 321
        _S49 = ((*px_2).x) < w_1;

#line 321
    }
    else
    {

#line 321
        _S49 = false;

#line 321
    }

#line 321
    if(_S49)
    {

#line 321
        _S49 = ((*px_2).y) >= 0.0f;

#line 321
    }
    else
    {

#line 321
        _S49 = false;

#line 321
    }

#line 321
    if(_S49)
    {

#line 321
        _S49 = ((*px_2).y) < h_1;

#line 321
    }
    else
    {

#line 321
        _S49 = false;

#line 321
    }

#line 321
    return _S49;
}


#line 482
bool screenSpaceTrace_0(float3 origin_0, float3 dir_0, float w_2, float h_2, float aspect_2, float tanHalf_1, float baseCell_0, bool includeEmissiveAndSpec_0, float jitter_0, float3 thread* outRad_0, KernelContext_0 thread* kernelContext_5)
{

#line 494
    *outRad_0 = float3(0.0f) ;

    float _S50 = max(baseCell_0 * 0.34999999403953552f, 0.019999999552965164f) * (0.5f + jitter_0);

    int _S51 = int(w_2);
    int _S52 = int(h_2);

#line 499
    float tPrev_0 = 0.0f;

#line 499
    uint s_1 = 0U;

#line 499
    float t_3 = _S50;
    for(;;)
    {

#line 500
        if(s_1 < 8U)
        {
        }
        else
        {

#line 500
            break;
        }

        thread float2 sp_0;
        thread float rayZ_0;

#line 504
        bool _S53 = projectCurScreen_0(origin_0 + dir_0 * float3(t_3) , w_2, h_2, aspect_2, tanHalf_1, &sp_0, &rayZ_0, kernelContext_5);
        if(!_S53)
        {

#line 506
            return false;
        }

#line 507
        int2 ip_0 = int2(int(sp_0.x), int(sp_0.y));
        int3 _S54 = int3(ip_0, int(0));
        if((((kernelContext_5->curIds_0).read(vec<uint,2>(((_S54)).xy), uint(((_S54)).z)).xy).x) != 0U)
        {
            float4 hG_0 = ((kernelContext_5->curGuide_0).read(vec<uint,2>(((_S54)).xy), uint(((_S54)).z)));

            float dz_0 = rayZ_0 - hG_0.w;
            float _S55 = max(t_3 * 0.34999999403953552f, baseCell_0 * 0.75f);

#line 514
            bool _S56;
            if(dz_0 > 0.0099999997764825821f)
            {

#line 515
                _S56 = dz_0 < _S55;

#line 515
            }
            else
            {

#line 515
                _S56 = false;

#line 515
            }

#line 515
            bool _S57;

#line 515
            if(_S56)
            {

#line 515
                _S57 = (dot(hG_0.xyz, dir_0)) < 0.15000000596046448f;

#line 515
            }
            else
            {

#line 515
                _S57 = false;

#line 515
            }

#line 515
            if(_S57)
            {

#line 515
                float lo_0 = tPrev_0;

#line 515
                float hi_0 = t_3;

#line 515
                int2 bestIp_0 = ip_0;

#line 515
                uint r_3 = 0U;

#line 521
                for(;;)
                {

#line 521
                    if(r_3 < 2U)
                    {
                    }
                    else
                    {

#line 521
                        break;
                    }
                    float mid_0 = 0.5f * (lo_0 + hi_0);
                    thread float2 msp_0;
                    thread float mZ_0;

#line 525
                    bool _S58 = projectCurScreen_0(origin_0 + dir_0 * float3(mid_0) , w_2, h_2, aspect_2, tanHalf_1, &msp_0, &mZ_0, kernelContext_5);
                    if(_S58)
                    {
                        int2 mip_0 = int2(int(msp_0.x), int(msp_0.y));
                        int3 _S59 = int3(mip_0, int(0));
                        if((((kernelContext_5->curIds_0).read(vec<uint,2>(((_S59)).xy), uint(((_S59)).z)).xy).x) != 0U)
                        {

                            if((mZ_0 - ((kernelContext_5->curGuide_0).read(vec<uint,2>(((_S59)).xy), uint(((_S59)).z))).w) > 0.004999999888241291f)
                            {

#line 533
                                hi_0 = mid_0;

#line 533
                                bestIp_0 = mip_0;



                                r_3 = r_3 + 1U;

#line 521
                                continue;
                            }

#line 530
                        }

#line 526
                    }

#line 526
                    lo_0 = mid_0;

#line 521
                    r_3 = r_3 + 1U;

#line 521
                }

#line 545
                int _S60 = bestIp_0.y;

#line 545
                int _S61 = bestIp_0.x;

#line 545
                uint hitPx_0 = uint(_S60) * uint(_S51) + uint(_S61);

#line 545
                float2 mv_0;

                if(kernelContext_5->params_0[3U] != 0U)
                {

#line 547
                    uint _S62 = 2U * hitPx_0;

#line 547
                    mv_0 = float2(kernelContext_5->curMotion_0[_S62], kernelContext_5->curMotion_0[_S62 + 1U]);

#line 547
                }
                else
                {

#line 547
                    mv_0 = float2(0.0f) ;

#line 547
                }

#line 552
                int3 _S63 = int3(bestIp_0, int(0));

#line 552
                int3 _S64 = int3(int2(clamp(int(round(float(_S61) + mv_0.x)), int(0), _S51 - int(1)), clamp(int(round(float(_S60) + mv_0.y)), int(0), _S52 - int(1))), int(0));

#line 552
                float3 rad_0 = ((kernelContext_5->prevDirect_0).read(vec<uint,2>(((_S63)).xy), uint(((_S63)).z))).xyz + ((kernelContext_5->prevIndirect_0).read(vec<uint,2>(((_S64)).xy), uint(((_S64)).z))).xyz;

#line 552
                float3 rad_1;
                if(includeEmissiveAndSpec_0)
                {

#line 553
                    rad_1 = rad_0 + (((kernelContext_5->prevSpec_0).read(vec<uint,2>(((_S64)).xy), uint(((_S64)).z))).xyz + ((kernelContext_5->prevEmissive_0).read(vec<uint,2>(((_S63)).xy), uint(((_S63)).z))).xyz);

#line 553
                }
                else
                {

#line 553
                    rad_1 = rad_0;

#line 553
                }

                *outRad_0 = rad_1;
                return true;
            }

#line 509
        }

#line 560
        float t_4 = t_3 * 1.5499999523162842f;

#line 500
        uint _S65 = s_1 + 1U;

#line 500
        tPrev_0 = t_3;

#line 500
        t_3 = t_4;

#line 500
        s_1 = _S65;

#line 500
    }

#line 562
    return false;
}


#line 415
float opacityAtGi_0(uint instIdx_0, uint prim_0, float2 bary_0, KernelContext_0 thread* kernelContext_6)
{
    uint inst_0 = instIdx_0 * 16U;
    uint mi_0 = kernelContext_6->instances_0[inst_0 + 2U] * 44U;
    float op_0 = kernelContext_6->materials_0[mi_0 + 22U];
    uint tex_0 = uint(kernelContext_6->materials_0[mi_0 + 23U]);

#line 420
    bool _S66;
    if(tex_0 > 0U)
    {

#line 421
        _S66 = op_0 > 0.0f;

#line 421
    }
    else
    {

#line 421
        _S66 = false;

#line 421
    }

#line 421
    float op_1;

#line 421
    if(_S66)
    {
        uint tri_0 = kernelContext_6->instances_0[inst_0 + 1U] + 3U * prim_0;
        uint vo_0 = kernelContext_6->instances_0[inst_0];



        uint _S67 = 8U * (kernelContext_6->indices_0[tri_0] + vo_0);

#line 428
        float2 uv0_0 = float2(kernelContext_6->uvs_0[_S67], kernelContext_6->uvs_0[_S67 + 1U]);
        uint _S68 = 8U * (kernelContext_6->indices_0[tri_0 + 1U] + vo_0);
        uint _S69 = 8U * (kernelContext_6->indices_0[tri_0 + 2U] + vo_0);
        float2 uv_0 = uv0_0 + float2(bary_0.x)  * (float2(kernelContext_6->uvs_0[_S68], kernelContext_6->uvs_0[_S68 + 1U]) - uv0_0) + float2(bary_0.y)  * (float2(kernelContext_6->uvs_0[_S69], kernelContext_6->uvs_0[_S69 + 1U]) - uv0_0);

#line 431
        op_1 = op_0 * (((&kernelContext_6->texHeap_0->textures_0)->data_0[tex_0 - 1U]).sample((kernelContext_6->texHeap_0->linearSampler_0), (uv_0), level((1.0f)))).x;

#line 421
    }
    else
    {

#line 421
        op_1 = op_0;

#line 421
    }

#line 436
    return clamp(op_1, 0.0f, 1.0f);
}


#line 69
uint pcgHash_0(uint v_2)
{
    uint state_0 = v_2 * 747796405U + 2891336453U;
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
    uint _S70 = h_3 - 1U;

#line 156
    float fy_1 = clamp(acos(clamp(d_0.y, -1.0f, 1.0f)) / 3.1415927410125732f * float(h_3) - 0.5f, 0.0f, float(_S70));

    int _S71 = int(w_3);

#line 158
    int _S72 = int(floor(fx_1)) % _S71;

#line 158
    int _S73 = (_S72 + _S71) % _S71;

#line 158
    uint x0_0 = uint(_S73);
    uint x1_0 = (x0_0 + 1U) % w_3;
    uint _S74 = min(uint(floor(fy_1)), _S70);
    uint _S75 = min(_S74 + 1U, _S70);
    float tx_0 = fract(fx_1);
    float ty_0 = fy_1 - float(_S74);

#line 163
    float3 _S76 = envTexel_0(x0_0, _S74, kernelContext_8);

#line 163
    float3 _S77 = envTexel_0(x1_0, _S74, kernelContext_8);
    float3 _S78 = float3(tx_0) ;

#line 164
    float3 c0_0 = mix(_S76, _S77, _S78);

#line 164
    float3 _S79 = envTexel_0(x0_0, _S75, kernelContext_8);

#line 164
    float3 _S80 = envTexel_0(x1_0, _S75, kernelContext_8);

    return mix(c0_0, mix(_S79, _S80, _S78), float3(ty_0) );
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
float3 vertexPos_0(uint v_3, KernelContext_0 thread* kernelContext_10)
{

#line 66
    uint _S81 = 3U * v_3;

#line 66
    return float3(kernelContext_10->positions_0[_S81], kernelContext_10->positions_0[_S81 + 1U], kernelContext_10->positions_0[_S81 + 2U]);
}


#line 200
float3 xformPoint_0(const InstXform_0 thread* xf_1, float3 p_1)
{
    return float3(dot(xf_1->r0_0.xyz, p_1) + xf_1->r0_0.w, dot(xf_1->r1_0.xyz, p_1) + xf_1->r1_0.w, dot(xf_1->r2_0.xyz, p_1) + xf_1->r2_0.w);
}


#line 67
float3 vertexNormal_0(uint v_4, KernelContext_0 thread* kernelContext_11)
{

#line 67
    uint _S82 = 3U * v_4;

#line 67
    return float3(kernelContext_11->vnormals_0[_S82], kernelContext_11->vnormals_0[_S82 + 1U], kernelContext_11->vnormals_0[_S82 + 2U]);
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
    float3 _S83 = xf_2->r1_0.xyz;

#line 210
    float3 _S84 = xf_2->r2_0.xyz;

#line 210
    float3 c0_2 = cross(_S83, _S84);
    float3 _S85 = xf_2->r0_0.xyz;

#line 211
    float s_2;

#line 211
    if((dot(_S85, c0_2)) < 0.0f)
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
    (&nx_0)->c1_0 = float3(s_2)  * cross(_S84, _S85);
    (&nx_0)->c2_0 = float3(s_2)  * cross(_S85, _S83);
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
    float3 _S86 = n_4 * float3(rsqrt(l_0)) ;
    return float3(- min(dot(d_1, _S86), 0.0f))  * _S86;
}

float3 shadingPointOffset_0(float3 p_2, float3 p0_0, float3 p1_0, float3 p2_0, float3 n0_0, float3 n1_0, float3 n2_0, float b1_0, float b2_0, float3 ng_0)
{

#line 20
    float3 _S87 = float3((1.0f - b1_0 - b2_0)) ;

#line 20
    float3 _S88 = float3(b1_0) ;

#line 20
    float3 _S89 = float3(b2_0) ;

#line 20
    float s_3;



    if((dot(_S87 * n0_0 + _S88 * n1_0 + _S89 * n2_0, ng_0)) < 0.0f)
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
    return p_2 + _S87 * terminatorLift_0(p_2 - p0_0, float3(s_3)  * n0_0) + _S88 * terminatorLift_0(p_2 - p1_0, float3(s_3)  * n1_0) + _S89 * terminatorLift_0(p_2 - p2_0, float3(s_3)  * n2_0);
}


#line 344 "shaders/aerion/gi_trace.slang"
float hashCellSize_0(float3 pos_0, float3 camOrg_0, float baseCell_1)
{



    return max(baseCell_1 * exp2(float(uint(clamp(floor(log2(max(length(pos_0 - camOrg_0) / max(baseCell_1 * 16.0f, 0.5f), 1.0f))), 0.0f, 6.0f)))), 0.0010000000474974513f);
}


#line 325
uint hashCell_0(float3 pos_1, float3 n_5, float3 camOrg_1, float baseCell_2, uint thread* sig_0)
{


    uint lod_0 = uint(clamp(floor(log2(max(length(pos_1 - camOrg_1) / max(baseCell_2 * 16.0f, 0.5f), 1.0f))), 0.0f, 6.0f));

    int3 _S90 = int3(floor(pos_1 / float3(max(baseCell_2 * exp2(float(lod_0)), 0.0010000000474974513f)) ));
    float3 an_0 = abs(n_5);
    float _S91 = an_0.x;

#line 333
    float _S92 = an_0.y;

#line 333
    bool _S93;

#line 333
    if(_S91 >= _S92)
    {

#line 333
        _S93 = _S91 >= (an_0.z);

#line 333
    }
    else
    {

#line 333
        _S93 = false;

#line 333
    }

#line 333
    uint nq_0;

#line 333
    if(_S93)
    {

#line 333
        if((n_5.x) >= 0.0f)
        {

#line 333
            nq_0 = 0U;

#line 333
        }
        else
        {

#line 333
            nq_0 = 1U;

#line 333
        }

#line 333
    }
    else
    {

#line 334
        if(_S92 >= (an_0.z))
        {

#line 334
            if((n_5.y) >= 0.0f)
            {

#line 334
                nq_0 = 2U;

#line 334
            }
            else
            {

#line 334
                nq_0 = 3U;

#line 334
            }

#line 334
        }
        else
        {

#line 335
            if((n_5.z) >= 0.0f)
            {

#line 335
                nq_0 = 4U;

#line 335
            }
            else
            {

#line 335
                nq_0 = 5U;

#line 335
            }

#line 334
        }

#line 333
    }


    uint _S94 = (as_type<uint>((_S90.x)));

#line 336
    uint _S95 = (as_type<uint>((_S90.y)));

#line 336
    uint _S96 = (as_type<uint>((_S90.z)));

#line 336
    uint h1_0 = pcgHash_0(((((_S94 * 73856093U) ^ (_S95 * 19349663U)) ^ (_S96 * 83492791U)) ^ (nq_0 * 2654435761U)) ^ (lod_0 * 40503U));



    *sig_0 = max(pcgHash_0(h1_0 ^ (_S94 * 2246822519U + _S95 * 3266489917U + _S96 * 668265263U + nq_0 * 374761393U + lod_0 * 97U)), 1U);
    return h1_0 & 262143U;
}


#line 352
bool hashQuery_0(float3 pos_2, float3 n_6, float3 camOrg_2, float baseCell_3, float2 jitter2_0, float3 thread* outRad_1, KernelContext_0 thread* kernelContext_12)
{

    float cell_0 = hashCellSize_0(pos_2, camOrg_2, baseCell_3);
    thread float3 t_5;

#line 356
    thread float3 b_2;
    basis_0(n_6, &t_5, &b_2);

    thread uint sig_1;
    uint _S97 = hashCell_0(pos_2 + (t_5 * float3((jitter2_0.x - 0.5f))  + b_2 * float3((jitter2_0.y - 0.5f)) ) * float3((cell_0 * 0.75f)) , n_6, camOrg_2, baseCell_3, &sig_1);

#line 360
    uint probe_0 = 0U;
    for(;;)
    {

#line 361
        if(probe_0 < 4U)
        {
        }
        else
        {

#line 361
            break;
        }
        uint idx_0 = (_S97 + probe_0) & 262143U;
        uint device* _S98 = kernelContext_12->hashKeys_0+idx_0;

#line 364
        uint k_1 = *_S98;
        if((*_S98) == sig_1)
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

#line 361
        probe_0 = probe_0 + 1U;

#line 361
    }

#line 382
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


#line 439 "shaders/aerion/gi_trace.slang"
float shadowTransmittanceGi_0(float3 o_4, float3 d_2, float tmax_0, KernelContext_0 thread* kernelContext_13)
{

#line 439
    float _S99;

    if(kernelContext_13->params_0[9U] == 0U)
    {

        thread RayDesc_0 ray_0;
        (&ray_0)->Origin_0 = o_4;
        (&ray_0)->Direction_0 = d_2;
        (&ray_0)->TMin_0 = 0.0f;
        (&ray_0)->TMax_0 = tmax_0;
        thread raytracing::intersection_query<raytracing::triangle_data, raytracing::instancing> q_0;
        (&q_0)->reset({ (ray_0.Origin_0), (ray_0.Direction_0), (ray_0.TMin_0), (ray_0.TMax_0) }, (kernelContext_13->scene_0), (16U), _slang_ray_flags_to_intersection_params((5U)));
        for(;;)
        {

#line 451
            bool _S100 = ((&q_0)->next());

#line 451
            if(_S100)
            {
            }
            else
            {

#line 451
                break;
            }

#line 451
        }
        uint _S101 = (_slang_committed_intersection_type_to_uint((&q_0)->get_committed_intersection_type()));

#line 452
        if(_S101 == 1U)
        {

#line 452
            _S99 = 0.0f;

#line 452
        }
        else
        {

#line 452
            _S99 = 1.0f;

#line 452
        }

#line 452
        return _S99;
    }

#line 452
    uint layer_0 = 0U;

#line 452
    float3 _S102 = o_4;

#line 452
    _S99 = tmax_0;

#line 452
    float trans_0 = 1.0f;


    for(;;)
    {

#line 455
        if(layer_0 < 6U)
        {
        }
        else
        {

#line 455
            break;
        }
        thread RayDesc_0 ray_1;
        (&ray_1)->Origin_0 = _S102;
        (&ray_1)->Direction_0 = d_2;
        (&ray_1)->TMin_0 = 0.0f;
        (&ray_1)->TMax_0 = _S99;
        thread raytracing::intersection_query<raytracing::triangle_data, raytracing::instancing> q_1;
        (&q_1)->reset({ (ray_1.Origin_0), (ray_1.Direction_0), (ray_1.TMin_0), (ray_1.TMax_0) }, (kernelContext_13->scene_0), (16U), _slang_ray_flags_to_intersection_params((5U)));
        for(;;)
        {

#line 464
            bool _S103 = ((&q_1)->next());

#line 464
            if(_S103)
            {
            }
            else
            {

#line 464
                break;
            }

#line 464
        }
        uint _S104 = (_slang_committed_intersection_type_to_uint((&q_1)->get_committed_intersection_type()));

#line 465
        if(_S104 != 1U)
        {

#line 466
            return trans_0;
        }

#line 467
        uint _S105 = ((&q_1)->get_committed_instance_id());

#line 467
        uint _S106 = ((&q_1)->get_committed_primitive_id());

#line 467
        float2 _S107 = ((&q_1)->get_committed_triangle_barycentric_coord());

#line 467
        float _S108 = opacityAtGi_0(_S105, _S106, _S107, kernelContext_13);
        float trans_1 = trans_0 * (1.0f - _S108);
        if(trans_1 < 0.0099999997764825821f)
        {

#line 470
            return 0.0f;
        }

#line 471
        float _S109 = ((&q_1)->get_committed_distance());

#line 471
        float adv_0 = _S109 + 9.9999997473787516e-05f;
        float3 _S110 = _S102 + d_2 * float3(adv_0) ;
        float _S111 = _S99 - adv_0;
        if(_S111 <= 0.0f)
        {

#line 475
            return trans_1;
        }

#line 455
        layer_0 = layer_0 + 1U;

#line 455
        _S102 = _S110;

#line 455
        _S99 = _S111;

#line 455
        trans_0 = trans_1;

#line 455
    }

#line 477
    return 0.0f;
}


#line 82
uint recvMask_0(uint inst_1, KernelContext_0 thread* kernelContext_14)
{

#line 82
    return kernelContext_14->lights_0[kernelContext_14->params_0[5U] * 20U + 5888U + 2U * inst_1];
}


#line 123
float iesFactor_0(uint po_0, float3 d_3, KernelContext_0 thread* kernelContext_15)
{

    float _S112 = dot(d_3, float3((as_type<float>((kernelContext_15->lights_0[po_0]))), (as_type<float>((kernelContext_15->lights_0[po_0 + 1U]))), (as_type<float>((kernelContext_15->lights_0[po_0 + 2U])))));
    float _S113 = dot(d_3, float3((as_type<float>((kernelContext_15->lights_0[po_0 + 3U]))), (as_type<float>((kernelContext_15->lights_0[po_0 + 4U]))), (as_type<float>((kernelContext_15->lights_0[po_0 + 5U])))));

    float th_0 = degrees_0(acos(clamp(- dot(d_3, float3((as_type<float>((kernelContext_15->lights_0[po_0 + 6U]))), (as_type<float>((kernelContext_15->lights_0[po_0 + 7U]))), (as_type<float>((kernelContext_15->lights_0[po_0 + 8U]))))), -1.0f, 1.0f)));

#line 129
    float ph_0;
    if((abs(_S112) + abs(_S113)) > 1.00000001168609742e-07f)
    {

#line 130
        ph_0 = degrees_0(atan2(_S113, _S112));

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

    uint _S114 = min(uint(th_0), 179U);
    uint _S115 = min(uint(ph_0), 359U);
    float ft_0 = th_0 - float(_S114);

    uint t_6 = po_0 + 9U;
    uint _S116 = t_6 + _S115 * 181U + _S114;
    uint _S117 = t_6 + (_S115 + 1U) * 181U + _S114;
    return mix(mix((as_type<float>((kernelContext_15->lights_0[_S116]))), (as_type<float>((kernelContext_15->lights_0[_S116 + 1U]))), ft_0), mix((as_type<float>((kernelContext_15->lights_0[_S117]))), (as_type<float>((kernelContext_15->lights_0[_S117 + 1U]))), ft_0), ph_0 - float(_S115));
}


#line 169
uint sampleAlias_0(float device* table_0, uint base_1, uint n_7, float u_2)
{
    float x_3 = u_2 * float(n_7);
    uint _S118 = min(uint(x_3), n_7 - 1U);

    uint _S119 = base_1 + 2U * _S118;

#line 174
    uint _S120;

#line 174
    if((x_3 - float(_S118)) < table_0[_S119])
    {

#line 174
        _S120 = _S118;

#line 174
    }
    else
    {

#line 174
        _S120 = (as_type<uint>((table_0[_S119 + 1U])));

#line 174
    }

#line 174
    return _S120;
}


#line 567
float3 shadeOpaqueHitIndirect_0(uint instIdx_1, float3 hitP_0, float3 nOut_0, float3 hitN_0, float3 hitAlb_0, float3 hitEm_0, float hitMetal_0, float3 cachedIndirect_0, bool includeEmission_0, uint seed_1, KernelContext_0 thread* kernelContext_16)
{

#line 579
    float3 _S121 = float3(0.0f) ;
    float3 shOrg_0 = hitP_0 + nOut_0 * float3(9.9999997473787516e-05f) ;

#line 580
    uint _S122 = recvMask_0(instIdx_1, kernelContext_16);



    uint _S123 = kernelContext_16->params_0[5U];

#line 584
    uint li_0 = 0U;

#line 584
    float3 directIrrOverPi_0 = _S121;
    for(;;)
    {

#line 585
        if(li_0 < _S123)
        {
        }
        else
        {

#line 585
            break;
        }
        uint o_5 = li_0 * 20U;
        uint kind_0 = kernelContext_16->lights_0[o_5];
        if(kind_0 == 3U)
        {

#line 590
            li_0 = li_0 + 1U;

#line 585
            continue;
        }

#line 591
        if((kernelContext_16->lights_0[o_5 + 14U] & _S122) == 0U)
        {

#line 592
            li_0 = li_0 + 1U;

#line 585
            continue;
        }

#line 593
        float3 col_0 = float3((as_type<float>((kernelContext_16->lights_0[o_5 + 1U]))), (as_type<float>((kernelContext_16->lights_0[o_5 + 2U]))), (as_type<float>((kernelContext_16->lights_0[o_5 + 3U])))) * float3((as_type<float>((kernelContext_16->lights_0[o_5 + 4U])))) ;
        float3 vec_0 = float3((as_type<float>((kernelContext_16->lights_0[o_5 + 5U]))), (as_type<float>((kernelContext_16->lights_0[o_5 + 6U]))), (as_type<float>((kernelContext_16->lights_0[o_5 + 7U]))));

#line 594
        float3 wi_0;

#line 594
        float3 liRad_0;

#line 594
        float dist_0;



        if(kind_0 == 1U)
        {

#line 598
            wi_0 = - normalize(vec_0);

#line 598
            dist_0 = 1.00000001504746622e+30f;

#line 598
            liRad_0 = col_0;

#line 598
        }
        else
        {

#line 606
            float3 toL_0 = vec_0 - hitP_0;
            float _S124 = max(dot(toL_0, toL_0), 9.99999997475242708e-07f);
            float dist_1 = sqrt(_S124);
            float3 wi_1 = toL_0 / float3(dist_1) ;
            float3 liRad_1 = col_0 / float3(_S124) ;
            uint _S125 = o_5 + 15U;

#line 611
            if(kernelContext_16->lights_0[_S125] != 0U)
            {

#line 611
                float _S126 = iesFactor_0(kernelContext_16->lights_0[_S125] - 1U, - wi_1, kernelContext_16);

#line 611
                wi_0 = liRad_1 * float3(_S126) ;

#line 611
            }
            else
            {

#line 611
                wi_0 = liRad_1;

#line 611
            }

            if(kind_0 == 2U)
            {

                float att_0 = saturate(dot(float3((as_type<float>((kernelContext_16->lights_0[o_5 + 8U]))), (as_type<float>((kernelContext_16->lights_0[o_5 + 9U]))), (as_type<float>((kernelContext_16->lights_0[o_5 + 10U])))), - wi_1) * (as_type<float>((kernelContext_16->lights_0[o_5 + 11U]))) + (as_type<float>((kernelContext_16->lights_0[o_5 + 12U]))));

#line 616
                liRad_0 = wi_0 * float3((att_0 * att_0)) ;

#line 613
            }
            else
            {

#line 613
                liRad_0 = wi_0;

#line 613
            }

#line 613
            wi_0 = wi_1;

#line 613
            dist_0 = dist_1;

#line 598
        }

#line 620
        float c_0 = dot(hitN_0, wi_0);

#line 620
        float3 directIrrOverPi_1;
        if(c_0 > 0.0f)
        {

#line 621
            float _S127 = shadowTransmittanceGi_0(shOrg_0, wi_0, dist_0 * 0.99900001287460327f, kernelContext_16);


            if(_S127 > 0.0f)
            {

#line 624
                directIrrOverPi_1 = directIrrOverPi_0 + liRad_0 * float3((c_0 * _S127 / 3.1415927410125732f)) ;

#line 624
            }
            else
            {

#line 624
                directIrrOverPi_1 = directIrrOverPi_0;

#line 624
            }

#line 621
        }
        else
        {

#line 621
            directIrrOverPi_1 = directIrrOverPi_0;

#line 621
        }

#line 621
        directIrrOverPi_0 = directIrrOverPi_1;

#line 585
        li_0 = li_0 + 1U;

#line 585
    }

#line 630
    uint emitterCount_0 = kernelContext_16->params_0[6U];
    if(emitterCount_0 > 0U)
    {

        float u1_1 = hash01_0(seed_1 + 29U);
        float u2_1 = hash01_0(seed_1 + 53U);

        uint e_0 = sampleAlias_0(kernelContext_16->emitCdf_0, 0U, emitterCount_0, hash01_0(seed_1 + 11U)) * 16U;
        if(((as_type<uint>((kernelContext_16->emitters_0[e_0 + 14U]))) & _S122) != 0U)
        {
            float3 a_2 = float3(kernelContext_16->emitters_0[e_0], kernelContext_16->emitters_0[e_0 + 1U], kernelContext_16->emitters_0[e_0 + 2U]);
            float3 b_3 = float3(kernelContext_16->emitters_0[e_0 + 3U], kernelContext_16->emitters_0[e_0 + 4U], kernelContext_16->emitters_0[e_0 + 5U]);
            float3 cTri_0 = float3(kernelContext_16->emitters_0[e_0 + 6U], kernelContext_16->emitters_0[e_0 + 7U], kernelContext_16->emitters_0[e_0 + 8U]);
            float3 le_0 = float3(kernelContext_16->emitters_0[e_0 + 9U], kernelContext_16->emitters_0[e_0 + 10U], kernelContext_16->emitters_0[e_0 + 11U]);
            float area_0 = kernelContext_16->emitters_0[e_0 + 12U];
            float _S128 = max(kernelContext_16->emitters_0[e_0 + 13U], 9.99999993922529029e-09f);

            float su_0 = sqrt(u1_1);

            float3 toL_1 = a_2 * float3((1.0f - su_0))  + b_3 * float3((su_0 * (1.0f - u2_1)))  + cTri_0 * float3((su_0 * u2_1))  - hitP_0;
            float _S129 = max(dot(toL_1, toL_1), 9.9999997473787516e-06f);
            float dist_2 = sqrt(_S129);
            float3 wi_2 = toL_1 / float3(dist_2) ;
            float cosi_1 = dot(hitN_0, wi_2);
            float cosl_0 = abs(dot(normalize(cross(b_3 - a_2, cTri_0 - a_2)), wi_2));

#line 654
            bool _S130;
            if(cosi_1 > 0.0f)
            {

#line 655
                _S130 = cosl_0 > 9.9999997473787516e-06f;

#line 655
            }
            else
            {

#line 655
                _S130 = false;

#line 655
            }

#line 655
            if(_S130)
            {

#line 655
                float _S131 = shadowTransmittanceGi_0(shOrg_0, wi_2, dist_2 * 0.99900001287460327f, kernelContext_16);


                if(_S131 > 0.0f)
                {

#line 658
                    directIrrOverPi_0 = directIrrOverPi_0 + le_0 * float3((area_0 * cosl_0 * cosi_1 * _S131 / (_S129 * _S128 * 3.1415927410125732f))) ;

#line 658
                }

#line 655
            }

#line 638
        }

#line 631
    }

#line 665
    float3 diffuseOut_0 = hitAlb_0 * float3((1.0f - hitMetal_0))  * (directIrrOverPi_0 + cachedIndirect_0);
    if(includeEmission_0)
    {

#line 666
        directIrrOverPi_0 = hitEm_0;

#line 666
    }
    else
    {

#line 666
        directIrrOverPi_0 = _S121;

#line 666
    }

#line 666
    return directIrrOverPi_0 + diffuseOut_0;
}

float3 shadeOpaqueHit_0(uint instIdx_2, float3 hitP_1, float3 nOut_1, float3 hitN_1, float3 hitAlb_1, float3 hitEm_1, float hitMetal_1, float3 camOrg_3, float baseCell_4, bool useHashCache_0, bool includeEmission_1, uint seed_2, KernelContext_0 thread* kernelContext_17)
{

#line 683
    float3 _S132 = float3(0.0f) ;

#line 683
    thread float3 cachedIndirect_1 = _S132;

#line 683
    bool cacheHit_0;

    if(useHashCache_0)
    {

#line 685
        bool _S133 = hashQuery_0(hitP_1, hitN_1, camOrg_3, baseCell_4, float2(hash01_0(seed_2 + 131U), hash01_0(seed_2 + 173U)), &cachedIndirect_1, kernelContext_17);

#line 685
        cacheHit_0 = _S133;

#line 685
    }
    else
    {

#line 685
        cacheHit_0 = false;

#line 685
    }

#line 693
    if(!cacheHit_0)
    {

#line 693
        cacheHit_0 = kernelContext_17->params_0[6U] == 0U;

#line 693
    }
    else
    {

#line 693
        cacheHit_0 = false;

#line 693
    }

#line 693
    if(cacheHit_0)
    {

#line 693
        bool hasEnv_0;

        if(kernelContext_17->params_0[7U] > 0U)
        {

#line 695
            hasEnv_0 = kernelContext_17->params_0[8U] > 0U;

#line 695
        }
        else
        {

#line 695
            hasEnv_0 = false;

#line 695
        }

#line 695
        float _S134 = pf_0(14U, kernelContext_17);

#line 695
        float _S135 = pf_0(15U, kernelContext_17);

#line 695
        float _S136 = pf_0(16U, kernelContext_17);
        float3 skyCol_0 = float3(_S134, _S135, _S136);
        if(hasEnv_0)
        {

#line 697
            cacheHit_0 = true;

#line 697
        }
        else
        {

#line 697
            cacheHit_0 = any(skyCol_0 > _S132);

#line 697
        }

#line 697
        if(cacheHit_0)
        {
            float3 wiSky_0 = cosineHemisphere_0(hash01_0(seed_2 + 197U), hash01_0(seed_2 + 223U), hitN_1);

#line 699
            float _S137 = shadowTransmittanceGi_0(hitP_1 + nOut_1 * float3(0.0010000000474974513f) , wiSky_0, 1.00000001504746622e+30f, kernelContext_17);

            if(_S137 > 0.0f)
            {

#line 701
                float3 _S138;
                if(hasEnv_0)
                {

#line 702
                    float3 _S139 = envRadiance_0(wiSky_0, kernelContext_17);

#line 702
                    _S138 = _S139;

#line 702
                }
                else
                {

#line 702
                    _S138 = skyCol_0;

#line 702
                }

#line 702
                cachedIndirect_1 = _S138 * float3(_S137) ;

#line 701
            }

#line 697
        }

#line 693
    }

#line 693
    float3 _S140 = shadeOpaqueHitIndirect_0(instIdx_2, hitP_1, nOut_1, hitN_1, hitAlb_1, hitEm_1, hitMetal_1, cachedIndirect_1, includeEmission_1, seed_2, kernelContext_17);

#line 705
    return _S140;
}


#line 712
float3 traceRtBounce_0(float3 origin_1, float3 dir_1, float3 camOrg_4, float baseCell_5, bool useHashCache_1, bool includeEmission_2, uint seed_3, KernelContext_0 thread* kernelContext_18)
{

#line 724
    float2 _S141 = float2(0.0f) ;

#line 724
    uint instIdx_3;

#line 724
    uint prim_1;

#line 724
    float2 bary_1;

#line 724
    float3 nOut_2;

#line 724
    bool hit_0;

    if(!(kernelContext_18->params_0[9U] != 0U))
    {
        thread RayDesc_0 ray_2;
        (&ray_2)->Origin_0 = origin_1;
        (&ray_2)->Direction_0 = dir_1;
        (&ray_2)->TMin_0 = 0.0f;
        (&ray_2)->TMax_0 = 1.00000001504746622e+30f;
        thread raytracing::intersection_query<raytracing::triangle_data, raytracing::instancing> q_2;
        (&q_2)->reset({ (ray_2.Origin_0), (ray_2.Direction_0), (ray_2.TMin_0), (ray_2.TMax_0) }, (kernelContext_18->scene_0), (6U), _slang_ray_flags_to_intersection_params((1U)));
        for(;;)
        {

#line 735
            bool _S142 = ((&q_2)->next());

#line 735
            if(_S142)
            {
            }
            else
            {

#line 735
                break;
            }

#line 735
        }
        uint _S143 = (_slang_committed_intersection_type_to_uint((&q_2)->get_committed_intersection_type()));

#line 736
        bool _S144 = _S143 == 1U;

#line 736
        if(_S144)
        {
            uint _S145 = ((&q_2)->get_committed_instance_id());
            uint _S146 = ((&q_2)->get_committed_primitive_id());
            float2 _S147 = ((&q_2)->get_committed_triangle_barycentric_coord());

#line 740
            instIdx_3 = _S145;

#line 740
            prim_1 = _S146;

#line 740
            bary_1 = _S147;

#line 736
        }
        else
        {

#line 736
            instIdx_3 = 0U;

#line 736
            prim_1 = 0U;

#line 736
            bary_1 = _S141;

#line 736
        }

#line 736
        hit_0 = _S144;

#line 726
    }
    else
    {

#line 726
        instIdx_3 = 0U;

#line 726
        prim_1 = 0U;

#line 726
        bary_1 = _S141;

#line 726
        uint skip_0 = 0U;

#line 726
        nOut_2 = origin_1;

#line 747
        for(;;)
        {

#line 747
            if(skip_0 < 6U)
            {
            }
            else
            {

#line 747
                hit_0 = false;

#line 747
                break;
            }
            thread RayDesc_0 ray_3;
            (&ray_3)->Origin_0 = nOut_2;
            (&ray_3)->Direction_0 = dir_1;
            (&ray_3)->TMin_0 = 0.0f;
            (&ray_3)->TMax_0 = 1.00000001504746622e+30f;
            thread raytracing::intersection_query<raytracing::triangle_data, raytracing::instancing> q_3;
            (&q_3)->reset({ (ray_3.Origin_0), (ray_3.Direction_0), (ray_3.TMin_0), (ray_3.TMax_0) }, (kernelContext_18->scene_0), (6U), _slang_ray_flags_to_intersection_params((1U)));
            for(;;)
            {

#line 756
                bool _S148 = ((&q_3)->next());

#line 756
                if(_S148)
                {
                }
                else
                {

#line 756
                    break;
                }

#line 756
            }
            uint _S149 = (_slang_committed_intersection_type_to_uint((&q_3)->get_committed_intersection_type()));

#line 757
            if(_S149 != 1U)
            {

#line 757
                hit_0 = false;
                break;
            }

#line 759
            uint instIdx_4 = ((&q_3)->get_committed_instance_id());
            uint prim_2 = ((&q_3)->get_committed_primitive_id());
            float2 bary_2 = ((&q_3)->get_committed_triangle_barycentric_coord());

#line 761
            float _S150 = opacityAtGi_0(instIdx_4, prim_2, bary_2, kernelContext_18);

            if(_S150 < 0.05000000074505806f)
            {

#line 763
                hit_0 = true;

#line 763
            }
            else
            {

#line 763
                if(_S150 < 0.99000000953674316f)
                {

#line 763
                    hit_0 = (hash01_0(seed_3 + 311U + skip_0 * 37U)) > _S150;

#line 763
                }
                else
                {

#line 763
                    hit_0 = false;

#line 763
                }

#line 763
            }

#line 763
            if(hit_0)
            {
                float _S151 = ((&q_3)->get_committed_distance());

#line 765
                float3 curO_0 = nOut_2 + dir_1 * float3((_S151 + 0.0010000000474974513f)) ;

#line 747
                uint _S152 = skip_0 + 1U;

#line 747
                instIdx_3 = instIdx_4;

#line 747
                prim_1 = prim_2;

#line 747
                bary_1 = bary_2;

#line 747
                skip_0 = _S152;

#line 747
                nOut_2 = curO_0;

#line 747
                continue;
            }

#line 747
            hit_0 = true;

#line 747
            instIdx_3 = instIdx_4;

#line 747
            prim_1 = prim_2;

#line 747
            bary_1 = bary_2;

#line 769
            break;
        }

#line 726
    }

#line 773
    if(!hit_0)
    {

#line 773
        bool hasEnv_1;

        if(kernelContext_18->params_0[7U] > 0U)
        {

#line 775
            hasEnv_1 = kernelContext_18->params_0[8U] > 0U;

#line 775
        }
        else
        {

#line 775
            hasEnv_1 = false;

#line 775
        }
        if(hasEnv_1)
        {

#line 776
            float3 _S153 = envRadiance_0(dir_1, kernelContext_18);

#line 776
            nOut_2 = _S153;

#line 776
        }
        else
        {

#line 776
            float _S154 = pf_0(14U, kernelContext_18);

#line 776
            float _S155 = pf_0(15U, kernelContext_18);

#line 776
            float _S156 = pf_0(16U, kernelContext_18);

#line 776
            nOut_2 = float3(_S154, _S155, _S156);

#line 776
        }

#line 776
        return nOut_2;
    }
    uint inst_2 = instIdx_3 * 16U;
    uint vo_1 = kernelContext_18->instances_0[inst_2];
    uint tri_1 = kernelContext_18->instances_0[inst_2 + 1U] + 3U * prim_1;
    uint mi_1 = kernelContext_18->instances_0[inst_2 + 2U] * 44U;

    uint i0_0 = kernelContext_18->indices_0[tri_1] + vo_1;
    uint i1_0 = kernelContext_18->indices_0[tri_1 + 1U] + vo_1;
    uint i2_0 = kernelContext_18->indices_0[tri_1 + 2U] + vo_1;

#line 785
    InstXform_0 _S157 = loadInstXform_0(inst_2 + 4U, kernelContext_18);

#line 785
    float3 _S158 = vertexPos_0(i0_0, kernelContext_18);

#line 785
    thread InstXform_0 _S159 = _S157;

#line 785
    float3 _S160 = xformPoint_0(&_S159, _S158);

#line 785
    float3 _S161 = vertexPos_0(i1_0, kernelContext_18);

#line 785
    thread InstXform_0 _S162 = _S157;

#line 785
    float3 _S163 = xformPoint_0(&_S162, _S161);

#line 785
    float3 _S164 = vertexPos_0(i2_0, kernelContext_18);

#line 785
    thread InstXform_0 _S165 = _S157;

#line 785
    float3 _S166 = xformPoint_0(&_S165, _S164);

#line 790
    float b1_1 = bary_1.x;
    float b2_1 = bary_1.y;
    float b0_0 = 1.0f - b1_1 - b2_1;

#line 792
    float3 _S167 = float3(b0_0) ;

#line 792
    float3 _S168 = float3(b1_1) ;

#line 792
    float3 _S169 = float3(b2_1) ;
    float3 hitP_2 = _S167 * _S160 + _S168 * _S163 + _S169 * _S166;

    float3 ng_1 = normalize(cross(_S163 - _S160, _S166 - _S160));
    bool outside_0 = (dot(ng_1, dir_1)) <= 0.0f;
    if(outside_0)
    {

#line 797
        nOut_2 = ng_1;

#line 797
    }
    else
    {

#line 797
        nOut_2 = - ng_1;

#line 797
    }

#line 797
    float3 _S170 = vertexNormal_0(i0_0, kernelContext_18);

#line 797
    float3 _S171 = vertexNormal_0(i1_0, kernelContext_18);

#line 797
    float3 _S172 = vertexNormal_0(i2_0, kernelContext_18);

#line 802
    float3 nsObj_0 = _S167 * _S170 + _S168 * _S171 + _S169 * _S172;

#line 802
    float3 ns_0;

#line 802
    float3 hitP_3;
    if((dot(nsObj_0, nsObj_0)) > 9.999999960041972e-13f)
    {

#line 803
        thread InstXform_0 _S173 = _S157;

#line 803
        NormalXform_0 _S174 = makeNormalXform_0(&_S173);

#line 803
        thread NormalXform_0 _S175 = _S174;

#line 803
        float3 _S176 = xformNormal_0(&_S175, _S170);

#line 803
        thread NormalXform_0 _S177 = _S174;

#line 803
        float3 _S178 = xformNormal_0(&_S177, _S171);

#line 803
        thread NormalXform_0 _S179 = _S174;

#line 803
        float3 _S180 = xformNormal_0(&_S179, _S172);

#line 809
        float3 ns_1 = normalize(_S167 * _S176 + _S168 * _S178 + _S169 * _S180);
        if((dot(ns_1, ng_1)) < 0.0f)
        {

#line 810
            ns_0 = - ns_1;

#line 810
        }
        else
        {

#line 810
            ns_0 = ns_1;

#line 810
        }

#line 810
        hitP_3 = shadingPointOffset_0(hitP_2, _S160, _S163, _S166, _S176, _S178, _S180, b1_1, b2_1, nOut_2);

#line 803
    }
    else
    {

#line 803
        ns_0 = ng_1;

#line 803
        hitP_3 = hitP_2;

#line 803
    }

#line 803
    float3 hitN_2;

#line 815
    if(outside_0)
    {

#line 815
        hitN_2 = ns_0;

#line 815
    }
    else
    {

#line 815
        hitN_2 = - ns_0;

#line 815
    }

    float3 hitAlb_2 = float3(kernelContext_18->materials_0[mi_1], kernelContext_18->materials_0[mi_1 + 1U], kernelContext_18->materials_0[mi_1 + 2U]);
    float3 hitEm_2 = float3(kernelContext_18->materials_0[mi_1 + 3U], kernelContext_18->materials_0[mi_1 + 4U], kernelContext_18->materials_0[mi_1 + 5U]);
    float hitMetal_2 = kernelContext_18->materials_0[mi_1 + 6U];
    uint texBase_0 = uint(kernelContext_18->materials_0[mi_1 + 10U]);
    uint texMR_0 = uint(kernelContext_18->materials_0[mi_1 + 11U]);
    uint texEm_0 = uint(kernelContext_18->materials_0[mi_1 + 12U]);
    bool _S181 = texBase_0 > 0U;

#line 823
    if(_S181)
    {

#line 823
        hit_0 = true;

#line 823
    }
    else
    {

#line 823
        hit_0 = texMR_0 > 0U;

#line 823
    }

#line 823
    if(hit_0)
    {

#line 823
        hit_0 = true;

#line 823
    }
    else
    {

#line 823
        hit_0 = texEm_0 > 0U;

#line 823
    }

#line 823
    float3 hitAlb_3;

#line 823
    float3 hitEm_3;

#line 823
    float hitMetal_3;

#line 823
    if(hit_0)
    {
        uint _S182 = 8U * i0_0;
        uint _S183 = 8U * i1_0;
        uint _S184 = 8U * i2_0;
        float2 uv_1 = float2(b0_0)  * float2(kernelContext_18->uvs_0[_S182], kernelContext_18->uvs_0[_S182 + 1U]) + float2(b1_1)  * float2(kernelContext_18->uvs_0[_S183], kernelContext_18->uvs_0[_S183 + 1U]) + float2(b2_1)  * float2(kernelContext_18->uvs_0[_S184], kernelContext_18->uvs_0[_S184 + 1U]);
        if(_S181)
        {

#line 829
            hitAlb_3 = hitAlb_2 * (((&kernelContext_18->texHeap_0->textures_0)->data_0[texBase_0 - 1U]).sample((kernelContext_18->texHeap_0->linearSampler_0), (uv_1), level((2.0f)))).xyz;

#line 829
        }
        else
        {

#line 829
            hitAlb_3 = hitAlb_2;

#line 829
        }

#line 835
        if(texMR_0 > 0U)
        {

#line 835
            hitMetal_3 = hitMetal_2 * (((&kernelContext_18->texHeap_0->textures_0)->data_0[texMR_0 - 1U]).sample((kernelContext_18->texHeap_0->linearSampler_0), (uv_1), level((2.0f)))).z;

#line 835
        }
        else
        {

#line 835
            hitMetal_3 = hitMetal_2;

#line 835
        }

#line 841
        if(texEm_0 > 0U)
        {

#line 841
            hitEm_3 = hitEm_2 * (((&kernelContext_18->texHeap_0->textures_0)->data_0[texEm_0 - 1U]).sample((kernelContext_18->texHeap_0->linearSampler_0), (uv_1), level((2.0f)))).xyz;

#line 841
        }
        else
        {

#line 841
            hitEm_3 = hitEm_2;

#line 841
        }

#line 823
    }
    else
    {

#line 823
        hitAlb_3 = hitAlb_2;

#line 823
        hitEm_3 = hitEm_2;

#line 823
        hitMetal_3 = hitMetal_2;

#line 823
    }

#line 823
    float3 _S185 = shadeOpaqueHit_0(instIdx_3, hitP_3, nOut_2, hitN_2, hitAlb_3, hitEm_3, hitMetal_3, camOrg_4, baseCell_5, useHashCache_1, includeEmission_2, seed_3, kernelContext_18);

#line 849
    return _S185;
}


#line 65
float lum_0(float3 c_1)
{

#line 65
    return dot(c_1, float3(0.2125999927520752f, 0.71520000696182251f, 0.072200000286102295f));
}


#line 1103
float3 clampFirefly_0(float3 c_2, float maxRad_0)
{
    if(maxRad_0 <= 0.0f)
    {

#line 1106
        return c_2;
    }

#line 1107
    float l_1 = lum_0(c_2);

#line 1107
    float3 _S186;
    if(l_1 > maxRad_0)
    {

#line 1108
        _S186 = c_2 * float3((maxRad_0 / l_1)) ;

#line 1108
    }
    else
    {

#line 1108
        _S186 = c_2;

#line 1108
    }

#line 1108
    return _S186;
}


#line 386
void hashDeposit_0(float3 pos_3, float3 n_8, float3 camOrg_5, float baseCell_6, float3 rad_2, KernelContext_0 thread* kernelContext_19)
{

#line 386
    bool _S187;

    if(any(isnan(rad_2)))
    {

#line 388
        _S187 = true;

#line 388
    }
    else
    {

#line 388
        _S187 = any(isinf(rad_2));

#line 388
    }

#line 388
    if(_S187)
    {

#line 389
        return;
    }

#line 390
    thread uint sig_2;
    uint _S188 = hashCell_0(pos_3, n_8, camOrg_5, baseCell_6, &sig_2);

#line 391
    uint probe_1 = 0U;
    for(;;)
    {

#line 392
        if(probe_1 < 4U)
        {
        }
        else
        {

#line 392
            break;
        }
        uint idx_1 = (_S188 + probe_1) & 262143U;

        uint prev_0;
        {
        uint _metal_cas_comparand = 0U;
        atomic_compare_exchange_weak_explicit(((atomic_uint device*)(kernelContext_19->hashKeys_0+idx_1)), &_metal_cas_comparand, sig_2, memory_order_relaxed, memory_order_relaxed);
        prev_0 = _metal_cas_comparand;
        }

#line 397
        if(prev_0 == 0U)
        {

#line 397
            _S187 = true;

#line 397
        }
        else
        {

#line 397
            _S187 = prev_0 == sig_2;

#line 397
        }

#line 397
        if(_S187)
        {
            uint b_4 = idx_1 * 4U;
            uint _S189 = b_4 + 3U;
            if((*(kernelContext_19->hashAccum_0+_S189)) < 32768U)
            {
                float3 clamped_0 = clamp(rad_2, float3(0.0f) , float3(64.0f) );

                uint _S190 = atomic_fetch_add_explicit(((atomic_uint device*)(kernelContext_19->hashAccum_0+b_4)), uint(clamped_0.x * 1024.0f + 0.5f), memory_order_relaxed);
                uint _S191 = atomic_fetch_add_explicit(((atomic_uint device*)(kernelContext_19->hashAccum_0+(b_4 + 1U))), uint(clamped_0.y * 1024.0f + 0.5f), memory_order_relaxed);
                uint _S192 = atomic_fetch_add_explicit(((atomic_uint device*)(kernelContext_19->hashAccum_0+(b_4 + 2U))), uint(clamped_0.z * 1024.0f + 0.5f), memory_order_relaxed);
                uint _S193 = atomic_fetch_add_explicit(((atomic_uint device*)(kernelContext_19->hashAccum_0+_S189)), 1U, memory_order_relaxed);

#line 401
            }

#line 410
            return;
        }

#line 392
        probe_1 = probe_1 + 1U;

#line 392
    }

#line 413
    return;
}


#line 1122
float evalGtao_0(uint2 tid_0, float3 p_3, float3 n_9, float depth_0, uint w_4, uint h_4, float aspect_3, float tanHalf_2, float3 camOrg_6, float aoRadius_0, float aoStrength_0, uint seed_4, KernelContext_0 thread* kernelContext_20)
{

#line 1134
    bool _S194;

    if(aoStrength_0 <= 9.9999997473787516e-05f)
    {

#line 1136
        _S194 = true;

#line 1136
    }
    else
    {

#line 1136
        _S194 = aoRadius_0 <= 9.9999997473787516e-05f;

#line 1136
    }

#line 1136
    if(_S194)
    {

#line 1137
        return 1.0f;
    }

#line 1138
    float _S195 = float(h_4);

#line 1138
    float pxRadius_0 = clamp(aoRadius_0 * _S195 / max(2.0f * tanHalf_2 * depth_0, 9.9999997473787516e-05f), 1.5f, 28.0f);
    if(pxRadius_0 < 1.5f)
    {

#line 1140
        return 1.0f;
    }
    float _S196 = 1.0f / (aoRadius_0 * aoRadius_0);
    float2 aoBn_0 = stBlueNoise2_0(tid_0, kernelContext_20->params_0[4U], 5U);
    float _S197 = aoBn_0.x;
    float _S198 = 0.64999997615814209f + 0.34999999403953552f * aoBn_0.y;

#line 1151
    bool isOrtho_2 = (kernelContext_20->params_0[58U] & 1U) != 0U;

#line 1151
    float _S199 = pf_0(21U, kernelContext_20);

#line 1151
    float _S200 = pf_0(25U, kernelContext_20);

#line 1151
    float _S201 = pf_0(29U, kernelContext_20);
    float3 camR_0 = float3(_S199, _S200, _S201);

#line 1152
    float _S202 = pf_0(22U, kernelContext_20);

#line 1152
    float _S203 = pf_0(26U, kernelContext_20);

#line 1152
    float _S204 = pf_0(30U, kernelContext_20);
    float3 camU_0 = float3(_S202, _S203, _S204);

#line 1153
    float _S205 = pf_0(23U, kernelContext_20);

#line 1153
    float _S206 = pf_0(27U, kernelContext_20);

#line 1153
    float _S207 = pf_0(31U, kernelContext_20);
    float3 camF_0 = float3(_S205, _S206, _S207);
    float sx_0 = 2.0f * aspect_3 * tanHalf_2 / float(w_4);
    float sy_0 = -2.0f * tanHalf_2 / _S195;
    float3 _S208 = camR_0 * float3(sx_0) ;
    float3 _S209 = camU_0 * float3(sy_0) ;

#line 1158
    float _S210 = pf_0(17U, kernelContext_20);
    float3 _S211 = camR_0 * float3(((-1.0f + _S210) * aspect_3 * tanHalf_2 + 0.5f * sx_0)) ;

#line 1159
    float _S212 = pf_0(18U, kernelContext_20);
    float3 _S213 = _S211 + camU_0 * float3(((1.0f + _S212) * tanHalf_2 + 0.5f * sy_0)) ;

#line 1160
    float3 qP_0;
    if(isOrtho_2)
    {

#line 1161
        qP_0 = float3(0.0f) ;

#line 1161
    }
    else
    {

#line 1161
        qP_0 = camF_0;

#line 1161
    }

#line 1161
    float3 _S214 = _S213 - qP_0;

#line 1161
    uint s_4 = 0U;

#line 1161
    float occSum_0 = 0.0f;

#line 1166
    for(;;)
    {

#line 1166
        if(s_4 < 2U)
        {
        }
        else
        {

#line 1166
            break;
        }
        float phi_1 = (float(s_4) + _S197) * 1.5707963705062866f;
        float2 _S215 = float2(cos(phi_1), sin(phi_1));

#line 1169
        float maxOccPos_0 = 0.0f;

#line 1169
        float maxOccNeg_0 = 0.0f;

#line 1169
        uint k_2 = 0U;



        for(;;)
        {

#line 1173
            if(k_2 < 3U)
            {
            }
            else
            {

#line 1173
                break;
            }


            float2 _S216 = float2(tid_0);

#line 1177
            float2 _S217 = _S215 * float2(max(pxRadius_0 * STEP_FRACS_0[k_2] * _S198, 1.0f)) ;

#line 1177
            int2 _S218 = int2(round(_S216 + _S217));
            int _S219 = _S218.x;

#line 1178
            if(_S219 >= int(0))
            {

#line 1178
                _S194 = _S219 < int(w_4);

#line 1178
            }
            else
            {

#line 1178
                _S194 = false;

#line 1178
            }

#line 1178
            bool _S220;

#line 1178
            if(_S194)
            {

#line 1178
                _S220 = (_S218.y) >= int(0);

#line 1178
            }
            else
            {

#line 1178
                _S220 = false;

#line 1178
            }

#line 1178
            bool _S221;

#line 1178
            if(_S220)
            {

#line 1178
                _S221 = (_S218.y) < int(h_4);

#line 1178
            }
            else
            {

#line 1178
                _S221 = false;

#line 1178
            }

#line 1178
            bool _S222;

#line 1178
            float maxOccPos_1;

#line 1178
            if(_S221)
            {
                int3 _S223 = int3(_S218, int(0));

#line 1180
                float qZ_0 = ((kernelContext_20->curGuide_0).read(vec<uint,2>(((_S223)).xy), uint(((_S223)).z))).w;
                if(qZ_0 > 9.9999997473787516e-06f)
                {

                    if(isOrtho_2)
                    {

#line 1184
                        qP_0 = camOrg_6 + (_S214 + float3(float(_S219))  * _S208 + float3(float(_S218.y))  * _S209) - camF_0 * float3(qZ_0) ;

#line 1184
                    }
                    else
                    {

#line 1184
                        qP_0 = camOrg_6 + float3(qZ_0)  * (_S214 + float3(float(_S219))  * _S208 + float3(float(_S218.y))  * _S209);

#line 1184
                    }

                    float3 d_4 = qP_0 - p_3;
                    float d2_0 = dot(d_4, d_4);
                    float falloff_0 = saturate(1.0f - d2_0 * _S196);
                    if(falloff_0 > 0.0f)
                    {

#line 1189
                        _S222 = d2_0 > 9.99999993922529029e-09f;

#line 1189
                    }
                    else
                    {

#line 1189
                        _S222 = false;

#line 1189
                    }

#line 1189
                    if(_S222)
                    {

#line 1189
                        maxOccPos_1 = max(maxOccPos_0, saturate(dot(d_4, n_9) * rsqrt(d2_0) - 0.05000000074505806f) * falloff_0);

#line 1189
                    }
                    else
                    {

#line 1189
                        maxOccPos_1 = maxOccPos_0;

#line 1189
                    }

#line 1181
                }
                else
                {

#line 1181
                    maxOccPos_1 = maxOccPos_0;

#line 1181
                }

#line 1178
            }
            else
            {

#line 1178
                maxOccPos_1 = maxOccPos_0;

#line 1178
            }

#line 1197
            int2 _S224 = int2(round(_S216 - _S217));
            int _S225 = _S224.x;

#line 1198
            if(_S225 >= int(0))
            {

#line 1198
                _S222 = _S225 < int(w_4);

#line 1198
            }
            else
            {

#line 1198
                _S222 = false;

#line 1198
            }

#line 1198
            bool _S226;

#line 1198
            if(_S222)
            {

#line 1198
                _S226 = (_S224.y) >= int(0);

#line 1198
            }
            else
            {

#line 1198
                _S226 = false;

#line 1198
            }

#line 1198
            bool _S227;

#line 1198
            if(_S226)
            {

#line 1198
                _S227 = (_S224.y) < int(h_4);

#line 1198
            }
            else
            {

#line 1198
                _S227 = false;

#line 1198
            }

#line 1198
            float maxOccNeg_1;

#line 1198
            if(_S227)
            {
                int3 _S228 = int3(_S224, int(0));

#line 1200
                float qZ_1 = ((kernelContext_20->curGuide_0).read(vec<uint,2>(((_S228)).xy), uint(((_S228)).z))).w;
                if(qZ_1 > 9.9999997473787516e-06f)
                {

                    if(isOrtho_2)
                    {

#line 1204
                        qP_0 = camOrg_6 + (_S214 + float3(float(_S225))  * _S208 + float3(float(_S224.y))  * _S209) - camF_0 * float3(qZ_1) ;

#line 1204
                    }
                    else
                    {

#line 1204
                        qP_0 = camOrg_6 + float3(qZ_1)  * (_S214 + float3(float(_S225))  * _S208 + float3(float(_S224.y))  * _S209);

#line 1204
                    }

                    float3 d_5 = qP_0 - p_3;
                    float d2_1 = dot(d_5, d_5);
                    float falloff_1 = saturate(1.0f - d2_1 * _S196);

#line 1208
                    bool _S229;
                    if(falloff_1 > 0.0f)
                    {

#line 1209
                        _S229 = d2_1 > 9.99999993922529029e-09f;

#line 1209
                    }
                    else
                    {

#line 1209
                        _S229 = false;

#line 1209
                    }

#line 1209
                    if(_S229)
                    {

#line 1209
                        maxOccNeg_1 = max(maxOccNeg_0, saturate(dot(d_5, n_9) * rsqrt(d2_1) - 0.05000000074505806f) * falloff_1);

#line 1209
                    }
                    else
                    {

#line 1209
                        maxOccNeg_1 = maxOccNeg_0;

#line 1209
                    }

#line 1201
                }
                else
                {

#line 1201
                    maxOccNeg_1 = maxOccNeg_0;

#line 1201
                }

#line 1198
            }
            else
            {

#line 1198
                maxOccNeg_1 = maxOccNeg_0;

#line 1198
            }

#line 1173
            uint _S230 = k_2 + 1U;

#line 1173
            maxOccPos_0 = maxOccPos_1;

#line 1173
            maxOccNeg_0 = maxOccNeg_1;

#line 1173
            k_2 = _S230;

#line 1173
        }

#line 1217
        float occSum_1 = occSum_0 + (maxOccPos_0 + maxOccNeg_0);

#line 1166
        s_4 = s_4 + 1U;

#line 1166
        occSum_0 = occSum_1;

#line 1166
    }

#line 1221
    return pow(saturate(1.0f - occSum_0 * 0.37999999523162842f), aoStrength_0);
}


#line 1112
float3 gtaoMultiBounce_0(float ao_0, float3 albedo_0)
{



    float3 _S231 = float3(ao_0) ;

#line 1117
    return max(_S231, ((_S231 * (float3(2.0404000282287598f)  * albedo_0 - float3(0.33239999413490295f) ) + (float3(-4.795100212097168f)  * albedo_0 + float3(0.64170002937316895f) )) * _S231 + (float3(2.7551999092102051f)  * albedo_0 + float3(0.69029998779296875f) )) * _S231);
}


#line 246
float3 sampleVndfWorld_0(float3 wo_0, float3 n_10, float alpha_1, float u1_2, float u2_2)
{
    thread float3 t_7;

#line 248
    thread float3 b_5;
    basis_0(n_10, &t_7, &b_5);

    float3 vh_0 = normalize(float3(alpha_1 * dot(wo_0, t_7), alpha_1 * dot(wo_0, b_5), max(dot(wo_0, n_10), 9.9999997473787516e-05f)));
    float _S232 = vh_0.x;

#line 252
    float _S233 = vh_0.y;

#line 252
    float lensq_0 = _S232 * _S232 + _S233 * _S233;

#line 252
    float3 t1_0;
    if(lensq_0 > 0.0f)
    {

#line 253
        t1_0 = float3(- _S233, _S232, 0.0f) * float3(rsqrt(lensq_0)) ;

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
    float _S234 = 1.0f - a_3 * a_3;

#line 260
    float bs_0 = (1.0f - s_5) * sqrt(max(_S234, 0.0f)) + s_5 * (r_4 * sin(phi_2));
    float3 nh_0 = float3(a_3)  * t1_0 + float3(bs_0)  * cross(vh_0, t1_0) + float3(sqrt(max(0.0f, _S234 - bs_0 * bs_0)))  * vh_0;
    float3 hL_0 = normalize(float3(alpha_1 * nh_0.x, alpha_1 * nh_0.y, max(0.0f, nh_0.z)));
    return normalize(t_7 * float3(hL_0.x)  + b_5 * float3(hL_0.y)  + n_10 * float3(hL_0.z) );
}


#line 869
float dispersiveIor_0(float ior_0, float dispersion_0, float u_3)
{
    float lam_0 = 660.0f - 220.0f * u_3;

    return max(ior_0 + (ior_0 - 1.0f) * 0.05000000074505806f * dispersion_0 * ((1.0f / (lam_0 * lam_0) - 3.35317099597887136e-06f) / 1.91029403140419163e-06f), 1.0010000467300415f);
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


#line 878
float3 traceSpecularChain_0(float3 curOrg_0, float3 curDir_0, float3 thr_0, float3 camOrg_7, float baseCell_7, bool useHashCache_2, uint seed_5, float lambda_0, KernelContext_0 thread* kernelContext_21)
{

#line 886
    bool cacheHit_1;

    if(kernelContext_21->params_0[7U] > 0U)
    {

#line 888
        cacheHit_1 = kernelContext_21->params_0[8U] > 0U;

#line 888
    }
    else
    {

#line 888
        cacheHit_1 = false;

#line 888
    }

#line 888
    float _S235 = pf_0(14U, kernelContext_21);

#line 888
    float _S236 = pf_0(15U, kernelContext_21);

#line 888
    float _S237 = pf_0(16U, kernelContext_21);
    float3 _S238 = float3(_S235, _S236, _S237);

    bool _S239 = kernelContext_21->params_0[9U] != 0U;

#line 891
    float3 hitP_4 = curDir_0;

#line 891
    uint bounce_0 = 0U;

#line 891
    float3 bgInc_0 = curOrg_0;

#line 891
    float3 _S240 = thr_0;
    for(;;)
    {

#line 892
        if(bounce_0 < 8U)
        {
        }
        else
        {

#line 892
            break;
        }
        thread RayDesc_0 ray_4;
        (&ray_4)->Origin_0 = bgInc_0;
        (&ray_4)->Direction_0 = hitP_4;
        (&ray_4)->TMin_0 = 0.0f;
        (&ray_4)->TMax_0 = 1.00000001504746622e+30f;
        thread raytracing::intersection_query<raytracing::triangle_data, raytracing::instancing> q_4;
        (&q_4)->reset({ (ray_4.Origin_0), (ray_4.Direction_0), (ray_4.TMin_0), (ray_4.TMax_0) }, (kernelContext_21->scene_0), (12U), _slang_ray_flags_to_intersection_params((1U)));
        for(;;)
        {

#line 901
            bool _S241 = ((&q_4)->next());

#line 901
            if(_S241)
            {
            }
            else
            {

#line 901
                break;
            }

#line 901
        }

        uint _S242 = (_slang_committed_intersection_type_to_uint((&q_4)->get_committed_intersection_type()));

#line 903
        if(_S242 != 1U)
        {

#line 904
            if(cacheHit_1)
            {

#line 904
                float3 _S243 = envRadiance_0(hitP_4, kernelContext_21);

#line 904
                hitP_4 = _S243;

#line 904
            }
            else
            {

#line 904
                hitP_4 = _S238;

#line 904
            }

#line 904
            return _S240 * hitP_4;
        }
        uint instIdx_5 = ((&q_4)->get_committed_instance_id());
        uint prim_3 = ((&q_4)->get_committed_primitive_id());
        float2 bary_3 = ((&q_4)->get_committed_triangle_barycentric_coord());

#line 908
        bool _S244;
        if(_S239)
        {

#line 909
            float _S245 = opacityAtGi_0(instIdx_5, prim_3, bary_3, kernelContext_21);


            if(_S245 < 0.05000000074505806f)
            {

#line 912
                _S244 = true;

#line 912
            }
            else
            {

#line 912
                if(_S245 < 0.99000000953674316f)
                {

#line 912
                    _S244 = (hash01_0(seed_5 + 401U + bounce_0 * 53U)) > _S245;

#line 912
                }
                else
                {

#line 912
                    _S244 = false;

#line 912
                }

#line 912
            }

#line 912
            if(_S244)
            {
                float _S246 = ((&q_4)->get_committed_distance());

#line 914
                bgInc_0 = bgInc_0 + hitP_4 * float3((_S246 + 0.0010000000474974513f)) ;
                bounce_0 = bounce_0 + 1U;

#line 892
                continue;
            }

#line 909
        }

#line 918
        uint inst_3 = instIdx_5 * 16U;
        uint vo_2 = kernelContext_21->instances_0[inst_3];
        uint tri_2 = kernelContext_21->instances_0[inst_3 + 1U] + 3U * prim_3;
        uint mi_2 = kernelContext_21->instances_0[inst_3 + 2U] * 44U;

        uint i0_1 = kernelContext_21->indices_0[tri_2] + vo_2;
        uint i1_1 = kernelContext_21->indices_0[tri_2 + 1U] + vo_2;
        uint i2_1 = kernelContext_21->indices_0[tri_2 + 2U] + vo_2;

#line 925
        InstXform_0 _S247 = loadInstXform_0(inst_3 + 4U, kernelContext_21);

#line 925
        float3 _S248 = vertexPos_0(i0_1, kernelContext_21);

#line 925
        thread InstXform_0 _S249 = _S247;

#line 925
        float3 _S250 = xformPoint_0(&_S249, _S248);

#line 925
        float3 _S251 = vertexPos_0(i1_1, kernelContext_21);

#line 925
        thread InstXform_0 _S252 = _S247;

#line 925
        float3 _S253 = xformPoint_0(&_S252, _S251);

#line 925
        float3 _S254 = vertexPos_0(i2_1, kernelContext_21);

#line 925
        thread InstXform_0 _S255 = _S247;

#line 925
        float3 _S256 = xformPoint_0(&_S255, _S254);

#line 930
        float b1_2 = bary_3.x;
        float b2_2 = bary_3.y;
        float b0_1 = 1.0f - b1_2 - b2_2;

#line 932
        float3 _S257 = float3(b0_1) ;

#line 932
        float3 _S258 = float3(b1_2) ;

#line 932
        float3 _S259 = float3(b2_2) ;
        float3 hitP_5 = _S257 * _S250 + _S258 * _S253 + _S259 * _S256;

        float3 ng_2 = normalize(cross(_S253 - _S250, _S256 - _S250));
        bool outside_1 = (dot(ng_2, hitP_4)) <= 0.0f;

#line 936
        float3 ngFace_0;
        if(outside_1)
        {

#line 937
            ngFace_0 = ng_2;

#line 937
        }
        else
        {

#line 937
            ngFace_0 = - ng_2;

#line 937
        }

#line 937
        float3 _S260 = vertexNormal_0(i0_1, kernelContext_21);

#line 937
        float3 _S261 = vertexNormal_0(i1_1, kernelContext_21);

#line 937
        float3 _S262 = vertexNormal_0(i2_1, kernelContext_21);

#line 942
        float3 nsObj_1 = _S257 * _S260 + _S258 * _S261 + _S259 * _S262;
        float3 _S263 = float3(0.0f) ;


        bool hasSmooth_0 = (dot(nsObj_1, nsObj_1)) > 9.999999960041972e-13f;

#line 946
        float3 ns_2;

#line 946
        float3 wn0_0;

#line 946
        float3 wn1_0;

#line 946
        float3 wn2_0;
        if(hasSmooth_0)
        {

#line 947
            thread InstXform_0 _S264 = _S247;

#line 947
            NormalXform_0 _S265 = makeNormalXform_0(&_S264);

#line 947
            thread NormalXform_0 _S266 = _S265;

#line 947
            float3 _S267 = xformNormal_0(&_S266, _S260);

#line 947
            thread NormalXform_0 _S268 = _S265;

#line 947
            float3 _S269 = xformNormal_0(&_S268, _S261);

#line 947
            thread NormalXform_0 _S270 = _S265;

#line 947
            float3 _S271 = xformNormal_0(&_S270, _S262);

#line 953
            float3 ns_3 = normalize(_S257 * _S267 + _S258 * _S269 + _S259 * _S271);
            if((dot(ns_3, ng_2)) < 0.0f)
            {

#line 954
                ns_2 = - ns_3;

#line 954
            }
            else
            {

#line 954
                ns_2 = ns_3;

#line 954
            }

#line 954
            wn0_0 = _S267;

#line 954
            wn1_0 = _S269;

#line 954
            wn2_0 = _S271;

#line 947
        }
        else
        {

#line 947
            ns_2 = ng_2;

#line 947
            wn0_0 = _S263;

#line 947
            wn1_0 = _S263;

#line 947
            wn2_0 = _S263;

#line 947
        }

#line 947
        float3 nFace_0;

#line 957
        if(outside_1)
        {

#line 957
            nFace_0 = ns_2;

#line 957
        }
        else
        {

#line 957
            nFace_0 = - ns_2;

#line 957
        }

        float3 hitAlb_4 = float3(kernelContext_21->materials_0[mi_2], kernelContext_21->materials_0[mi_2 + 1U], kernelContext_21->materials_0[mi_2 + 2U]);
        float3 hitEm_4 = float3(kernelContext_21->materials_0[mi_2 + 3U], kernelContext_21->materials_0[mi_2 + 4U], kernelContext_21->materials_0[mi_2 + 5U]);
        float hitMetal_4 = kernelContext_21->materials_0[mi_2 + 6U];
        float hitRough_0 = kernelContext_21->materials_0[mi_2 + 7U];
        uint texBase_1 = uint(kernelContext_21->materials_0[mi_2 + 10U]);
        uint texMR_1 = uint(kernelContext_21->materials_0[mi_2 + 11U]);
        uint texEm_1 = uint(kernelContext_21->materials_0[mi_2 + 12U]);
        bool _S272 = texBase_1 > 0U;

#line 966
        if(_S272)
        {

#line 966
            _S244 = true;

#line 966
        }
        else
        {

#line 966
            _S244 = texMR_1 > 0U;

#line 966
        }

#line 966
        bool _S273;

#line 966
        if(_S244)
        {

#line 966
            _S273 = true;

#line 966
        }
        else
        {

#line 966
            _S273 = texEm_1 > 0U;

#line 966
        }

#line 966
        float3 hitAlb_5;

#line 966
        float3 hitEm_5;

#line 966
        float hitMetal_5;

#line 966
        float hitRough_1;

#line 966
        if(_S273)
        {
            uint _S274 = 8U * i0_1;
            uint _S275 = 8U * i1_1;
            uint _S276 = 8U * i2_1;
            float2 uv_2 = float2(b0_1)  * float2(kernelContext_21->uvs_0[_S274], kernelContext_21->uvs_0[_S274 + 1U]) + float2(b1_2)  * float2(kernelContext_21->uvs_0[_S275], kernelContext_21->uvs_0[_S275 + 1U]) + float2(b2_2)  * float2(kernelContext_21->uvs_0[_S276], kernelContext_21->uvs_0[_S276 + 1U]);
            if(_S272)
            {

#line 972
                hitAlb_5 = hitAlb_4 * (((&kernelContext_21->texHeap_0->textures_0)->data_0[texBase_1 - 1U]).sample((kernelContext_21->texHeap_0->linearSampler_0), (uv_2), level((2.0f)))).xyz;

#line 972
            }
            else
            {

#line 972
                hitAlb_5 = hitAlb_4;

#line 972
            }

#line 978
            if(texMR_1 > 0U)
            {


                float2 hRM_0 = (((&kernelContext_21->texHeap_0->textures_0)->data_0[texMR_1 - 1U]).sample((kernelContext_21->texHeap_0->linearSampler_0), (uv_2), level((2.0f)))).yz;
                float hitRough_2 = hitRough_0 * hRM_0.x;

#line 983
                hitMetal_5 = hitMetal_4 * hRM_0.y;

#line 983
                hitRough_1 = hitRough_2;

#line 978
            }
            else
            {

#line 978
                hitMetal_5 = hitMetal_4;

#line 978
                hitRough_1 = hitRough_0;

#line 978
            }

#line 986
            if(texEm_1 > 0U)
            {

#line 986
                hitEm_5 = hitEm_4 * (((&kernelContext_21->texHeap_0->textures_0)->data_0[texEm_1 - 1U]).sample((kernelContext_21->texHeap_0->linearSampler_0), (uv_2), level((2.0f)))).xyz;

#line 986
            }
            else
            {

#line 986
                hitEm_5 = hitEm_4;

#line 986
            }

#line 966
        }
        else
        {

#line 966
            hitMetal_5 = hitMetal_4;

#line 966
            hitRough_1 = hitRough_0;

#line 966
            hitAlb_5 = hitAlb_4;

#line 966
            hitEm_5 = hitEm_4;

#line 966
        }

#line 993
        float hitTrans_0 = kernelContext_21->materials_0[mi_2 + 8U];
        float _S277 = max(kernelContext_21->materials_0[mi_2 + 9U], 1.0010000467300415f);
        float hitDisp_0 = kernelContext_21->materials_0[mi_2 + 21U];

#line 995
        bool _S278;
        if(lambda_0 >= 0.0f)
        {

#line 996
            _S278 = hitDisp_0 > 9.9999997473787516e-05f;

#line 996
        }
        else
        {

#line 996
            _S278 = false;

#line 996
        }

#line 996
        float hitIor_0;

#line 996
        if(_S278)
        {

#line 996
            hitIor_0 = dispersiveIor_0(_S277, hitDisp_0, lambda_0);

#line 996
        }
        else
        {

#line 996
            hitIor_0 = _S277;

#line 996
        }

        uint bSeed_0 = seed_5 + bounce_0 * 97U;

#line 998
        bool _S279;


        if(hitTrans_0 > 0.0099999997764825821f)
        {

#line 1001
            _S279 = (hash01_0(bSeed_0 + 19U)) < (hitTrans_0 * (1.0f - hitMetal_5));

#line 1001
        }
        else
        {

#line 1001
            _S279 = false;

#line 1001
        }

#line 1001
        bool _S280;

#line 1001
        float3 hHit_0;

#line 1001
        float3 hHit_1;

#line 1001
        float3 refl_0;

#line 1001
        float eta_1;

#line 1001
        if(_S279)
        {
            if(outside_1)
            {

#line 1003
                eta_1 = hitIor_0;

#line 1003
            }
            else
            {

#line 1003
                eta_1 = 1.0f / hitIor_0;

#line 1003
            }
            float3 woHit_0 = - hitP_4;
            float _S281 = max(hitRough_1 * hitRough_1, 0.0010000000474974513f);

            if(hitRough_1 > 0.019999999552965164f)
            {

#line 1007
                hHit_0 = sampleVndfWorld_0(woHit_0, nFace_0, _S281, hash01_0(bSeed_0 + 31U), hash01_0(bSeed_0 + 47U));

#line 1007
            }
            else
            {

#line 1007
                hHit_0 = nFace_0;

#line 1007
            }

            if((dot(woHit_0, hHit_0)) <= 0.0f)
            {

#line 1009
                hHit_1 = nFace_0;

#line 1009
            }
            else
            {

#line 1009
                hHit_1 = hHit_0;

#line 1009
            }

            float _S282 = max(dot(woHit_0, hHit_1), 9.9999997473787516e-05f);
            float fHit_0 = fresnelDielectric_0(_S282, eta_1);
            float rHit_0 = 1.0f / eta_1;
            float _S283 = rHit_0 * rHit_0;

#line 1014
            float kHit_0 = 1.0f - _S283 * (1.0f - _S282 * _S282);

            if(kHit_0 <= 0.0f)
            {

#line 1016
                _S280 = true;

#line 1016
            }
            else
            {

#line 1016
                _S280 = (hash01_0(bSeed_0 + 67U)) < fHit_0;

#line 1016
            }

#line 1016
            float3 _S284;

#line 1016
            float3 _S285;

#line 1016
            if(_S280)
            {
                float3 refl_1 = normalize(reflect(hitP_4, hHit_1));
                if((dot(refl_1, ngFace_0)) <= 0.0f)
                {

#line 1019
                    refl_0 = normalize(reflect(hitP_4, ngFace_0));

#line 1019
                }
                else
                {

#line 1019
                    refl_0 = refl_1;

#line 1019
                }

#line 1019
                _S284 = hitP_5 + ngFace_0 * float3(0.0010000000474974513f) ;

#line 1019
                _S285 = _S240;

#line 1016
            }
            else
            {

#line 1026
                float3 _S286 = - woHit_0 * float3(rHit_0) ;

#line 1026
                float3 refr_0 = normalize(_S286 + float3((rHit_0 * _S282 - sqrt(kHit_0)))  * hHit_1);
                if((dot(refr_0, ngFace_0)) >= 0.0f)
                {
                    float _S287 = max(dot(woHit_0, ngFace_0), 9.9999997473787516e-05f);
                    float kG_0 = 1.0f - _S283 * (1.0f - _S287 * _S287);
                    if(kG_0 <= 0.0f)
                    {

                        float3 _S288 = hitP_5 + ngFace_0 * float3(0.0010000000474974513f) ;

#line 1034
                        hitP_4 = normalize(reflect(hitP_4, ngFace_0));

#line 1034
                        bgInc_0 = _S288;
                        bounce_0 = bounce_0 + 1U;

#line 892
                        continue;
                    }

#line 892
                    refl_0 = normalize(_S286 + float3((rHit_0 * _S287 - sqrt(kG_0)))  * ngFace_0);

#line 1027
                }
                else
                {

#line 1027
                    refl_0 = refr_0;

#line 1027
                }

#line 1041
                float3 _S289 = _S240 * (hitAlb_5 * float3(_S283) );

#line 1041
                _S284 = hitP_5 - ngFace_0 * float3(0.0010000000474974513f) ;

#line 1041
                _S285 = _S289;

#line 1016
            }

#line 1016
            hitP_4 = refl_0;

#line 1016
            bgInc_0 = _S284;

#line 1016
            _S240 = _S285;

#line 1043
            bounce_0 = bounce_0 + 1U;

#line 892
            continue;
        }

#line 1047
        if(hitMetal_5 > 0.69999998807907104f)
        {

#line 1047
            _S280 = hitRough_1 < 0.34999999403953552f;

#line 1047
        }
        else
        {

#line 1047
            _S280 = false;

#line 1047
        }

#line 1047
        bool _S290;

#line 1047
        if(_S280)
        {

#line 1047
            _S290 = bounce_0 < 7U;

#line 1047
        }
        else
        {

#line 1047
            _S290 = false;

#line 1047
        }

#line 1047
        if(_S290)
        {
            float3 woHit_1 = - hitP_4;
            float _S291 = max(hitRough_1 * hitRough_1, 0.0010000000474974513f);
            bool _S292 = hitRough_1 > 0.019999999552965164f;
            if(_S292)
            {

#line 1052
                hHit_0 = sampleVndfWorld_0(woHit_1, nFace_0, _S291, hash01_0(bSeed_0 + 31U), hash01_0(bSeed_0 + 47U));

#line 1052
            }
            else
            {

#line 1052
                hHit_0 = nFace_0;

#line 1052
            }

            float3 refl_2 = normalize(reflect(hitP_4, hHit_0));
            if((dot(refl_2, ngFace_0)) <= 0.0f)
            {

#line 1055
                hHit_1 = normalize(reflect(hitP_4, ngFace_0));

#line 1055
            }
            else
            {

#line 1055
                hHit_1 = refl_2;

#line 1055
            }

            float _S293 = max(dot(hHit_1, nFace_0), 9.9999997473787516e-05f);
            if(_S292)
            {

#line 1058
                eta_1 = G1_0(_S293, _S291);

#line 1058
            }
            else
            {

#line 1058
                eta_1 = 1.0f;

#line 1058
            }

#line 1058
            bool _S294;
            if(kernelContext_21->params_0[10U] != 0U)
            {

#line 1059
                _S294 = _S292;

#line 1059
            }
            else
            {

#line 1059
                _S294 = false;

#line 1059
            }
            if(_S294)
            {

#line 1060
                float _S295 = ggxAlbedo_0(max(dot(woHit_1, nFace_0), 9.9999997473787516e-05f), _S291, kernelContext_21);

#line 1060
                refl_0 = float3(1.0f)  + hitAlb_5 * float3((1.0f / max(_S295, 0.05000000074505806f) - 1.0f)) ;

#line 1060
            }
            else
            {

#line 1060
                refl_0 = float3(1.0f) ;

#line 1060
            }

            float3 _S296 = _S240 * (schlick_0(hitAlb_5, max(dot(woHit_1, hHit_0), 0.0f)) * float3(eta_1)  * refl_0);

            float3 _S297 = hitP_5 + ngFace_0 * float3(0.0010000000474974513f) ;

#line 1064
            hitP_4 = hHit_1;

#line 1064
            bgInc_0 = _S297;

#line 1064
            _S240 = _S296;
            bounce_0 = bounce_0 + 1U;

#line 892
            continue;
        }

#line 1070
        if(hasSmooth_0)
        {

#line 1070
            hitP_4 = shadingPointOffset_0(hitP_5, _S250, _S253, _S256, wn0_0, wn1_0, wn2_0, b1_2, b2_2, ngFace_0);

#line 1070
        }
        else
        {

#line 1070
            hitP_4 = hitP_5;

#line 1070
        }



        thread float3 cachedIndirect_2 = _S263;
        float2 hj_0 = float2(hash01_0(bSeed_0 + 61U), hash01_0(bSeed_0 + 67U));
        if(useHashCache_2)
        {

#line 1076
            bool _S298 = hashQuery_0(hitP_4, nFace_0, camOrg_7, baseCell_7, hj_0, &cachedIndirect_2, kernelContext_21);

#line 1076
            cacheHit_1 = _S298;

#line 1076
        }
        else
        {

#line 1076
            cacheHit_1 = false;

#line 1076
        }
        bool _S299 = !cacheHit_1;

#line 1077
        if(_S299)
        {

#line 1077
            cacheHit_1 = true;

#line 1077
        }
        else
        {

#line 1077
            if(useHashCache_2)
            {

#line 1077
                cacheHit_1 = (hash01_0(bSeed_0 + 71U)) < 0.25f;

#line 1077
            }
            else
            {

#line 1077
                cacheHit_1 = false;

#line 1077
            }

#line 1077
        }

#line 1077
        if(cacheHit_1)
        {

#line 1077
            float3 _S300 = traceRtBounce_0(hitP_4 + ngFace_0 * float3(0.0010000000474974513f) , cosineHemisphere_0(hash01_0(bSeed_0 + 79U), hash01_0(bSeed_0 + 83U), nFace_0), camOrg_7, baseCell_7, useHashCache_2, false, bSeed_0 + 89U, kernelContext_21);

#line 1077
            float _S301 = pf_0(54U, kernelContext_21);

#line 1083
            if(_S301 > 0.0f)
            {
                float l_2 = lum_0(_S300);
                if(l_2 > _S301)
                {

#line 1086
                    bgInc_0 = _S300 * float3((_S301 / l_2)) ;

#line 1086
                }
                else
                {

#line 1086
                    bgInc_0 = _S300;

#line 1086
                }

#line 1083
            }
            else
            {

#line 1083
                bgInc_0 = _S300;

#line 1083
            }

#line 1089
            float3 _S302 = max(bgInc_0, _S263);
            if(useHashCache_2)
            {

#line 1090
                hashDeposit_0(hitP_4, nFace_0, camOrg_7, baseCell_7, _S302, kernelContext_21);

#line 1090
            }

            if(_S299)
            {

#line 1093
                cachedIndirect_2 = _S302;

#line 1092
            }

#line 1077
        }

#line 1077
        float3 _S303 = shadeOpaqueHitIndirect_0(instIdx_5, hitP_4, ngFace_0, nFace_0, hitAlb_5, hitEm_5, hitMetal_5, cachedIndirect_2, true, bSeed_0 + 13U, kernelContext_21);

#line 1095
        return _S240 * _S303;
    }



    return float3(0.0f) ;
}


#line 856
float3 spectralWeight_0(float u_4)
{
    float lam_1 = 660.0f - 220.0f * u_4;
    float dr_0 = (lam_1 - 615.0f) / 42.0f;
    float dv_0 = (lam_1 - 445.0f) / 16.0f;
    float dg_0 = (lam_1 - 540.0f) / 42.0f;
    float db_0 = (lam_1 - 465.0f) / 40.0f;



    return float3((exp(-0.5f * dr_0 * dr_0) + 0.059999998658895493f * exp(-0.5f * dv_0 * dv_0)) * 2.3958141803741455f, exp(-0.5f * dg_0 * dg_0) * 2.1124515533447266f, exp(-0.5f * db_0 * db_0) * 2.9892928600311279f);
}


#line 1226
[[kernel]] void gi_trace(uint3 tid_1 [[thread_position_in_grid]], uint device* params_1 [[buffer(13)]], texture2d<uint, access::sample> curIds_1 [[texture(1)]], texture2d<float, access::sample> curGuide_1 [[texture(0)]], float device* albedoDepth_1 [[buffer(12)]], texture2d<float, access::read_write> texSpecOut_1 [[texture(7)]], float device* materials_1 [[buffer(5)]], texture2d<float, access::read_write> texIndirectOut_1 [[texture(6)]], uint device* lights_1 [[buffer(6)]], float device* curMotion_1 [[buffer(19)]], texture2d<float, access::sample> prevDirect_1 [[texture(2)]], texture2d<float, access::sample> prevIndirect_1 [[texture(3)]], texture2d<float, access::sample> prevSpec_1 [[texture(4)]], texture2d<float, access::sample> prevEmissive_1 [[texture(5)]], metal::raytracing::acceleration_structure<metal::raytracing::instancing> scene_1 [[buffer(1)]], uint device* instances_1 [[buffer(4)]], uint device* indices_1 [[buffer(3)]], float device* uvs_1 [[buffer(10)]], TexHeap_default_0 constant* texHeap_1 [[buffer(0)]], float device* envPixels_1 [[buffer(9)]], float device* positions_1 [[buffer(2)]], float device* vnormals_1 [[buffer(11)]], uint device* hashKeys_1 [[buffer(14)]], float device* hashRadiance_1 [[buffer(16)]], float device* emitCdf_1 [[buffer(8)]], float device* emitters_1 [[buffer(7)]], uint device* hashAccum_1 [[buffer(15)]], float device* beautyOut_1 [[buffer(17)]], float device* lightingOut_1 [[buffer(18)]])
{

#line 1226
    thread KernelContext_0 kernelContext_22;

#line 1226
    (&kernelContext_22)->params_0 = params_1;

#line 1226
    (&kernelContext_22)->curIds_0 = curIds_1;

#line 1226
    (&kernelContext_22)->curGuide_0 = curGuide_1;

#line 1226
    (&kernelContext_22)->albedoDepth_0 = albedoDepth_1;

#line 1226
    (&kernelContext_22)->texSpecOut_0 = texSpecOut_1;

#line 1226
    (&kernelContext_22)->materials_0 = materials_1;

#line 1226
    (&kernelContext_22)->texIndirectOut_0 = texIndirectOut_1;

#line 1226
    (&kernelContext_22)->lights_0 = lights_1;

#line 1226
    (&kernelContext_22)->curMotion_0 = curMotion_1;

#line 1226
    (&kernelContext_22)->prevDirect_0 = prevDirect_1;

#line 1226
    (&kernelContext_22)->prevIndirect_0 = prevIndirect_1;

#line 1226
    (&kernelContext_22)->prevSpec_0 = prevSpec_1;

#line 1226
    (&kernelContext_22)->prevEmissive_0 = prevEmissive_1;

#line 1226
    (&kernelContext_22)->scene_0 = scene_1;

#line 1226
    (&kernelContext_22)->instances_0 = instances_1;

#line 1226
    (&kernelContext_22)->indices_0 = indices_1;

#line 1226
    (&kernelContext_22)->uvs_0 = uvs_1;

#line 1226
    (&kernelContext_22)->texHeap_0 = texHeap_1;

#line 1226
    (&kernelContext_22)->envPixels_0 = envPixels_1;

#line 1226
    (&kernelContext_22)->positions_0 = positions_1;

#line 1226
    (&kernelContext_22)->vnormals_0 = vnormals_1;

#line 1226
    (&kernelContext_22)->hashKeys_0 = hashKeys_1;

#line 1226
    (&kernelContext_22)->hashRadiance_0 = hashRadiance_1;

#line 1226
    (&kernelContext_22)->emitCdf_0 = emitCdf_1;

#line 1226
    (&kernelContext_22)->emitters_0 = emitters_1;

#line 1226
    (&kernelContext_22)->hashAccum_0 = hashAccum_1;

#line 1226
    (&kernelContext_22)->beautyOut_0 = beautyOut_1;

#line 1226
    (&kernelContext_22)->lightingOut_0 = lightingOut_1;

    uint w_5 = params_1[0U];
    uint h_5 = params_1[1U];
    uint _S304 = tid_1.x;

#line 1230
    bool useSS_0;

#line 1230
    if(_S304 >= w_5)
    {

#line 1230
        useSS_0 = true;

#line 1230
    }
    else
    {

#line 1230
        useSS_0 = (tid_1.y) >= h_5;

#line 1230
    }

#line 1230
    if(useSS_0)
    {

#line 1231
        return;
    }
    uint2 _S305 = tid_1.xy;

#line 1233
    int2 _S306 = int2(_S305);
    int3 _S307 = int3(_S306, int(0));

#line 1234
    uint2 hid_0 = (((&kernelContext_22)->curIds_0).read(vec<uint,2>(((_S307)).xy), uint(((_S307)).z)).xy);
    uint _S308 = hid_0.x;

#line 1235
    if(_S308 == 0U)
    {

#line 1236
        return;
    }
    uint _S309 = tid_1.y;

#line 1238
    uint pixel_0 = _S309 * w_5 + _S304;
    float4 guide_0 = (((&kernelContext_22)->curGuide_0).read(vec<uint,2>(((_S307)).xy), uint(((_S307)).z)));


    uint _S310 = 4U * pixel_0;

#line 1242
    float depth_1 = (&kernelContext_22)->albedoDepth_0[_S310 + 3U];
    if(depth_1 <= 9.9999997473787516e-06f)
    {

#line 1244
        return;
    }
    uint _S311 = max((&kernelContext_22)->params_0[48U], 1U);
    uint _S312 = max((&kernelContext_22)->params_0[49U], 1U);

#line 1247
    float _S313 = pf_0(2U, &kernelContext_22);

    bool isOrtho_3 = ((&kernelContext_22)->params_0[58U] & 1U) != 0U;

#line 1249
    float _S314 = pf_0(59U, &kernelContext_22);

#line 1249
    float pixelAspect_0;
    if(_S314 > 0.0f)
    {

#line 1250
        float _S315 = pf_0(59U, &kernelContext_22);

#line 1250
        pixelAspect_0 = _S315;

#line 1250
    }
    else
    {

#line 1250
        pixelAspect_0 = 1.0f;

#line 1250
    }
    float aspect_4 = float(_S311) / float(_S312) * pixelAspect_0;

#line 1251
    float _S316 = pf_0(50U, &kernelContext_22);

#line 1251
    float _S317 = pf_0(51U, &kernelContext_22);

    if(_S311 == w_5)
    {

#line 1253
        useSS_0 = _S312 == h_5;

#line 1253
    }
    else
    {

#line 1253
        useSS_0 = false;

#line 1253
    }

#line 1253
    uint2 vbufCoord_0;
    if(useSS_0)
    {

#line 1254
        vbufCoord_0 = _S305;

#line 1254
    }
    else
    {

#line 1256
        uint _S318 = (_S304 * 2U + 1U) * _S311 / (2U * w_5);

#line 1256
        uint _S319 = min(_S318, _S311 - 1U);
        uint _S320 = (_S309 * 2U + 1U) * _S312 / (2U * h_5);

#line 1257
        vbufCoord_0 = uint2(_S319, min(_S320, _S312 - 1U));

#line 1254
    }



    float2 pxRay_0 = float2(float(vbufCoord_0.x) + 0.5f - _S316, float(vbufCoord_0.y) + 0.5f - _S317);

#line 1258
    float _S321 = pf_0(24U, &kernelContext_22);

#line 1258
    float _S322 = pf_0(28U, &kernelContext_22);

#line 1258
    float _S323 = pf_0(32U, &kernelContext_22);
    float3 camOrg_8 = float3(_S321, _S322, _S323);
    thread float3 rayOrg_0;

#line 1260
    thread float3 camDir_1;

#line 1260
    float3 _S324 = pixelRay_0(pxRay_0, _S311, _S312, _S313, aspect_4, isOrtho_3, &rayOrg_0, &camDir_1, &kernelContext_22);


    float3 p_4 = rayOrg_0 + _S324 * float3((depth_1 / max(- camDir_1.z, 9.9999997473787516e-05f))) ;
    float3 wo_1 = - _S324;
    float3 n_11 = normalize(guide_0.xyz);

#line 1265
    float3 n_12;
    if((dot(wo_1, n_11)) < 0.0f)
    {

#line 1266
        n_12 = - n_11;

#line 1266
    }
    else
    {

#line 1266
        n_12 = n_11;

#line 1266
    }


    float3 albedo_1 = float3((&kernelContext_22)->albedoDepth_0[_S310], (&kernelContext_22)->albedoDepth_0[_S310 + 1U], (&kernelContext_22)->albedoDepth_0[_S310 + 2U]);

    uint mi_3 = (hid_0.y - 1U) * 44U;
    float4 _S325 = (((&kernelContext_22)->texSpecOut_0).read(vec<uint,2>(((_S306)).xy)));
    float _S326 = (&kernelContext_22)->materials_0[mi_3 + 6U];
    float _S327 = (&kernelContext_22)->materials_0[mi_3 + 7U];
    float _S328 = _S325.w;

#line 1275
    float rough_0;

#line 1275
    float metallic_0;

#line 1275
    if(_S328 >= 0.0f)
    {
        uint code_0 = uint(round(_S328));
        float sr_0 = float(code_0 & 63U) * 0.01587301678955555f;

        float _S329 = float((code_0 >> 6U) & 31U) * 0.032258063554763794f;

#line 1280
        rough_0 = sr_0 * sr_0;

#line 1280
        metallic_0 = _S329;

#line 1275
    }
    else
    {

#line 1275
        rough_0 = _S327;

#line 1275
        metallic_0 = _S326;

#line 1275
    }

#line 1282
    float transmission_0 = (&kernelContext_22)->materials_0[mi_3 + 8U];
    float _S330 = max((&kernelContext_22)->materials_0[mi_3 + 9U], 1.0010000467300415f);
    float dispersion_1 = (&kernelContext_22)->materials_0[mi_3 + 21U];
    float coat_0 = (&kernelContext_22)->materials_0[mi_3 + 15U];
    float coatRough_0 = (&kernelContext_22)->materials_0[mi_3 + 16U];
    float volDensity_0 = (&kernelContext_22)->materials_0[mi_3 + 31U];
    float4 _S331 = (((&kernelContext_22)->texIndirectOut_0).read(vec<uint,2>(((_S306)).xy)));
    float giW_0 = _S331.w;

    uint giFlags_0 = (&kernelContext_22)->params_0[52U];
    if((giFlags_0 & 1U) != 0U)
    {

#line 1292
        useSS_0 = (&kernelContext_22)->params_0[55U] != 0U;

#line 1292
    }
    else
    {

#line 1292
        useSS_0 = false;

#line 1292
    }
    bool useSpec_0 = (giFlags_0 & 2U) != 0U;
    bool useCache_0 = (giFlags_0 & 4U) != 0U;
    bool useAo_0 = (giFlags_0 & 8U) != 0U;

#line 1295
    float _S332 = pf_0(53U, &kernelContext_22);
    float _S333 = max(_S332, 0.019999999552965164f);

#line 1296
    float _S334 = pf_0(54U, &kernelContext_22);

#line 1296
    float _S335 = pf_0(56U, &kernelContext_22);

    float _S336 = max(_S335, 0.05000000074505806f);

#line 1298
    float _S337 = pf_0(57U, &kernelContext_22);
    float aoStrength_1 = clamp(_S337, 0.0f, 2.0f);
    bool multiscatter_0 = (&kernelContext_22)->params_0[10U] != 0U;

    uint frameIdx_0 = (&kernelContext_22)->params_0[4U];
    uint seed_6 = ((pixel_0 * 747796405U) ^ (frameIdx_0 * 2654435761U)) ^ 1337U;
    float3 giOrigin_0 = p_4 + n_12 * float3(max(_S333 * 0.05000000074505806f, 0.0020000000949949026f)) ;

    float _S338 = max(dot(wo_1, n_12), 9.9999997473787516e-05f);
    float _S339 = max(rough_0 * rough_0, 0.0010000000474974513f);
    float _S340 = max(coatRough_0 * coatRough_0, 0.0010000000474974513f);
    float fSel_0 = fresnelDielectric_0(_S338, _S330);

#line 1309
    bool willTraceSpec_0;
    if(multiscatter_0)
    {

#line 1310
        willTraceSpec_0 = transmission_0 < 1.0f;

#line 1310
    }
    else
    {

#line 1310
        willTraceSpec_0 = false;

#line 1310
    }

#line 1310
    float fSelEval_0;
    if(willTraceSpec_0)
    {

#line 1311
        float _S341 = ggxAlbedo_0(_S338, _S339, &kernelContext_22);

#line 1311
        fSelEval_0 = fSel_0 * _S341;

#line 1311
    }
    else
    {

#line 1311
        fSelEval_0 = fSel_0;

#line 1311
    }

    float coatP_0 = coat_0 * fresnelDielectric_0(_S338, 1.5f);
    if(multiscatter_0)
    {

#line 1314
        willTraceSpec_0 = coat_0 > 0.0f;

#line 1314
    }
    else
    {

#line 1314
        willTraceSpec_0 = false;

#line 1314
    }

#line 1314
    float coatAtten_0;
    if(willTraceSpec_0)
    {

#line 1315
        float _S342 = ggxAlbedo_0(_S338, _S340, &kernelContext_22);

#line 1315
        coatAtten_0 = coatP_0 * _S342;

#line 1315
    }
    else
    {

#line 1315
        coatAtten_0 = coatP_0;

#line 1315
    }

    if(useSpec_0)
    {

#line 1317
        if(rough_0 < 0.44999998807907104f)
        {

#line 1317
            willTraceSpec_0 = true;

#line 1317
        }
        else
        {

#line 1317
            willTraceSpec_0 = metallic_0 > 0.25f;

#line 1317
        }

#line 1317
        if(willTraceSpec_0)
        {

#line 1317
            willTraceSpec_0 = true;

#line 1317
        }
        else
        {

#line 1317
            willTraceSpec_0 = coat_0 > 0.10000000149011612f;

#line 1317
        }

#line 1317
        if(willTraceSpec_0)
        {

#line 1317
            willTraceSpec_0 = true;

#line 1317
        }
        else
        {

#line 1317
            willTraceSpec_0 = transmission_0 > 0.0099999997764825821f;

#line 1317
        }

#line 1317
    }
    else
    {

#line 1317
        willTraceSpec_0 = false;

#line 1317
    }
    float _S343 = 1.0f - metallic_0;

#line 1318
    float _S344 = 1.0f - coatAtten_0;

#line 1318
    float kD_0 = _S343 * (1.0f - transmission_0) * (1.0f - fSelEval_0) * _S344;


    float3 diffBrdfWeight_0 = float3(kD_0)  * albedo_1;

#line 1321
    bool ssrHit_0;
    if(!willTraceSpec_0)
    {

#line 1322
        ssrHit_0 = transmission_0 < 0.0099999997764825821f;

#line 1322
    }
    else
    {

#line 1322
        ssrHit_0 = false;

#line 1322
    }

#line 1322
    float3 diffBrdfWeight_1;

#line 1322
    if(ssrHit_0)
    {

#line 1322
        diffBrdfWeight_1 = diffBrdfWeight_0 + float3((_S343 * fSelEval_0 * _S344)) ;

#line 1322
    }
    else
    {

#line 1322
        diffBrdfWeight_1 = diffBrdfWeight_0;

#line 1322
    }

#line 1327
    float3 _S345 = float3(0.0f) ;
    float3 _S346 = float3(0.0010000000474974513f) ;

#line 1328
    if(any(diffBrdfWeight_1 > _S346))
    {

#line 1328
        ssrHit_0 = giW_0 > 0.0010000000474974513f;

#line 1328
    }
    else
    {

#line 1328
        ssrHit_0 = false;

#line 1328
    }

#line 1328
    if(ssrHit_0)
    {

#line 1328
        ssrHit_0 = volDensity_0 <= 0.0f;

#line 1328
    }
    else
    {

#line 1328
        ssrHit_0 = false;

#line 1328
    }

#line 1328
    float3 indirectDiffuse_0;

#line 1328
    if(ssrHit_0)
    {
        float2 bnDiff_0 = stBlueNoise2_0(_S305, frameIdx_0, 0U);
        float3 wiDiff_0 = cosineHemisphere_0(bnDiff_0.x, bnDiff_0.y, n_12);

        thread float3 incomingDiff_0 = _S345;

        if(useSS_0)
        {

#line 1335
            bool _S347 = screenSpaceTrace_0(giOrigin_0, wiDiff_0, float(w_5), float(h_5), aspect_4, _S313, _S333, false, stBlueNoise2_0(_S305, frameIdx_0, 1U).x, &incomingDiff_0, &kernelContext_22);

#line 1335
            ssrHit_0 = _S347;

#line 1335
        }
        else
        {

#line 1335
            ssrHit_0 = false;

#line 1335
        }

#line 1341
        if(!ssrHit_0)
        {

#line 1341
            float3 _S348 = traceRtBounce_0(giOrigin_0, wiDiff_0, camOrg_8, _S333, useCache_0, false, seed_6 + 17U, &kernelContext_22);

            incomingDiff_0 = _S348;

#line 1341
        }



        incomingDiff_0 = clampFirefly_0(max(incomingDiff_0, _S345), _S334);



        if(useCache_0)
        {

#line 1349
            hashDeposit_0(p_4, n_12, camOrg_8, _S333, incomingDiff_0, &kernelContext_22);

#line 1349
        }

#line 1349
        indirectDiffuse_0 = diffBrdfWeight_1 * incomingDiff_0;

#line 1328
    }
    else
    {

#line 1328
        indirectDiffuse_0 = _S345;

#line 1328
    }

#line 1354
    float sssMat_0 = (&kernelContext_22)->materials_0[mi_3 + 24U];

    if(sssMat_0 > 0.0010000000474974513f)
    {

#line 1356
        ssrHit_0 = kD_0 > 0.0010000000474974513f;

#line 1356
    }
    else
    {

#line 1356
        ssrHit_0 = false;

#line 1356
    }

#line 1356
    if(ssrHit_0)
    {

#line 1356
        ssrHit_0 = giW_0 > 0.0010000000474974513f;

#line 1356
    }
    else
    {

#line 1356
        ssrHit_0 = false;

#line 1356
    }

#line 1356
    if(ssrHit_0)
    {

#line 1356
        ssrHit_0 = volDensity_0 <= 0.0f;

#line 1356
    }
    else
    {

#line 1356
        ssrHit_0 = false;

#line 1356
    }

#line 1356
    float gtao_0;

#line 1356
    float3 hT_0;

#line 1356
    float3 addedSpec_0;

#line 1356
    float3 indirectDiffuse_1;

#line 1356
    uint band_0;

#line 1356
    if(ssrHit_0)
    {

        float3 aSss_0 = clamp(albedo_1, _S346, float3(0.99900001287460327f) );

        float3 sssDiffLen_0 = float3((&kernelContext_22)->materials_0[mi_3 + 25U], (&kernelContext_22)->materials_0[mi_3 + 26U], (&kernelContext_22)->materials_0[mi_3 + 27U]) * rsqrt(max(float3(1.0f)  - (float3(1.0f)  - exp(aSss_0 * (float3(-5.094059944152832f)  + aSss_0 * (float3(2.6118800640106201f)  - aSss_0 * float3(4.3180499076843262f) )))), float3(0.014999999664723873f) )) * float3(1.1499999761581421f) ;
        float _S349 = max(sssDiffLen_0.x, max(sssDiffLen_0.y, sssDiffLen_0.z));
        if(_S349 > 9.9999997473787516e-05f)
        {
            uint targetInst_0 = _S308 - 1U;

#line 1365
            uint _S350 = recvMask_0(targetInst_0, &kernelContext_22);

            uint _S351 = (&kernelContext_22)->params_0[5U];

#line 1367
            band_0 = 0U;
            for(;;)
            {

#line 1368
                if(band_0 < _S351)
                {
                }
                else
                {

#line 1368
                    break;
                }
                uint o_6 = band_0 * 20U;
                uint kind_1 = (&kernelContext_22)->lights_0[o_6];
                if(kind_1 == 3U)
                {

#line 1372
                    ssrHit_0 = true;

#line 1372
                }
                else
                {

#line 1372
                    ssrHit_0 = ((&kernelContext_22)->lights_0[o_6 + 14U] & _S350) == 0U;

#line 1372
                }

#line 1372
                if(ssrHit_0)
                {

#line 1372
                    indirectDiffuse_1 = indirectDiffuse_0;
                    band_0 = band_0 + 1U;

#line 1373
                    indirectDiffuse_0 = indirectDiffuse_1;

#line 1368
                    continue;
                }

#line 1374
                float3 col_1 = float3((as_type<float>(((&kernelContext_22)->lights_0[o_6 + 1U]))), (as_type<float>(((&kernelContext_22)->lights_0[o_6 + 2U]))), (as_type<float>(((&kernelContext_22)->lights_0[o_6 + 3U])))) * float3((as_type<float>(((&kernelContext_22)->lights_0[o_6 + 4U])))) ;
                float3 vec_1 = float3((as_type<float>(((&kernelContext_22)->lights_0[o_6 + 5U]))), (as_type<float>(((&kernelContext_22)->lights_0[o_6 + 6U]))), (as_type<float>(((&kernelContext_22)->lights_0[o_6 + 7U]))));



                if(kind_1 == 1U)
                {

#line 1379
                    hT_0 = - normalize(vec_1);

#line 1379
                    gtao_0 = 1.00000001504746622e+30f;

#line 1379
                    addedSpec_0 = col_1;

#line 1379
                }
                else
                {

#line 1387
                    float3 toL_2 = vec_1 - p_4;
                    float d2_2 = dot(toL_2, toL_2);
                    float dist_3 = sqrt(d2_2);
                    float3 wi_3 = toL_2 / float3(max(dist_3, 9.9999997473787516e-06f)) ;
                    float3 liRad_2 = col_1 / float3(max(d2_2, 9.9999997473787516e-05f)) ;
                    if(kind_1 == 2U)
                    {

                        float att_1 = saturate(dot(float3((as_type<float>(((&kernelContext_22)->lights_0[o_6 + 8U]))), (as_type<float>(((&kernelContext_22)->lights_0[o_6 + 9U]))), (as_type<float>(((&kernelContext_22)->lights_0[o_6 + 10U])))), - wi_3) * (as_type<float>(((&kernelContext_22)->lights_0[o_6 + 11U]))) + (as_type<float>(((&kernelContext_22)->lights_0[o_6 + 12U]))));

#line 1395
                        hT_0 = liRad_2 * float3((att_1 * att_1)) ;

#line 1392
                    }
                    else
                    {

#line 1392
                        hT_0 = liRad_2;

#line 1392
                    }

#line 1378
                    float3 _S352 = hT_0;

#line 1378
                    hT_0 = wi_3;

#line 1378
                    gtao_0 = dist_3;

#line 1378
                    addedSpec_0 = _S352;
                }

#line 1399
                if((dot(n_12, hT_0)) < 0.05000000074505806f)
                {

                    thread RayDesc_0 sr_1;
                    (&sr_1)->Origin_0 = p_4 - n_12 * float3(0.0040000001899898052f) ;
                    (&sr_1)->Direction_0 = hT_0;
                    (&sr_1)->TMin_0 = 0.0f;
                    (&sr_1)->TMax_0 = _S349 * 3.0f;
                    thread raytracing::intersection_query<raytracing::triangle_data, raytracing::instancing> sq_0;
                    (&sq_0)->reset({ (sr_1.Origin_0), (sr_1.Direction_0), (sr_1.TMin_0), (sr_1.TMax_0) }, ((&kernelContext_22)->scene_0), (255U), _slang_ray_flags_to_intersection_params((1U)));
                    for(;;)
                    {

#line 1409
                        bool _S353 = ((&sq_0)->next());

#line 1409
                        if(_S353)
                        {
                        }
                        else
                        {

#line 1409
                            break;
                        }

#line 1409
                    }
                    uint _S354 = (_slang_committed_intersection_type_to_uint((&sq_0)->get_committed_intersection_type()));

#line 1410
                    bool _S355;

#line 1410
                    if(_S354 == 1U)
                    {

#line 1410
                        uint _S356 = ((&sq_0)->get_committed_instance_id());

#line 1410
                        _S355 = _S356 == targetInst_0;

#line 1410
                    }
                    else
                    {

#line 1410
                        _S355 = false;

#line 1410
                    }

#line 1410
                    if(_S355)
                    {
                        float thick_0 = ((&sq_0)->get_committed_distance());
                        if(thick_0 > 0.0040000001899898052f)
                        {
                            uint ei_0 = targetInst_0 * 16U;
                            uint _S357 = (&kernelContext_22)->instances_0[ei_0 + 1U];

#line 1416
                            uint _S358 = ((&sq_0)->get_committed_primitive_id());

#line 1416
                            uint etri_0 = _S357 + 3U * _S358;
                            uint evo_0 = (&kernelContext_22)->instances_0[ei_0];

#line 1417
                            InstXform_0 _S359 = loadInstXform_0(ei_0 + 4U, &kernelContext_22);

#line 1417
                            float3 _S360 = vertexPos_0((&kernelContext_22)->indices_0[etri_0] + evo_0, &kernelContext_22);

#line 1417
                            thread InstXform_0 _S361 = _S359;

#line 1417
                            float3 _S362 = xformPoint_0(&_S361, _S360);

#line 1417
                            float3 _S363 = vertexPos_0((&kernelContext_22)->indices_0[etri_0 + 1U] + evo_0, &kernelContext_22);

#line 1417
                            thread InstXform_0 _S364 = _S359;

#line 1417
                            float3 _S365 = xformPoint_0(&_S364, _S363);

#line 1417
                            float3 _S366 = vertexPos_0((&kernelContext_22)->indices_0[etri_0 + 2U] + evo_0, &kernelContext_22);

#line 1417
                            thread InstXform_0 _S367 = _S359;

#line 1417
                            float3 _S368 = xformPoint_0(&_S367, _S366);

#line 1422
                            float3 nExit_0 = normalize(cross(_S365 - _S362, _S368 - _S362));
                            if((dot(hT_0, nExit_0)) > 0.0f)
                            {

#line 1423
                                float _S369 = shadowTransmittanceGi_0((&sr_1)->Origin_0 + hT_0 * float3(thick_0)  + nExit_0 * float3(0.0030000000260770321f) , hT_0, gtao_0 * 0.99900001287460327f, &kernelContext_22);



                                if(_S369 > 0.0f)
                                {

#line 1427
                                    indirectDiffuse_1 = indirectDiffuse_0 + diffBrdfWeight_0 / float3(3.1415927410125732f)  * float3(sssMat_0)  * exp(float3(- thick_0)  / max(sssDiffLen_0, _S346)) * float3(_S369)  * float3((0.30000001192092896f + 0.69999998807907104f * saturate(dot(nExit_0, hT_0))))  * addedSpec_0;

#line 1427
                                }
                                else
                                {

#line 1427
                                    indirectDiffuse_1 = indirectDiffuse_0;

#line 1427
                                }

#line 1423
                            }
                            else
                            {

#line 1423
                                indirectDiffuse_1 = indirectDiffuse_0;

#line 1423
                            }

#line 1413
                        }
                        else
                        {

#line 1413
                            indirectDiffuse_1 = indirectDiffuse_0;

#line 1413
                        }

#line 1410
                    }
                    else
                    {

#line 1410
                        indirectDiffuse_1 = indirectDiffuse_0;

#line 1410
                    }

#line 1399
                }
                else
                {

#line 1399
                    indirectDiffuse_1 = indirectDiffuse_0;

#line 1399
                }

#line 1368
                band_0 = band_0 + 1U;

#line 1368
                indirectDiffuse_0 = indirectDiffuse_1;

#line 1368
            }

#line 1368
            indirectDiffuse_1 = indirectDiffuse_0;

#line 1363
        }
        else
        {

#line 1363
            indirectDiffuse_1 = indirectDiffuse_0;

#line 1363
        }

#line 1356
    }
    else
    {

#line 1356
        indirectDiffuse_1 = indirectDiffuse_0;

#line 1356
    }

#line 1440
    float effAoStrength_0 = aoStrength_1 * (1.0f - 0.55000001192092896f * clamp(sssMat_0, 0.0f, 1.0f));
    if(useAo_0)
    {

#line 1441
        ssrHit_0 = effAoStrength_0 > 0.0010000000474974513f;

#line 1441
    }
    else
    {

#line 1441
        ssrHit_0 = false;

#line 1441
    }

#line 1441
    if(ssrHit_0)
    {

#line 1441
        ssrHit_0 = giW_0 > 0.0010000000474974513f;

#line 1441
    }
    else
    {

#line 1441
        ssrHit_0 = false;

#line 1441
    }

#line 1441
    if(ssrHit_0)
    {

#line 1441
        ssrHit_0 = volDensity_0 <= 0.0f;

#line 1441
    }
    else
    {

#line 1441
        ssrHit_0 = false;

#line 1441
    }

#line 1441
    if(ssrHit_0)
    {

#line 1441
        ssrHit_0 = transmission_0 < 0.5f;

#line 1441
    }
    else
    {

#line 1441
        ssrHit_0 = false;

#line 1441
    }
    if(ssrHit_0)
    {

#line 1442
        float _S370 = evalGtao_0(_S305, p_4, n_12, depth_1, w_5, h_5, aspect_4, _S313, camOrg_8, _S336, effAoStrength_0, seed_6, &kernelContext_22);

#line 1442
        gtao_0 = _S370;

#line 1442
    }
    else
    {

#line 1442
        gtao_0 = 1.0f;

#line 1442
    }

    bool _S371 = gtao_0 < 0.99900001287460327f;

#line 1444
    if(_S371)
    {

#line 1444
        indirectDiffuse_1 = indirectDiffuse_1 * gtaoMultiBounce_0(gtao_0, albedo_1);

#line 1444
    }

#line 1444
    float3 _S372 = float3(giW_0) ;



    float3 finalInd_0 = _S331.xyz + _S372 * indirectDiffuse_1;
    (&kernelContext_22)->texIndirectOut_0.write(float4(finalInd_0, 0.0f),_S305);

#line 1449
    float effRough_0;



    if(coat_0 > 0.34999999403953552f)
    {

#line 1453
        effRough_0 = min(rough_0, coatRough_0);

#line 1453
    }
    else
    {

#line 1453
        effRough_0 = rough_0;

#line 1453
    }
    float _S373 = max(effRough_0 * effRough_0, 0.0010000000474974513f);

#line 1454
    float specMaxRad_0;
    if(_S334 > 0.0f)
    {

#line 1455
        specMaxRad_0 = _S334 * 4.0f;

#line 1455
    }
    else
    {

#line 1455
        specMaxRad_0 = 0.0f;

#line 1455
    }

#line 1455
    float3 dispSum_0;
    if(willTraceSpec_0)
    {
        float2 bnSpec_0 = stBlueNoise2_0(_S305, frameIdx_0, 2U);

        if(effRough_0 < 0.02500000037252903f)
        {

#line 1460
            hT_0 = n_12;

#line 1460
        }
        else
        {

#line 1460
            hT_0 = sampleVndfWorld_0(wo_1, n_12, _S373, bnSpec_0.x, bnSpec_0.y);

#line 1460
        }

        float3 wiSpec_0 = normalize(reflect(- wo_1, hT_0));
        float wiN_0 = dot(wiSpec_0, n_12);
        if(wiN_0 > 0.0f)
        {
            thread float3 specRad_0 = _S345;

            if(useSS_0)
            {

#line 1468
                useSS_0 = transmission_0 < 0.05000000074505806f;

#line 1468
            }
            else
            {

#line 1468
                useSS_0 = false;

#line 1468
            }

#line 1468
            if(useSS_0)
            {

#line 1468
                bool _S374 = screenSpaceTrace_0(giOrigin_0, wiSpec_0, float(w_5), float(h_5), aspect_4, _S313, _S333, true, stBlueNoise2_0(_S305, frameIdx_0, 3U).x, &specRad_0, &kernelContext_22);

#line 1468
                ssrHit_0 = _S374;

#line 1468
            }
            else
            {

#line 1468
                ssrHit_0 = false;

#line 1468
            }

#line 1474
            if(!ssrHit_0)
            {

#line 1474
                float3 _S375 = traceSpecularChain_0(giOrigin_0, wiSpec_0, float3(1.0f) , camOrg_8, _S333, useCache_0, seed_6 + 89U, -1.0f, &kernelContext_22);

                specRad_0 = _S375;

#line 1474
            }

#line 1479
            specRad_0 = clampFirefly_0(max(specRad_0, _S345), specMaxRad_0);
            float _S376 = max(dot(wo_1, hT_0), 9.9999997473787516e-05f);

#line 1480
            float gBase_0;
            if(rough_0 < 0.02500000037252903f)
            {

#line 1481
                gBase_0 = 1.0f;

#line 1481
            }
            else
            {

#line 1481
                gBase_0 = G1_0(wiN_0, _S339);

#line 1481
            }

#line 1481
            float gCoat_0;
            if(coatRough_0 < 0.02500000037252903f)
            {

#line 1482
                gCoat_0 = 1.0f;

#line 1482
            }
            else
            {

#line 1482
                gCoat_0 = G1_0(wiN_0, _S340);

#line 1482
            }
            if(multiscatter_0)
            {

#line 1483
                useSS_0 = metallic_0 > 0.0f;

#line 1483
            }
            else
            {

#line 1483
                useSS_0 = false;

#line 1483
            }

#line 1483
            if(useSS_0)
            {

#line 1483
                useSS_0 = rough_0 >= 0.02500000037252903f;

#line 1483
            }
            else
            {

#line 1483
                useSS_0 = false;

#line 1483
            }
            if(useSS_0)
            {

#line 1484
                float _S377 = ggxAlbedo_0(_S338, _S339, &kernelContext_22);

#line 1484
                addedSpec_0 = float3(1.0f)  + albedo_1 * float3((1.0f / max(_S377, 0.05000000074505806f) - 1.0f)) ;

#line 1484
            }
            else
            {

#line 1484
                addedSpec_0 = float3(1.0f) ;

#line 1484
            }

            if(transmission_0 > 0.0010000000474974513f)
            {

#line 1486
                useSS_0 = dispersion_1 > 9.9999997473787516e-05f;

#line 1486
            }
            else
            {

#line 1486
                useSS_0 = false;

#line 1486
            }
            if(useSS_0)
            {

#line 1487
                dispSum_0 = float3(fresnelDielectric_0(_S376, dispersiveIor_0(_S330, dispersion_1, 0.25f)), fresnelDielectric_0(_S376, dispersiveIor_0(_S330, dispersion_1, 0.5f)), fresnelDielectric_0(_S376, dispersiveIor_0(_S330, dispersion_1, 0.77999997138977051f)));

#line 1487
            }
            else
            {

#line 1487
                dispSum_0 = float3(fresnelDielectric_0(_S376, _S330)) ;

#line 1487
            }

#line 1495
            float3 F_0 = mix(dispSum_0, schlick_0(albedo_1, _S376) * addedSpec_0, float3(metallic_0) ) * float3(gBase_0)  * float3(_S344)  + float3((coat_0 * fresnelDielectric_0(_S376, 1.5f) * gCoat_0)) ;

#line 1495
            float specAo_0;


            if(_S371)
            {

#line 1498
                specAo_0 = mix(1.0f, saturate(pow(_S338 + gtao_0, exp2(-16.0f * effRough_0 - 1.0f)) - 1.0f + gtao_0), clamp(aoStrength_1 * 0.64999997615814209f, 0.0f, 1.0f));

#line 1498
            }
            else
            {

#line 1498
                specAo_0 = 1.0f;

#line 1498
            }

#line 1498
            addedSpec_0 = F_0 * specRad_0 * float3(specAo_0) ;

#line 1464
        }
        else
        {

#line 1464
            addedSpec_0 = _S345;

#line 1464
        }

#line 1456
    }
    else
    {

#line 1456
        addedSpec_0 = _S345;

#line 1456
    }

#line 1506
    if(transmission_0 > 0.0010000000474974513f)
    {

#line 1506
        useSS_0 = metallic_0 < 0.99900001287460327f;

#line 1506
    }
    else
    {

#line 1506
        useSS_0 = false;

#line 1506
    }

#line 1506
    if(useSS_0)
    {
        float2 bnTr_0 = stBlueNoise2_0(_S305, frameIdx_0, 4U);

        if(rough_0 > 0.019999999552965164f)
        {

#line 1510
            hT_0 = sampleVndfWorld_0(wo_1, n_12, _S339, bnTr_0.x, bnTr_0.y);

#line 1510
        }
        else
        {

#line 1510
            hT_0 = n_12;

#line 1510
        }

        if((dot(wo_1, hT_0)) <= 0.0f)
        {

#line 1512
            hT_0 = n_12;

#line 1512
        }

        float _S378 = max(dot(wo_1, hT_0), 9.9999997473787516e-05f);
        float3 transOrg_0 = p_4 - n_12 * float3(max(_S333 * 0.019999999552965164f, 0.0020000000949949026f)) ;

        if(dispersion_1 > 9.9999997473787516e-05f)
        {


            float _S379 = fract(stBlueNoise2_0(_S305, frameIdx_0, 5U).x + float(frameIdx_0) * 0.6180340051651001f);

#line 1521
            band_0 = 0U;

#line 1521
            dispSum_0 = _S345;

            for(;;)
            {

#line 1523
                if(band_0 < 3U)
                {
                }
                else
                {

#line 1523
                    break;
                }
                float uLam_0 = (float(band_0) + _S379) * 0.3333333432674408f;
                float iorL_0 = dispersiveIor_0(_S330, dispersion_1, uLam_0);
                float fEntry_0 = fresnelDielectric_0(_S378, iorL_0);
                float r_5 = 1.0f / iorL_0;
                float _S380 = r_5 * r_5;

#line 1529
                float k_3 = 1.0f - _S380 * (1.0f - _S378 * _S378);
                if(k_3 > 0.0f)
                {
                    float3 _S381 = - wo_1 * float3(r_5) ;

#line 1532
                    float3 wiTrans_0 = normalize(_S381 + float3((r_5 * _S378 - sqrt(k_3)))  * hT_0);

#line 1532
                    float3 wiTrans_1;
                    if((dot(wiTrans_0, n_12)) >= 0.0f)
                    {

#line 1533
                        wiTrans_1 = normalize(_S381 + float3((r_5 * _S338 - sqrt(max(1.0f - _S380 * (1.0f - _S338 * _S338), 0.0f))))  * n_12);

#line 1533
                    }
                    else
                    {

#line 1533
                        wiTrans_1 = wiTrans_0;

#line 1533
                    }

#line 1533
                    float3 _S382 = traceSpecularChain_0(transOrg_0, wiTrans_1, albedo_1 * float3(_S343)  * float3(transmission_0)  * float3((1.0f - fEntry_0))  * float3(_S380) , camOrg_8, _S333, useCache_0, seed_6 + 193U + band_0 * 71U, uLam_0, &kernelContext_22);

#line 1533
                    dispSum_0 = dispSum_0 + spectralWeight_0(uLam_0) * float3(0.3333333432674408f)  * max(_S382, _S345);

#line 1530
                }

#line 1523
                band_0 = band_0 + 1U;

#line 1523
            }

#line 1523
            addedSpec_0 = addedSpec_0 + clampFirefly_0(dispSum_0, specMaxRad_0);

#line 1517
        }
        else
        {

#line 1549
            float fEntry_1 = fresnelDielectric_0(_S378, _S330);
            float r_6 = 1.0f / _S330;
            float _S383 = r_6 * r_6;

#line 1551
            float k_4 = 1.0f - _S383 * (1.0f - _S378 * _S378);
            if(k_4 > 0.0f)
            {
                float3 _S384 = - wo_1 * float3(r_6) ;

#line 1554
                float3 wiTrans_2 = normalize(_S384 + float3((r_6 * _S378 - sqrt(k_4)))  * hT_0);
                if((dot(wiTrans_2, n_12)) >= 0.0f)
                {

#line 1555
                    dispSum_0 = normalize(_S384 + float3((r_6 * _S338 - sqrt(max(1.0f - _S383 * (1.0f - _S338 * _S338), 0.0f))))  * n_12);

#line 1555
                }
                else
                {

#line 1555
                    dispSum_0 = wiTrans_2;

#line 1555
                }

#line 1555
                float3 _S385 = traceSpecularChain_0(transOrg_0, dispSum_0, albedo_1 * float3(_S343)  * float3(transmission_0)  * float3((1.0f - fEntry_1))  * float3(_S383) , camOrg_8, _S333, useCache_0, seed_6 + 193U, -1.0f, &kernelContext_22);

#line 1555
                addedSpec_0 = addedSpec_0 + clampFirefly_0(max(_S385, _S345), specMaxRad_0);

#line 1552
            }

#line 1517
        }

#line 1506
    }

#line 1569
    float3 finalSpecAdd_0 = _S372 * addedSpec_0;
    if(any(finalSpecAdd_0 > _S345))
    {

#line 1570
        useSS_0 = true;

#line 1570
    }
    else
    {

#line 1570
        useSS_0 = _S328 != 0.0f;

#line 1570
    }

#line 1570
    if(useSS_0)
    {
        (&kernelContext_22)->texSpecOut_0.write(float4(_S325.xyz + finalSpecAdd_0, 0.0f),_S305);

#line 1570
    }

#line 1576
    if((&kernelContext_22)->params_0[47U] == 0U)
    {
        uint _S386 = 3U * pixel_0;

#line 1578
        float device* _S387 = (&kernelContext_22)->beautyOut_0+_S386;

#line 1578
        float _S388 = finalSpecAdd_0.x;

#line 1578
        *_S387 = *_S387 + (giW_0 * indirectDiffuse_1.x + _S388);
        float device* _S389 = (&kernelContext_22)->beautyOut_0+(_S386 + 1U);

#line 1579
        float _S390 = finalSpecAdd_0.y;

#line 1579
        *_S389 = *_S389 + (giW_0 * indirectDiffuse_1.y + _S390);
        float device* _S391 = (&kernelContext_22)->beautyOut_0+(_S386 + 2U);

#line 1580
        float _S392 = finalSpecAdd_0.z;

#line 1580
        *_S391 = *_S391 + (giW_0 * indirectDiffuse_1.z + _S392);
        if((&kernelContext_22)->params_0[12U] != 0U)
        {
            uint lo_1 = 89U * pixel_0;
            *((&kernelContext_22)->lightingOut_0+(lo_1 + 3U)) = finalInd_0.x;
            *((&kernelContext_22)->lightingOut_0+(lo_1 + 4U)) = finalInd_0.y;
            *((&kernelContext_22)->lightingOut_0+(lo_1 + 5U)) = finalInd_0.z;
            float device* _S393 = (&kernelContext_22)->lightingOut_0+(lo_1 + 6U);

#line 1587
            *_S393 = *_S393 + _S388;
            float device* _S394 = (&kernelContext_22)->lightingOut_0+(lo_1 + 7U);

#line 1588
            *_S394 = *_S394 + _S390;
            float device* _S395 = (&kernelContext_22)->lightingOut_0+(lo_1 + 8U);

#line 1589
            *_S395 = *_S395 + _S392;

#line 1581
        }

#line 1576
    }

#line 1592
    return;
}

