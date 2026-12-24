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
            

#line 1137 "shaders/aerion/gi_trace.slang"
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
    return (as_type<float>((kernelContext_2->lights_0[kernelContext_2->params_0[5U] * 16U + i_1])));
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
    uint mi_0 = kernelContext_6->instances_0[inst_0 + 2U] * 36U;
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



        uint _S67 = 2U * (kernelContext_6->indices_0[tri_0] + vo_0);

#line 428
        float2 uv0_0 = float2(kernelContext_6->uvs_0[_S67], kernelContext_6->uvs_0[_S67 + 1U]);
        uint _S68 = 2U * (kernelContext_6->indices_0[tri_0 + 1U] + vo_0);
        uint _S69 = 2U * (kernelContext_6->indices_0[tri_0 + 2U] + vo_0);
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
        (&q_0)->reset({ (ray_0.Origin_0), (ray_0.Direction_0), (ray_0.TMin_0), (ray_0.TMax_0) }, (kernelContext_13->scene_0), (255U), _slang_ray_flags_to_intersection_params((5U)));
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
        (&q_1)->reset({ (ray_1.Origin_0), (ray_1.Direction_0), (ray_1.TMin_0), (ray_1.TMax_0) }, (kernelContext_13->scene_0), (255U), _slang_ray_flags_to_intersection_params((5U)));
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
    return kernelContext_14->lights_0[kernelContext_14->params_0[5U] * 16U + 5888U + 2U * inst_1];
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
        uint o_5 = li_0 * 16U;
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
        (&q_2)->reset({ (ray_2.Origin_0), (ray_2.Direction_0), (ray_2.TMin_0), (ray_2.TMax_0) }, (kernelContext_18->scene_0), (255U), _slang_ray_flags_to_intersection_params((1U)));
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
            (&q_3)->reset({ (ray_3.Origin_0), (ray_3.Direction_0), (ray_3.TMin_0), (ray_3.TMax_0) }, (kernelContext_18->scene_0), (255U), _slang_ray_flags_to_intersection_params((1U)));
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
    uint mi_1 = kernelContext_18->instances_0[inst_2 + 2U] * 36U;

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
        uint _S182 = 2U * i0_0;
        uint _S183 = 2U * i1_0;
        uint _S184 = 2U * i2_0;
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


#line 1077
float3 clampFirefly_0(float3 c_2, float maxRad_0)
{
    if(maxRad_0 <= 0.0f)
    {

#line 1080
        return c_2;
    }

#line 1081
    float l_1 = lum_0(c_2);

#line 1081
    float3 _S186;
    if(l_1 > maxRad_0)
    {

#line 1082
        _S186 = c_2 * float3((maxRad_0 / l_1)) ;

#line 1082
    }
    else
    {

#line 1082
        _S186 = c_2;

#line 1082
    }

#line 1082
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


#line 1096
float evalGtao_0(uint2 tid_0, float3 p_3, float3 n_9, float depth_0, uint w_4, uint h_4, float aspect_3, float tanHalf_2, float3 camOrg_6, float aoRadius_0, float aoStrength_0, uint seed_4, KernelContext_0 thread* kernelContext_20)
{

#line 1108
    bool _S194;

    if(aoStrength_0 <= 9.9999997473787516e-05f)
    {

#line 1110
        _S194 = true;

#line 1110
    }
    else
    {

#line 1110
        _S194 = aoRadius_0 <= 9.9999997473787516e-05f;

#line 1110
    }

#line 1110
    if(_S194)
    {

#line 1111
        return 1.0f;
    }

#line 1112
    float _S195 = float(h_4);

#line 1112
    float pxRadius_0 = clamp(aoRadius_0 * _S195 / max(2.0f * tanHalf_2 * depth_0, 9.9999997473787516e-05f), 1.5f, 28.0f);
    if(pxRadius_0 < 1.5f)
    {

#line 1114
        return 1.0f;
    }
    float _S196 = 1.0f / (aoRadius_0 * aoRadius_0);
    float2 aoBn_0 = stBlueNoise2_0(tid_0, kernelContext_20->params_0[4U], 5U);
    float _S197 = aoBn_0.x;
    float _S198 = 0.64999997615814209f + 0.34999999403953552f * aoBn_0.y;

#line 1125
    bool isOrtho_2 = (kernelContext_20->params_0[58U] & 1U) != 0U;

#line 1125
    float _S199 = pf_0(21U, kernelContext_20);

#line 1125
    float _S200 = pf_0(25U, kernelContext_20);

#line 1125
    float _S201 = pf_0(29U, kernelContext_20);
    float3 camR_0 = float3(_S199, _S200, _S201);

#line 1126
    float _S202 = pf_0(22U, kernelContext_20);

#line 1126
    float _S203 = pf_0(26U, kernelContext_20);

#line 1126
    float _S204 = pf_0(30U, kernelContext_20);
    float3 camU_0 = float3(_S202, _S203, _S204);

#line 1127
    float _S205 = pf_0(23U, kernelContext_20);

#line 1127
    float _S206 = pf_0(27U, kernelContext_20);

#line 1127
    float _S207 = pf_0(31U, kernelContext_20);
    float3 camF_0 = float3(_S205, _S206, _S207);
    float sx_0 = 2.0f * aspect_3 * tanHalf_2 / float(w_4);
    float sy_0 = -2.0f * tanHalf_2 / _S195;
    float3 _S208 = camR_0 * float3(sx_0) ;
    float3 _S209 = camU_0 * float3(sy_0) ;

#line 1132
    float _S210 = pf_0(17U, kernelContext_20);
    float3 _S211 = camR_0 * float3(((-1.0f + _S210) * aspect_3 * tanHalf_2 + 0.5f * sx_0)) ;

#line 1133
    float _S212 = pf_0(18U, kernelContext_20);
    float3 _S213 = _S211 + camU_0 * float3(((1.0f + _S212) * tanHalf_2 + 0.5f * sy_0)) ;

#line 1134
    float3 qP_0;
    if(isOrtho_2)
    {

#line 1135
        qP_0 = float3(0.0f) ;

#line 1135
    }
    else
    {

#line 1135
        qP_0 = camF_0;

#line 1135
    }

#line 1135
    float3 _S214 = _S213 - qP_0;

#line 1135
    uint s_4 = 0U;

#line 1135
    float occSum_0 = 0.0f;

#line 1140
    for(;;)
    {

#line 1140
        if(s_4 < 2U)
        {
        }
        else
        {

#line 1140
            break;
        }
        float phi_1 = (float(s_4) + _S197) * 1.5707963705062866f;
        float2 _S215 = float2(cos(phi_1), sin(phi_1));

#line 1143
        float maxOccPos_0 = 0.0f;

#line 1143
        float maxOccNeg_0 = 0.0f;

#line 1143
        uint k_2 = 0U;



        for(;;)
        {

#line 1147
            if(k_2 < 3U)
            {
            }
            else
            {

#line 1147
                break;
            }


            float2 _S216 = float2(tid_0);

#line 1151
            float2 _S217 = _S215 * float2(max(pxRadius_0 * STEP_FRACS_0[k_2] * _S198, 1.0f)) ;

#line 1151
            int2 _S218 = int2(round(_S216 + _S217));
            int _S219 = _S218.x;

#line 1152
            if(_S219 >= int(0))
            {

#line 1152
                _S194 = _S219 < int(w_4);

#line 1152
            }
            else
            {

#line 1152
                _S194 = false;

#line 1152
            }

#line 1152
            bool _S220;

#line 1152
            if(_S194)
            {

#line 1152
                _S220 = (_S218.y) >= int(0);

#line 1152
            }
            else
            {

#line 1152
                _S220 = false;

#line 1152
            }

#line 1152
            bool _S221;

#line 1152
            if(_S220)
            {

#line 1152
                _S221 = (_S218.y) < int(h_4);

#line 1152
            }
            else
            {

#line 1152
                _S221 = false;

#line 1152
            }

#line 1152
            bool _S222;

#line 1152
            float maxOccPos_1;

#line 1152
            if(_S221)
            {
                int3 _S223 = int3(_S218, int(0));

#line 1154
                float qZ_0 = ((kernelContext_20->curGuide_0).read(vec<uint,2>(((_S223)).xy), uint(((_S223)).z))).w;
                if(qZ_0 > 9.9999997473787516e-06f)
                {

                    if(isOrtho_2)
                    {

#line 1158
                        qP_0 = camOrg_6 + (_S214 + float3(float(_S219))  * _S208 + float3(float(_S218.y))  * _S209) - camF_0 * float3(qZ_0) ;

#line 1158
                    }
                    else
                    {

#line 1158
                        qP_0 = camOrg_6 + float3(qZ_0)  * (_S214 + float3(float(_S219))  * _S208 + float3(float(_S218.y))  * _S209);

#line 1158
                    }

                    float3 d_4 = qP_0 - p_3;
                    float d2_0 = dot(d_4, d_4);
                    float falloff_0 = saturate(1.0f - d2_0 * _S196);
                    if(falloff_0 > 0.0f)
                    {

#line 1163
                        _S222 = d2_0 > 9.99999993922529029e-09f;

#line 1163
                    }
                    else
                    {

#line 1163
                        _S222 = false;

#line 1163
                    }

#line 1163
                    if(_S222)
                    {

#line 1163
                        maxOccPos_1 = max(maxOccPos_0, saturate(dot(d_4, n_9) * rsqrt(d2_0) - 0.05000000074505806f) * falloff_0);

#line 1163
                    }
                    else
                    {

#line 1163
                        maxOccPos_1 = maxOccPos_0;

#line 1163
                    }

#line 1155
                }
                else
                {

#line 1155
                    maxOccPos_1 = maxOccPos_0;

#line 1155
                }

#line 1152
            }
            else
            {

#line 1152
                maxOccPos_1 = maxOccPos_0;

#line 1152
            }

#line 1171
            int2 _S224 = int2(round(_S216 - _S217));
            int _S225 = _S224.x;

#line 1172
            if(_S225 >= int(0))
            {

#line 1172
                _S222 = _S225 < int(w_4);

#line 1172
            }
            else
            {

#line 1172
                _S222 = false;

#line 1172
            }

#line 1172
            bool _S226;

#line 1172
            if(_S222)
            {

#line 1172
                _S226 = (_S224.y) >= int(0);

#line 1172
            }
            else
            {

#line 1172
                _S226 = false;

#line 1172
            }

#line 1172
            bool _S227;

#line 1172
            if(_S226)
            {

#line 1172
                _S227 = (_S224.y) < int(h_4);

#line 1172
            }
            else
            {

#line 1172
                _S227 = false;

#line 1172
            }

#line 1172
            float maxOccNeg_1;

#line 1172
            if(_S227)
            {
                int3 _S228 = int3(_S224, int(0));

#line 1174
                float qZ_1 = ((kernelContext_20->curGuide_0).read(vec<uint,2>(((_S228)).xy), uint(((_S228)).z))).w;
                if(qZ_1 > 9.9999997473787516e-06f)
                {

                    if(isOrtho_2)
                    {

#line 1178
                        qP_0 = camOrg_6 + (_S214 + float3(float(_S225))  * _S208 + float3(float(_S224.y))  * _S209) - camF_0 * float3(qZ_1) ;

#line 1178
                    }
                    else
                    {

#line 1178
                        qP_0 = camOrg_6 + float3(qZ_1)  * (_S214 + float3(float(_S225))  * _S208 + float3(float(_S224.y))  * _S209);

#line 1178
                    }

                    float3 d_5 = qP_0 - p_3;
                    float d2_1 = dot(d_5, d_5);
                    float falloff_1 = saturate(1.0f - d2_1 * _S196);

#line 1182
                    bool _S229;
                    if(falloff_1 > 0.0f)
                    {

#line 1183
                        _S229 = d2_1 > 9.99999993922529029e-09f;

#line 1183
                    }
                    else
                    {

#line 1183
                        _S229 = false;

#line 1183
                    }

#line 1183
                    if(_S229)
                    {

#line 1183
                        maxOccNeg_1 = max(maxOccNeg_0, saturate(dot(d_5, n_9) * rsqrt(d2_1) - 0.05000000074505806f) * falloff_1);

#line 1183
                    }
                    else
                    {

#line 1183
                        maxOccNeg_1 = maxOccNeg_0;

#line 1183
                    }

#line 1175
                }
                else
                {

#line 1175
                    maxOccNeg_1 = maxOccNeg_0;

#line 1175
                }

#line 1172
            }
            else
            {

#line 1172
                maxOccNeg_1 = maxOccNeg_0;

#line 1172
            }

#line 1147
            uint _S230 = k_2 + 1U;

#line 1147
            maxOccPos_0 = maxOccPos_1;

#line 1147
            maxOccNeg_0 = maxOccNeg_1;

#line 1147
            k_2 = _S230;

#line 1147
        }

#line 1191
        float occSum_1 = occSum_0 + (maxOccPos_0 + maxOccNeg_0);

#line 1140
        s_4 = s_4 + 1U;

#line 1140
        occSum_0 = occSum_1;

#line 1140
    }

#line 1195
    return pow(saturate(1.0f - occSum_0 * 0.37999999523162842f), aoStrength_0);
}


#line 1086
float3 gtaoMultiBounce_0(float ao_0, float3 albedo_0)
{



    float3 _S231 = float3(ao_0) ;

#line 1091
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


#line 856
float3 traceSpecularChain_0(float3 curOrg_0, float3 curDir_0, float3 thr_0, float3 camOrg_7, float baseCell_7, bool useHashCache_2, uint seed_5, KernelContext_0 thread* kernelContext_21)
{

#line 863
    bool cacheHit_1;

    if(kernelContext_21->params_0[7U] > 0U)
    {

#line 865
        cacheHit_1 = kernelContext_21->params_0[8U] > 0U;

#line 865
    }
    else
    {

#line 865
        cacheHit_1 = false;

#line 865
    }

#line 865
    float _S235 = pf_0(14U, kernelContext_21);

#line 865
    float _S236 = pf_0(15U, kernelContext_21);

#line 865
    float _S237 = pf_0(16U, kernelContext_21);
    float3 _S238 = float3(_S235, _S236, _S237);

    bool _S239 = kernelContext_21->params_0[9U] != 0U;

#line 868
    float3 hitP_4 = curDir_0;

#line 868
    uint bounce_0 = 0U;

#line 868
    float3 bgInc_0 = curOrg_0;

#line 868
    float3 _S240 = thr_0;
    for(;;)
    {

#line 869
        if(bounce_0 < 8U)
        {
        }
        else
        {

#line 869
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

#line 878
            bool _S241 = ((&q_4)->next());

#line 878
            if(_S241)
            {
            }
            else
            {

#line 878
                break;
            }

#line 878
        }

        uint _S242 = (_slang_committed_intersection_type_to_uint((&q_4)->get_committed_intersection_type()));

#line 880
        if(_S242 != 1U)
        {

#line 881
            if(cacheHit_1)
            {

#line 881
                float3 _S243 = envRadiance_0(hitP_4, kernelContext_21);

#line 881
                hitP_4 = _S243;

#line 881
            }
            else
            {

#line 881
                hitP_4 = _S238;

#line 881
            }

#line 881
            return _S240 * hitP_4;
        }
        uint instIdx_5 = ((&q_4)->get_committed_instance_id());
        uint prim_3 = ((&q_4)->get_committed_primitive_id());
        float2 bary_3 = ((&q_4)->get_committed_triangle_barycentric_coord());

#line 885
        bool _S244;
        if(_S239)
        {

#line 886
            float _S245 = opacityAtGi_0(instIdx_5, prim_3, bary_3, kernelContext_21);


            if(_S245 < 0.05000000074505806f)
            {

#line 889
                _S244 = true;

#line 889
            }
            else
            {

#line 889
                if(_S245 < 0.99000000953674316f)
                {

#line 889
                    _S244 = (hash01_0(seed_5 + 401U + bounce_0 * 53U)) > _S245;

#line 889
                }
                else
                {

#line 889
                    _S244 = false;

#line 889
                }

#line 889
            }

#line 889
            if(_S244)
            {
                float _S246 = ((&q_4)->get_committed_distance());

#line 891
                bgInc_0 = bgInc_0 + hitP_4 * float3((_S246 + 0.0010000000474974513f)) ;
                bounce_0 = bounce_0 + 1U;

#line 869
                continue;
            }

#line 886
        }

#line 895
        uint inst_3 = instIdx_5 * 16U;
        uint vo_2 = kernelContext_21->instances_0[inst_3];
        uint tri_2 = kernelContext_21->instances_0[inst_3 + 1U] + 3U * prim_3;
        uint mi_2 = kernelContext_21->instances_0[inst_3 + 2U] * 36U;

        uint i0_1 = kernelContext_21->indices_0[tri_2] + vo_2;
        uint i1_1 = kernelContext_21->indices_0[tri_2 + 1U] + vo_2;
        uint i2_1 = kernelContext_21->indices_0[tri_2 + 2U] + vo_2;

#line 902
        InstXform_0 _S247 = loadInstXform_0(inst_3 + 4U, kernelContext_21);

#line 902
        float3 _S248 = vertexPos_0(i0_1, kernelContext_21);

#line 902
        thread InstXform_0 _S249 = _S247;

#line 902
        float3 _S250 = xformPoint_0(&_S249, _S248);

#line 902
        float3 _S251 = vertexPos_0(i1_1, kernelContext_21);

#line 902
        thread InstXform_0 _S252 = _S247;

#line 902
        float3 _S253 = xformPoint_0(&_S252, _S251);

#line 902
        float3 _S254 = vertexPos_0(i2_1, kernelContext_21);

#line 902
        thread InstXform_0 _S255 = _S247;

#line 902
        float3 _S256 = xformPoint_0(&_S255, _S254);

#line 907
        float b1_2 = bary_3.x;
        float b2_2 = bary_3.y;
        float b0_1 = 1.0f - b1_2 - b2_2;

#line 909
        float3 _S257 = float3(b0_1) ;

#line 909
        float3 _S258 = float3(b1_2) ;

#line 909
        float3 _S259 = float3(b2_2) ;
        float3 hitP_5 = _S257 * _S250 + _S258 * _S253 + _S259 * _S256;

        float3 ng_2 = normalize(cross(_S253 - _S250, _S256 - _S250));
        bool outside_1 = (dot(ng_2, hitP_4)) <= 0.0f;

#line 913
        float3 ngFace_0;
        if(outside_1)
        {

#line 914
            ngFace_0 = ng_2;

#line 914
        }
        else
        {

#line 914
            ngFace_0 = - ng_2;

#line 914
        }

#line 914
        float3 _S260 = vertexNormal_0(i0_1, kernelContext_21);

#line 914
        float3 _S261 = vertexNormal_0(i1_1, kernelContext_21);

#line 914
        float3 _S262 = vertexNormal_0(i2_1, kernelContext_21);

#line 919
        float3 nsObj_1 = _S257 * _S260 + _S258 * _S261 + _S259 * _S262;
        float3 _S263 = float3(0.0f) ;


        bool hasSmooth_0 = (dot(nsObj_1, nsObj_1)) > 9.999999960041972e-13f;

#line 923
        float3 ns_2;

#line 923
        float3 wn0_0;

#line 923
        float3 wn1_0;

#line 923
        float3 wn2_0;
        if(hasSmooth_0)
        {

#line 924
            thread InstXform_0 _S264 = _S247;

#line 924
            NormalXform_0 _S265 = makeNormalXform_0(&_S264);

#line 924
            thread NormalXform_0 _S266 = _S265;

#line 924
            float3 _S267 = xformNormal_0(&_S266, _S260);

#line 924
            thread NormalXform_0 _S268 = _S265;

#line 924
            float3 _S269 = xformNormal_0(&_S268, _S261);

#line 924
            thread NormalXform_0 _S270 = _S265;

#line 924
            float3 _S271 = xformNormal_0(&_S270, _S262);

#line 930
            float3 ns_3 = normalize(_S257 * _S267 + _S258 * _S269 + _S259 * _S271);
            if((dot(ns_3, ng_2)) < 0.0f)
            {

#line 931
                ns_2 = - ns_3;

#line 931
            }
            else
            {

#line 931
                ns_2 = ns_3;

#line 931
            }

#line 931
            wn0_0 = _S267;

#line 931
            wn1_0 = _S269;

#line 931
            wn2_0 = _S271;

#line 924
        }
        else
        {

#line 924
            ns_2 = ng_2;

#line 924
            wn0_0 = _S263;

#line 924
            wn1_0 = _S263;

#line 924
            wn2_0 = _S263;

#line 924
        }

#line 924
        float3 nFace_0;

#line 934
        if(outside_1)
        {

#line 934
            nFace_0 = ns_2;

#line 934
        }
        else
        {

#line 934
            nFace_0 = - ns_2;

#line 934
        }

        float3 hitAlb_4 = float3(kernelContext_21->materials_0[mi_2], kernelContext_21->materials_0[mi_2 + 1U], kernelContext_21->materials_0[mi_2 + 2U]);
        float3 hitEm_4 = float3(kernelContext_21->materials_0[mi_2 + 3U], kernelContext_21->materials_0[mi_2 + 4U], kernelContext_21->materials_0[mi_2 + 5U]);
        float hitMetal_4 = kernelContext_21->materials_0[mi_2 + 6U];
        float hitRough_0 = kernelContext_21->materials_0[mi_2 + 7U];
        uint texBase_1 = uint(kernelContext_21->materials_0[mi_2 + 10U]);
        uint texMR_1 = uint(kernelContext_21->materials_0[mi_2 + 11U]);
        uint texEm_1 = uint(kernelContext_21->materials_0[mi_2 + 12U]);
        bool _S272 = texBase_1 > 0U;

#line 943
        if(_S272)
        {

#line 943
            _S244 = true;

#line 943
        }
        else
        {

#line 943
            _S244 = texMR_1 > 0U;

#line 943
        }

#line 943
        bool _S273;

#line 943
        if(_S244)
        {

#line 943
            _S273 = true;

#line 943
        }
        else
        {

#line 943
            _S273 = texEm_1 > 0U;

#line 943
        }

#line 943
        float3 hitAlb_5;

#line 943
        float3 hitEm_5;

#line 943
        float hitMetal_5;

#line 943
        float hitRough_1;

#line 943
        if(_S273)
        {
            uint _S274 = 2U * i0_1;
            uint _S275 = 2U * i1_1;
            uint _S276 = 2U * i2_1;
            float2 uv_2 = float2(b0_1)  * float2(kernelContext_21->uvs_0[_S274], kernelContext_21->uvs_0[_S274 + 1U]) + float2(b1_2)  * float2(kernelContext_21->uvs_0[_S275], kernelContext_21->uvs_0[_S275 + 1U]) + float2(b2_2)  * float2(kernelContext_21->uvs_0[_S276], kernelContext_21->uvs_0[_S276 + 1U]);
            if(_S272)
            {

#line 949
                hitAlb_5 = hitAlb_4 * (((&kernelContext_21->texHeap_0->textures_0)->data_0[texBase_1 - 1U]).sample((kernelContext_21->texHeap_0->linearSampler_0), (uv_2), level((2.0f)))).xyz;

#line 949
            }
            else
            {

#line 949
                hitAlb_5 = hitAlb_4;

#line 949
            }

#line 955
            if(texMR_1 > 0U)
            {


                float2 hRM_0 = (((&kernelContext_21->texHeap_0->textures_0)->data_0[texMR_1 - 1U]).sample((kernelContext_21->texHeap_0->linearSampler_0), (uv_2), level((2.0f)))).yz;
                float hitRough_2 = hitRough_0 * hRM_0.x;

#line 960
                hitMetal_5 = hitMetal_4 * hRM_0.y;

#line 960
                hitRough_1 = hitRough_2;

#line 955
            }
            else
            {

#line 955
                hitMetal_5 = hitMetal_4;

#line 955
                hitRough_1 = hitRough_0;

#line 955
            }

#line 963
            if(texEm_1 > 0U)
            {

#line 963
                hitEm_5 = hitEm_4 * (((&kernelContext_21->texHeap_0->textures_0)->data_0[texEm_1 - 1U]).sample((kernelContext_21->texHeap_0->linearSampler_0), (uv_2), level((2.0f)))).xyz;

#line 963
            }
            else
            {

#line 963
                hitEm_5 = hitEm_4;

#line 963
            }

#line 943
        }
        else
        {

#line 943
            hitMetal_5 = hitMetal_4;

#line 943
            hitRough_1 = hitRough_0;

#line 943
            hitAlb_5 = hitAlb_4;

#line 943
            hitEm_5 = hitEm_4;

#line 943
        }

#line 970
        float hitTrans_0 = kernelContext_21->materials_0[mi_2 + 8U];
        float _S277 = max(kernelContext_21->materials_0[mi_2 + 9U], 1.0010000467300415f);
        uint bSeed_0 = seed_5 + bounce_0 * 97U;

#line 972
        bool _S278;


        if(hitTrans_0 > 0.0099999997764825821f)
        {

#line 975
            _S278 = (hash01_0(bSeed_0 + 19U)) < (hitTrans_0 * (1.0f - hitMetal_5));

#line 975
        }
        else
        {

#line 975
            _S278 = false;

#line 975
        }

#line 975
        bool _S279;

#line 975
        float3 hHit_0;

#line 975
        float3 hHit_1;

#line 975
        float3 refl_0;

#line 975
        float eta_1;

#line 975
        if(_S278)
        {
            if(outside_1)
            {

#line 977
                eta_1 = _S277;

#line 977
            }
            else
            {

#line 977
                eta_1 = 1.0f / _S277;

#line 977
            }
            float3 woHit_0 = - hitP_4;
            float _S280 = max(hitRough_1 * hitRough_1, 0.0010000000474974513f);

            if(hitRough_1 > 0.019999999552965164f)
            {

#line 981
                hHit_0 = sampleVndfWorld_0(woHit_0, nFace_0, _S280, hash01_0(bSeed_0 + 31U), hash01_0(bSeed_0 + 47U));

#line 981
            }
            else
            {

#line 981
                hHit_0 = nFace_0;

#line 981
            }

            if((dot(woHit_0, hHit_0)) <= 0.0f)
            {

#line 983
                hHit_1 = nFace_0;

#line 983
            }
            else
            {

#line 983
                hHit_1 = hHit_0;

#line 983
            }

            float _S281 = max(dot(woHit_0, hHit_1), 9.9999997473787516e-05f);
            float fHit_0 = fresnelDielectric_0(_S281, eta_1);
            float rHit_0 = 1.0f / eta_1;
            float _S282 = rHit_0 * rHit_0;

#line 988
            float kHit_0 = 1.0f - _S282 * (1.0f - _S281 * _S281);

            if(kHit_0 <= 0.0f)
            {

#line 990
                _S279 = true;

#line 990
            }
            else
            {

#line 990
                _S279 = (hash01_0(bSeed_0 + 67U)) < fHit_0;

#line 990
            }

#line 990
            float3 _S283;

#line 990
            float3 _S284;

#line 990
            if(_S279)
            {
                float3 refl_1 = normalize(reflect(hitP_4, hHit_1));
                if((dot(refl_1, ngFace_0)) <= 0.0f)
                {

#line 993
                    refl_0 = normalize(reflect(hitP_4, ngFace_0));

#line 993
                }
                else
                {

#line 993
                    refl_0 = refl_1;

#line 993
                }

#line 993
                _S283 = hitP_5 + ngFace_0 * float3(0.0010000000474974513f) ;

#line 993
                _S284 = _S240;

#line 990
            }
            else
            {

#line 1000
                float3 _S285 = - woHit_0 * float3(rHit_0) ;

#line 1000
                float3 refr_0 = normalize(_S285 + float3((rHit_0 * _S281 - sqrt(kHit_0)))  * hHit_1);
                if((dot(refr_0, ngFace_0)) >= 0.0f)
                {
                    float _S286 = max(dot(woHit_0, ngFace_0), 9.9999997473787516e-05f);
                    float kG_0 = 1.0f - _S282 * (1.0f - _S286 * _S286);
                    if(kG_0 <= 0.0f)
                    {

                        float3 _S287 = hitP_5 + ngFace_0 * float3(0.0010000000474974513f) ;

#line 1008
                        hitP_4 = normalize(reflect(hitP_4, ngFace_0));

#line 1008
                        bgInc_0 = _S287;
                        bounce_0 = bounce_0 + 1U;

#line 869
                        continue;
                    }

#line 869
                    refl_0 = normalize(_S285 + float3((rHit_0 * _S286 - sqrt(kG_0)))  * ngFace_0);

#line 1001
                }
                else
                {

#line 1001
                    refl_0 = refr_0;

#line 1001
                }

#line 1015
                float3 _S288 = _S240 * (hitAlb_5 * float3(_S282) );

#line 1015
                _S283 = hitP_5 - ngFace_0 * float3(0.0010000000474974513f) ;

#line 1015
                _S284 = _S288;

#line 990
            }

#line 990
            hitP_4 = refl_0;

#line 990
            bgInc_0 = _S283;

#line 990
            _S240 = _S284;

#line 1017
            bounce_0 = bounce_0 + 1U;

#line 869
            continue;
        }

#line 1021
        if(hitMetal_5 > 0.69999998807907104f)
        {

#line 1021
            _S279 = hitRough_1 < 0.34999999403953552f;

#line 1021
        }
        else
        {

#line 1021
            _S279 = false;

#line 1021
        }

#line 1021
        bool _S289;

#line 1021
        if(_S279)
        {

#line 1021
            _S289 = bounce_0 < 7U;

#line 1021
        }
        else
        {

#line 1021
            _S289 = false;

#line 1021
        }

#line 1021
        if(_S289)
        {
            float3 woHit_1 = - hitP_4;
            float _S290 = max(hitRough_1 * hitRough_1, 0.0010000000474974513f);
            bool _S291 = hitRough_1 > 0.019999999552965164f;
            if(_S291)
            {

#line 1026
                hHit_0 = sampleVndfWorld_0(woHit_1, nFace_0, _S290, hash01_0(bSeed_0 + 31U), hash01_0(bSeed_0 + 47U));

#line 1026
            }
            else
            {

#line 1026
                hHit_0 = nFace_0;

#line 1026
            }

            float3 refl_2 = normalize(reflect(hitP_4, hHit_0));
            if((dot(refl_2, ngFace_0)) <= 0.0f)
            {

#line 1029
                hHit_1 = normalize(reflect(hitP_4, ngFace_0));

#line 1029
            }
            else
            {

#line 1029
                hHit_1 = refl_2;

#line 1029
            }

            float _S292 = max(dot(hHit_1, nFace_0), 9.9999997473787516e-05f);
            if(_S291)
            {

#line 1032
                eta_1 = G1_0(_S292, _S290);

#line 1032
            }
            else
            {

#line 1032
                eta_1 = 1.0f;

#line 1032
            }

#line 1032
            bool _S293;
            if(kernelContext_21->params_0[10U] != 0U)
            {

#line 1033
                _S293 = _S291;

#line 1033
            }
            else
            {

#line 1033
                _S293 = false;

#line 1033
            }
            if(_S293)
            {

#line 1034
                float _S294 = ggxAlbedo_0(max(dot(woHit_1, nFace_0), 9.9999997473787516e-05f), _S290, kernelContext_21);

#line 1034
                refl_0 = float3(1.0f)  + hitAlb_5 * float3((1.0f / max(_S294, 0.05000000074505806f) - 1.0f)) ;

#line 1034
            }
            else
            {

#line 1034
                refl_0 = float3(1.0f) ;

#line 1034
            }

            float3 _S295 = _S240 * (schlick_0(hitAlb_5, max(dot(woHit_1, hHit_0), 0.0f)) * float3(eta_1)  * refl_0);

            float3 _S296 = hitP_5 + ngFace_0 * float3(0.0010000000474974513f) ;

#line 1038
            hitP_4 = hHit_1;

#line 1038
            bgInc_0 = _S296;

#line 1038
            _S240 = _S295;
            bounce_0 = bounce_0 + 1U;

#line 869
            continue;
        }

#line 1044
        if(hasSmooth_0)
        {

#line 1044
            hitP_4 = shadingPointOffset_0(hitP_5, _S250, _S253, _S256, wn0_0, wn1_0, wn2_0, b1_2, b2_2, ngFace_0);

#line 1044
        }
        else
        {

#line 1044
            hitP_4 = hitP_5;

#line 1044
        }



        thread float3 cachedIndirect_2 = _S263;
        float2 hj_0 = float2(hash01_0(bSeed_0 + 61U), hash01_0(bSeed_0 + 67U));
        if(useHashCache_2)
        {

#line 1050
            bool _S297 = hashQuery_0(hitP_4, nFace_0, camOrg_7, baseCell_7, hj_0, &cachedIndirect_2, kernelContext_21);

#line 1050
            cacheHit_1 = _S297;

#line 1050
        }
        else
        {

#line 1050
            cacheHit_1 = false;

#line 1050
        }
        bool _S298 = !cacheHit_1;

#line 1051
        if(_S298)
        {

#line 1051
            cacheHit_1 = true;

#line 1051
        }
        else
        {

#line 1051
            if(useHashCache_2)
            {

#line 1051
                cacheHit_1 = (hash01_0(bSeed_0 + 71U)) < 0.25f;

#line 1051
            }
            else
            {

#line 1051
                cacheHit_1 = false;

#line 1051
            }

#line 1051
        }

#line 1051
        if(cacheHit_1)
        {

#line 1051
            float3 _S299 = traceRtBounce_0(hitP_4 + ngFace_0 * float3(0.0010000000474974513f) , cosineHemisphere_0(hash01_0(bSeed_0 + 79U), hash01_0(bSeed_0 + 83U), nFace_0), camOrg_7, baseCell_7, useHashCache_2, false, bSeed_0 + 89U, kernelContext_21);

#line 1051
            float _S300 = pf_0(54U, kernelContext_21);

#line 1057
            if(_S300 > 0.0f)
            {
                float l_2 = lum_0(_S299);
                if(l_2 > _S300)
                {

#line 1060
                    bgInc_0 = _S299 * float3((_S300 / l_2)) ;

#line 1060
                }
                else
                {

#line 1060
                    bgInc_0 = _S299;

#line 1060
                }

#line 1057
            }
            else
            {

#line 1057
                bgInc_0 = _S299;

#line 1057
            }

#line 1063
            float3 _S301 = max(bgInc_0, _S263);
            if(useHashCache_2)
            {

#line 1064
                hashDeposit_0(hitP_4, nFace_0, camOrg_7, baseCell_7, _S301, kernelContext_21);

#line 1064
            }

            if(_S298)
            {

#line 1067
                cachedIndirect_2 = _S301;

#line 1066
            }

#line 1051
        }

#line 1051
        float3 _S302 = shadeOpaqueHitIndirect_0(instIdx_5, hitP_4, ngFace_0, nFace_0, hitAlb_5, hitEm_5, hitMetal_5, cachedIndirect_2, true, bSeed_0 + 13U, kernelContext_21);

#line 1069
        return _S240 * _S302;
    }



    return float3(0.0f) ;
}


#line 1200
[[kernel]] void gi_trace(uint3 tid_1 [[thread_position_in_grid]], uint device* params_1 [[buffer(13)]], texture2d<uint, access::sample> curIds_1 [[texture(1)]], texture2d<float, access::sample> curGuide_1 [[texture(0)]], float device* albedoDepth_1 [[buffer(12)]], texture2d<float, access::read_write> texSpecOut_1 [[texture(7)]], float device* materials_1 [[buffer(5)]], texture2d<float, access::read_write> texIndirectOut_1 [[texture(6)]], uint device* lights_1 [[buffer(6)]], float device* curMotion_1 [[buffer(19)]], texture2d<float, access::sample> prevDirect_1 [[texture(2)]], texture2d<float, access::sample> prevIndirect_1 [[texture(3)]], texture2d<float, access::sample> prevSpec_1 [[texture(4)]], texture2d<float, access::sample> prevEmissive_1 [[texture(5)]], metal::raytracing::acceleration_structure<metal::raytracing::instancing> scene_1 [[buffer(1)]], uint device* instances_1 [[buffer(4)]], uint device* indices_1 [[buffer(3)]], float device* uvs_1 [[buffer(10)]], TexHeap_default_0 constant* texHeap_1 [[buffer(0)]], float device* envPixels_1 [[buffer(9)]], float device* positions_1 [[buffer(2)]], float device* vnormals_1 [[buffer(11)]], uint device* hashKeys_1 [[buffer(14)]], float device* hashRadiance_1 [[buffer(16)]], float device* emitCdf_1 [[buffer(8)]], float device* emitters_1 [[buffer(7)]], uint device* hashAccum_1 [[buffer(15)]], float device* beautyOut_1 [[buffer(17)]], float device* lightingOut_1 [[buffer(18)]])
{

#line 1200
    thread KernelContext_0 kernelContext_22;

#line 1200
    (&kernelContext_22)->params_0 = params_1;

#line 1200
    (&kernelContext_22)->curIds_0 = curIds_1;

#line 1200
    (&kernelContext_22)->curGuide_0 = curGuide_1;

#line 1200
    (&kernelContext_22)->albedoDepth_0 = albedoDepth_1;

#line 1200
    (&kernelContext_22)->texSpecOut_0 = texSpecOut_1;

#line 1200
    (&kernelContext_22)->materials_0 = materials_1;

#line 1200
    (&kernelContext_22)->texIndirectOut_0 = texIndirectOut_1;

#line 1200
    (&kernelContext_22)->lights_0 = lights_1;

#line 1200
    (&kernelContext_22)->curMotion_0 = curMotion_1;

#line 1200
    (&kernelContext_22)->prevDirect_0 = prevDirect_1;

#line 1200
    (&kernelContext_22)->prevIndirect_0 = prevIndirect_1;

#line 1200
    (&kernelContext_22)->prevSpec_0 = prevSpec_1;

#line 1200
    (&kernelContext_22)->prevEmissive_0 = prevEmissive_1;

#line 1200
    (&kernelContext_22)->scene_0 = scene_1;

#line 1200
    (&kernelContext_22)->instances_0 = instances_1;

#line 1200
    (&kernelContext_22)->indices_0 = indices_1;

#line 1200
    (&kernelContext_22)->uvs_0 = uvs_1;

#line 1200
    (&kernelContext_22)->texHeap_0 = texHeap_1;

#line 1200
    (&kernelContext_22)->envPixels_0 = envPixels_1;

#line 1200
    (&kernelContext_22)->positions_0 = positions_1;

#line 1200
    (&kernelContext_22)->vnormals_0 = vnormals_1;

#line 1200
    (&kernelContext_22)->hashKeys_0 = hashKeys_1;

#line 1200
    (&kernelContext_22)->hashRadiance_0 = hashRadiance_1;

#line 1200
    (&kernelContext_22)->emitCdf_0 = emitCdf_1;

#line 1200
    (&kernelContext_22)->emitters_0 = emitters_1;

#line 1200
    (&kernelContext_22)->hashAccum_0 = hashAccum_1;

#line 1200
    (&kernelContext_22)->beautyOut_0 = beautyOut_1;

#line 1200
    (&kernelContext_22)->lightingOut_0 = lightingOut_1;

    uint w_5 = params_1[0U];
    uint h_5 = params_1[1U];
    uint _S303 = tid_1.x;

#line 1204
    bool useSS_0;

#line 1204
    if(_S303 >= w_5)
    {

#line 1204
        useSS_0 = true;

#line 1204
    }
    else
    {

#line 1204
        useSS_0 = (tid_1.y) >= h_5;

#line 1204
    }

#line 1204
    if(useSS_0)
    {

#line 1205
        return;
    }
    uint2 _S304 = tid_1.xy;

#line 1207
    int2 _S305 = int2(_S304);
    int3 _S306 = int3(_S305, int(0));

#line 1208
    uint2 hid_0 = (((&kernelContext_22)->curIds_0).read(vec<uint,2>(((_S306)).xy), uint(((_S306)).z)).xy);
    uint _S307 = hid_0.x;

#line 1209
    if(_S307 == 0U)
    {

#line 1210
        return;
    }
    uint _S308 = tid_1.y;

#line 1212
    uint pixel_0 = _S308 * w_5 + _S303;
    float4 guide_0 = (((&kernelContext_22)->curGuide_0).read(vec<uint,2>(((_S306)).xy), uint(((_S306)).z)));


    uint _S309 = 4U * pixel_0;

#line 1216
    float depth_1 = (&kernelContext_22)->albedoDepth_0[_S309 + 3U];
    if(depth_1 <= 9.9999997473787516e-06f)
    {

#line 1218
        return;
    }
    uint _S310 = max((&kernelContext_22)->params_0[48U], 1U);
    uint _S311 = max((&kernelContext_22)->params_0[49U], 1U);

#line 1221
    float _S312 = pf_0(2U, &kernelContext_22);

    bool isOrtho_3 = ((&kernelContext_22)->params_0[58U] & 1U) != 0U;

#line 1223
    float _S313 = pf_0(59U, &kernelContext_22);

#line 1223
    float pixelAspect_0;
    if(_S313 > 0.0f)
    {

#line 1224
        float _S314 = pf_0(59U, &kernelContext_22);

#line 1224
        pixelAspect_0 = _S314;

#line 1224
    }
    else
    {

#line 1224
        pixelAspect_0 = 1.0f;

#line 1224
    }
    float aspect_4 = float(_S310) / float(_S311) * pixelAspect_0;

#line 1225
    float _S315 = pf_0(50U, &kernelContext_22);

#line 1225
    float _S316 = pf_0(51U, &kernelContext_22);

    if(_S310 == w_5)
    {

#line 1227
        useSS_0 = _S311 == h_5;

#line 1227
    }
    else
    {

#line 1227
        useSS_0 = false;

#line 1227
    }

#line 1227
    uint2 vbufCoord_0;
    if(useSS_0)
    {

#line 1228
        vbufCoord_0 = _S304;

#line 1228
    }
    else
    {

#line 1230
        uint _S317 = (_S303 * 2U + 1U) * _S310 / (2U * w_5);

#line 1230
        uint _S318 = min(_S317, _S310 - 1U);
        uint _S319 = (_S308 * 2U + 1U) * _S311 / (2U * h_5);

#line 1231
        vbufCoord_0 = uint2(_S318, min(_S319, _S311 - 1U));

#line 1228
    }



    float2 pxRay_0 = float2(float(vbufCoord_0.x) + 0.5f - _S315, float(vbufCoord_0.y) + 0.5f - _S316);

#line 1232
    float _S320 = pf_0(24U, &kernelContext_22);

#line 1232
    float _S321 = pf_0(28U, &kernelContext_22);

#line 1232
    float _S322 = pf_0(32U, &kernelContext_22);
    float3 camOrg_8 = float3(_S320, _S321, _S322);
    thread float3 rayOrg_0;

#line 1234
    thread float3 camDir_1;

#line 1234
    float3 _S323 = pixelRay_0(pxRay_0, _S310, _S311, _S312, aspect_4, isOrtho_3, &rayOrg_0, &camDir_1, &kernelContext_22);


    float3 p_4 = rayOrg_0 + _S323 * float3((depth_1 / max(- camDir_1.z, 9.9999997473787516e-05f))) ;
    float3 wo_1 = - _S323;
    float3 n_11 = normalize(guide_0.xyz);

#line 1239
    float3 n_12;
    if((dot(wo_1, n_11)) < 0.0f)
    {

#line 1240
        n_12 = - n_11;

#line 1240
    }
    else
    {

#line 1240
        n_12 = n_11;

#line 1240
    }


    float3 albedo_1 = float3((&kernelContext_22)->albedoDepth_0[_S309], (&kernelContext_22)->albedoDepth_0[_S309 + 1U], (&kernelContext_22)->albedoDepth_0[_S309 + 2U]);

    uint mi_3 = (hid_0.y - 1U) * 36U;
    float4 _S324 = (((&kernelContext_22)->texSpecOut_0).read(vec<uint,2>(((_S305)).xy)));
    float _S325 = (&kernelContext_22)->materials_0[mi_3 + 6U];
    float _S326 = (&kernelContext_22)->materials_0[mi_3 + 7U];
    float _S327 = _S324.w;

#line 1249
    float rough_0;

#line 1249
    float metallic_0;

#line 1249
    if(_S327 >= 0.0f)
    {
        uint code_0 = uint(round(_S327));
        float sr_0 = float(code_0 & 63U) * 0.01587301678955555f;

        float _S328 = float((code_0 >> 6U) & 31U) * 0.032258063554763794f;

#line 1254
        rough_0 = sr_0 * sr_0;

#line 1254
        metallic_0 = _S328;

#line 1249
    }
    else
    {

#line 1249
        rough_0 = _S326;

#line 1249
        metallic_0 = _S325;

#line 1249
    }

#line 1256
    float transmission_0 = (&kernelContext_22)->materials_0[mi_3 + 8U];
    float _S329 = max((&kernelContext_22)->materials_0[mi_3 + 9U], 1.0010000467300415f);
    float coat_0 = (&kernelContext_22)->materials_0[mi_3 + 15U];
    float coatRough_0 = (&kernelContext_22)->materials_0[mi_3 + 16U];
    float volDensity_0 = (&kernelContext_22)->materials_0[mi_3 + 31U];
    float4 _S330 = (((&kernelContext_22)->texIndirectOut_0).read(vec<uint,2>(((_S305)).xy)));
    float giW_0 = _S330.w;

    uint giFlags_0 = (&kernelContext_22)->params_0[52U];
    if((giFlags_0 & 1U) != 0U)
    {

#line 1265
        useSS_0 = (&kernelContext_22)->params_0[55U] != 0U;

#line 1265
    }
    else
    {

#line 1265
        useSS_0 = false;

#line 1265
    }
    bool useSpec_0 = (giFlags_0 & 2U) != 0U;
    bool useCache_0 = (giFlags_0 & 4U) != 0U;
    bool useAo_0 = (giFlags_0 & 8U) != 0U;

#line 1268
    float _S331 = pf_0(53U, &kernelContext_22);
    float _S332 = max(_S331, 0.019999999552965164f);

#line 1269
    float _S333 = pf_0(54U, &kernelContext_22);

#line 1269
    float _S334 = pf_0(56U, &kernelContext_22);

    float _S335 = max(_S334, 0.05000000074505806f);

#line 1271
    float _S336 = pf_0(57U, &kernelContext_22);
    float aoStrength_1 = clamp(_S336, 0.0f, 2.0f);
    bool multiscatter_0 = (&kernelContext_22)->params_0[10U] != 0U;

    uint frameIdx_0 = (&kernelContext_22)->params_0[4U];
    uint seed_6 = ((pixel_0 * 747796405U) ^ (frameIdx_0 * 2654435761U)) ^ 1337U;
    float3 giOrigin_0 = p_4 + n_12 * float3(max(_S332 * 0.05000000074505806f, 0.0020000000949949026f)) ;

    float _S337 = max(dot(wo_1, n_12), 9.9999997473787516e-05f);
    float _S338 = max(rough_0 * rough_0, 0.0010000000474974513f);
    float _S339 = max(coatRough_0 * coatRough_0, 0.0010000000474974513f);
    float fSel_0 = fresnelDielectric_0(_S337, _S329);

#line 1282
    bool willTraceSpec_0;
    if(multiscatter_0)
    {

#line 1283
        willTraceSpec_0 = transmission_0 < 1.0f;

#line 1283
    }
    else
    {

#line 1283
        willTraceSpec_0 = false;

#line 1283
    }

#line 1283
    float fSelEval_0;
    if(willTraceSpec_0)
    {

#line 1284
        float _S340 = ggxAlbedo_0(_S337, _S338, &kernelContext_22);

#line 1284
        fSelEval_0 = fSel_0 * _S340;

#line 1284
    }
    else
    {

#line 1284
        fSelEval_0 = fSel_0;

#line 1284
    }

    float coatP_0 = coat_0 * fresnelDielectric_0(_S337, 1.5f);
    if(multiscatter_0)
    {

#line 1287
        willTraceSpec_0 = coat_0 > 0.0f;

#line 1287
    }
    else
    {

#line 1287
        willTraceSpec_0 = false;

#line 1287
    }

#line 1287
    float coatAtten_0;
    if(willTraceSpec_0)
    {

#line 1288
        float _S341 = ggxAlbedo_0(_S337, _S339, &kernelContext_22);

#line 1288
        coatAtten_0 = coatP_0 * _S341;

#line 1288
    }
    else
    {

#line 1288
        coatAtten_0 = coatP_0;

#line 1288
    }

    if(useSpec_0)
    {

#line 1290
        if(rough_0 < 0.44999998807907104f)
        {

#line 1290
            willTraceSpec_0 = true;

#line 1290
        }
        else
        {

#line 1290
            willTraceSpec_0 = metallic_0 > 0.25f;

#line 1290
        }

#line 1290
        if(willTraceSpec_0)
        {

#line 1290
            willTraceSpec_0 = true;

#line 1290
        }
        else
        {

#line 1290
            willTraceSpec_0 = coat_0 > 0.10000000149011612f;

#line 1290
        }

#line 1290
        if(willTraceSpec_0)
        {

#line 1290
            willTraceSpec_0 = true;

#line 1290
        }
        else
        {

#line 1290
            willTraceSpec_0 = transmission_0 > 0.0099999997764825821f;

#line 1290
        }

#line 1290
    }
    else
    {

#line 1290
        willTraceSpec_0 = false;

#line 1290
    }
    float _S342 = 1.0f - metallic_0;

#line 1291
    float _S343 = 1.0f - coatAtten_0;

#line 1291
    float kD_0 = _S342 * (1.0f - transmission_0) * (1.0f - fSelEval_0) * _S343;


    float3 diffBrdfWeight_0 = float3(kD_0)  * albedo_1;

#line 1294
    bool ssrHit_0;
    if(!willTraceSpec_0)
    {

#line 1295
        ssrHit_0 = transmission_0 < 0.0099999997764825821f;

#line 1295
    }
    else
    {

#line 1295
        ssrHit_0 = false;

#line 1295
    }

#line 1295
    float3 diffBrdfWeight_1;

#line 1295
    if(ssrHit_0)
    {

#line 1295
        diffBrdfWeight_1 = diffBrdfWeight_0 + float3((_S342 * fSelEval_0 * _S343)) ;

#line 1295
    }
    else
    {

#line 1295
        diffBrdfWeight_1 = diffBrdfWeight_0;

#line 1295
    }

#line 1300
    float3 _S344 = float3(0.0f) ;
    float3 _S345 = float3(0.0010000000474974513f) ;

#line 1301
    if(any(diffBrdfWeight_1 > _S345))
    {

#line 1301
        ssrHit_0 = giW_0 > 0.0010000000474974513f;

#line 1301
    }
    else
    {

#line 1301
        ssrHit_0 = false;

#line 1301
    }

#line 1301
    if(ssrHit_0)
    {

#line 1301
        ssrHit_0 = volDensity_0 <= 0.0f;

#line 1301
    }
    else
    {

#line 1301
        ssrHit_0 = false;

#line 1301
    }

#line 1301
    float3 indirectDiffuse_0;

#line 1301
    if(ssrHit_0)
    {
        float2 bnDiff_0 = stBlueNoise2_0(_S304, frameIdx_0, 0U);
        float3 wiDiff_0 = cosineHemisphere_0(bnDiff_0.x, bnDiff_0.y, n_12);

        thread float3 incomingDiff_0 = _S344;

        if(useSS_0)
        {

#line 1308
            bool _S346 = screenSpaceTrace_0(giOrigin_0, wiDiff_0, float(w_5), float(h_5), aspect_4, _S312, _S332, false, stBlueNoise2_0(_S304, frameIdx_0, 1U).x, &incomingDiff_0, &kernelContext_22);

#line 1308
            ssrHit_0 = _S346;

#line 1308
        }
        else
        {

#line 1308
            ssrHit_0 = false;

#line 1308
        }

#line 1314
        if(!ssrHit_0)
        {

#line 1314
            float3 _S347 = traceRtBounce_0(giOrigin_0, wiDiff_0, camOrg_8, _S332, useCache_0, false, seed_6 + 17U, &kernelContext_22);

            incomingDiff_0 = _S347;

#line 1314
        }



        incomingDiff_0 = clampFirefly_0(max(incomingDiff_0, _S344), _S333);



        if(useCache_0)
        {

#line 1322
            hashDeposit_0(p_4, n_12, camOrg_8, _S332, incomingDiff_0, &kernelContext_22);

#line 1322
        }

#line 1322
        indirectDiffuse_0 = diffBrdfWeight_1 * incomingDiff_0;

#line 1301
    }
    else
    {

#line 1301
        indirectDiffuse_0 = _S344;

#line 1301
    }

#line 1327
    float sssMat_0 = (&kernelContext_22)->materials_0[mi_3 + 24U];

    if(sssMat_0 > 0.0010000000474974513f)
    {

#line 1329
        ssrHit_0 = kD_0 > 0.0010000000474974513f;

#line 1329
    }
    else
    {

#line 1329
        ssrHit_0 = false;

#line 1329
    }

#line 1329
    if(ssrHit_0)
    {

#line 1329
        ssrHit_0 = giW_0 > 0.0010000000474974513f;

#line 1329
    }
    else
    {

#line 1329
        ssrHit_0 = false;

#line 1329
    }

#line 1329
    if(ssrHit_0)
    {

#line 1329
        ssrHit_0 = volDensity_0 <= 0.0f;

#line 1329
    }
    else
    {

#line 1329
        ssrHit_0 = false;

#line 1329
    }

#line 1329
    float gtao_0;

#line 1329
    float3 hT_0;

#line 1329
    float3 addedSpec_0;

#line 1329
    float3 indirectDiffuse_1;

#line 1329
    if(ssrHit_0)
    {

        float3 aSss_0 = clamp(albedo_1, _S345, float3(0.99900001287460327f) );

        float3 sssDiffLen_0 = float3((&kernelContext_22)->materials_0[mi_3 + 25U], (&kernelContext_22)->materials_0[mi_3 + 26U], (&kernelContext_22)->materials_0[mi_3 + 27U]) * rsqrt(max(float3(1.0f)  - (float3(1.0f)  - exp(aSss_0 * (float3(-5.094059944152832f)  + aSss_0 * (float3(2.6118800640106201f)  - aSss_0 * float3(4.3180499076843262f) )))), float3(0.014999999664723873f) )) * float3(1.1499999761581421f) ;
        float _S348 = max(sssDiffLen_0.x, max(sssDiffLen_0.y, sssDiffLen_0.z));
        if(_S348 > 9.9999997473787516e-05f)
        {
            uint targetInst_0 = _S307 - 1U;

#line 1338
            uint _S349 = recvMask_0(targetInst_0, &kernelContext_22);

            uint _S350 = (&kernelContext_22)->params_0[5U];

#line 1340
            uint li_1 = 0U;
            for(;;)
            {

#line 1341
                if(li_1 < _S350)
                {
                }
                else
                {

#line 1341
                    break;
                }
                uint o_6 = li_1 * 16U;
                uint kind_1 = (&kernelContext_22)->lights_0[o_6];
                if(kind_1 == 3U)
                {

#line 1345
                    ssrHit_0 = true;

#line 1345
                }
                else
                {

#line 1345
                    ssrHit_0 = ((&kernelContext_22)->lights_0[o_6 + 14U] & _S349) == 0U;

#line 1345
                }

#line 1345
                if(ssrHit_0)
                {

#line 1345
                    indirectDiffuse_1 = indirectDiffuse_0;
                    li_1 = li_1 + 1U;

#line 1346
                    indirectDiffuse_0 = indirectDiffuse_1;

#line 1341
                    continue;
                }

#line 1347
                float3 col_1 = float3((as_type<float>(((&kernelContext_22)->lights_0[o_6 + 1U]))), (as_type<float>(((&kernelContext_22)->lights_0[o_6 + 2U]))), (as_type<float>(((&kernelContext_22)->lights_0[o_6 + 3U])))) * float3((as_type<float>(((&kernelContext_22)->lights_0[o_6 + 4U])))) ;
                float3 vec_1 = float3((as_type<float>(((&kernelContext_22)->lights_0[o_6 + 5U]))), (as_type<float>(((&kernelContext_22)->lights_0[o_6 + 6U]))), (as_type<float>(((&kernelContext_22)->lights_0[o_6 + 7U]))));



                if(kind_1 == 1U)
                {

#line 1352
                    hT_0 = - normalize(vec_1);

#line 1352
                    gtao_0 = 1.00000001504746622e+30f;

#line 1352
                    addedSpec_0 = col_1;

#line 1352
                }
                else
                {

#line 1360
                    float3 toL_2 = vec_1 - p_4;
                    float d2_2 = dot(toL_2, toL_2);
                    float dist_3 = sqrt(d2_2);
                    float3 wi_3 = toL_2 / float3(max(dist_3, 9.9999997473787516e-06f)) ;
                    float3 liRad_2 = col_1 / float3(max(d2_2, 9.9999997473787516e-05f)) ;
                    if(kind_1 == 2U)
                    {

                        float att_1 = saturate(dot(float3((as_type<float>(((&kernelContext_22)->lights_0[o_6 + 8U]))), (as_type<float>(((&kernelContext_22)->lights_0[o_6 + 9U]))), (as_type<float>(((&kernelContext_22)->lights_0[o_6 + 10U])))), - wi_3) * (as_type<float>(((&kernelContext_22)->lights_0[o_6 + 11U]))) + (as_type<float>(((&kernelContext_22)->lights_0[o_6 + 12U]))));

#line 1368
                        hT_0 = liRad_2 * float3((att_1 * att_1)) ;

#line 1365
                    }
                    else
                    {

#line 1365
                        hT_0 = liRad_2;

#line 1365
                    }

#line 1351
                    float3 _S351 = hT_0;

#line 1351
                    hT_0 = wi_3;

#line 1351
                    gtao_0 = dist_3;

#line 1351
                    addedSpec_0 = _S351;
                }

#line 1372
                if((dot(n_12, hT_0)) < 0.05000000074505806f)
                {

                    thread RayDesc_0 sr_1;
                    (&sr_1)->Origin_0 = p_4 - n_12 * float3(0.0040000001899898052f) ;
                    (&sr_1)->Direction_0 = hT_0;
                    (&sr_1)->TMin_0 = 0.0f;
                    (&sr_1)->TMax_0 = _S348 * 3.0f;
                    thread raytracing::intersection_query<raytracing::triangle_data, raytracing::instancing> sq_0;
                    (&sq_0)->reset({ (sr_1.Origin_0), (sr_1.Direction_0), (sr_1.TMin_0), (sr_1.TMax_0) }, ((&kernelContext_22)->scene_0), (255U), _slang_ray_flags_to_intersection_params((1U)));
                    for(;;)
                    {

#line 1382
                        bool _S352 = ((&sq_0)->next());

#line 1382
                        if(_S352)
                        {
                        }
                        else
                        {

#line 1382
                            break;
                        }

#line 1382
                    }
                    uint _S353 = (_slang_committed_intersection_type_to_uint((&sq_0)->get_committed_intersection_type()));

#line 1383
                    bool _S354;

#line 1383
                    if(_S353 == 1U)
                    {

#line 1383
                        uint _S355 = ((&sq_0)->get_committed_instance_id());

#line 1383
                        _S354 = _S355 == targetInst_0;

#line 1383
                    }
                    else
                    {

#line 1383
                        _S354 = false;

#line 1383
                    }

#line 1383
                    if(_S354)
                    {
                        float thick_0 = ((&sq_0)->get_committed_distance());
                        if(thick_0 > 0.0040000001899898052f)
                        {
                            uint ei_0 = targetInst_0 * 16U;
                            uint _S356 = (&kernelContext_22)->instances_0[ei_0 + 1U];

#line 1389
                            uint _S357 = ((&sq_0)->get_committed_primitive_id());

#line 1389
                            uint etri_0 = _S356 + 3U * _S357;
                            uint evo_0 = (&kernelContext_22)->instances_0[ei_0];

#line 1390
                            InstXform_0 _S358 = loadInstXform_0(ei_0 + 4U, &kernelContext_22);

#line 1390
                            float3 _S359 = vertexPos_0((&kernelContext_22)->indices_0[etri_0] + evo_0, &kernelContext_22);

#line 1390
                            thread InstXform_0 _S360 = _S358;

#line 1390
                            float3 _S361 = xformPoint_0(&_S360, _S359);

#line 1390
                            float3 _S362 = vertexPos_0((&kernelContext_22)->indices_0[etri_0 + 1U] + evo_0, &kernelContext_22);

#line 1390
                            thread InstXform_0 _S363 = _S358;

#line 1390
                            float3 _S364 = xformPoint_0(&_S363, _S362);

#line 1390
                            float3 _S365 = vertexPos_0((&kernelContext_22)->indices_0[etri_0 + 2U] + evo_0, &kernelContext_22);

#line 1390
                            thread InstXform_0 _S366 = _S358;

#line 1390
                            float3 _S367 = xformPoint_0(&_S366, _S365);

#line 1395
                            float3 nExit_0 = normalize(cross(_S364 - _S361, _S367 - _S361));
                            if((dot(hT_0, nExit_0)) > 0.0f)
                            {

#line 1396
                                float _S368 = shadowTransmittanceGi_0((&sr_1)->Origin_0 + hT_0 * float3(thick_0)  + nExit_0 * float3(0.0030000000260770321f) , hT_0, gtao_0 * 0.99900001287460327f, &kernelContext_22);



                                if(_S368 > 0.0f)
                                {

#line 1400
                                    indirectDiffuse_1 = indirectDiffuse_0 + diffBrdfWeight_0 / float3(3.1415927410125732f)  * float3(sssMat_0)  * exp(float3(- thick_0)  / max(sssDiffLen_0, _S345)) * float3(_S368)  * float3((0.30000001192092896f + 0.69999998807907104f * saturate(dot(nExit_0, hT_0))))  * addedSpec_0;

#line 1400
                                }
                                else
                                {

#line 1400
                                    indirectDiffuse_1 = indirectDiffuse_0;

#line 1400
                                }

#line 1396
                            }
                            else
                            {

#line 1396
                                indirectDiffuse_1 = indirectDiffuse_0;

#line 1396
                            }

#line 1386
                        }
                        else
                        {

#line 1386
                            indirectDiffuse_1 = indirectDiffuse_0;

#line 1386
                        }

#line 1383
                    }
                    else
                    {

#line 1383
                        indirectDiffuse_1 = indirectDiffuse_0;

#line 1383
                    }

#line 1372
                }
                else
                {

#line 1372
                    indirectDiffuse_1 = indirectDiffuse_0;

#line 1372
                }

#line 1341
                li_1 = li_1 + 1U;

#line 1341
                indirectDiffuse_0 = indirectDiffuse_1;

#line 1341
            }

#line 1341
            indirectDiffuse_1 = indirectDiffuse_0;

#line 1336
        }
        else
        {

#line 1336
            indirectDiffuse_1 = indirectDiffuse_0;

#line 1336
        }

#line 1329
    }
    else
    {

#line 1329
        indirectDiffuse_1 = indirectDiffuse_0;

#line 1329
    }

#line 1413
    float effAoStrength_0 = aoStrength_1 * (1.0f - 0.55000001192092896f * clamp(sssMat_0, 0.0f, 1.0f));
    if(useAo_0)
    {

#line 1414
        ssrHit_0 = effAoStrength_0 > 0.0010000000474974513f;

#line 1414
    }
    else
    {

#line 1414
        ssrHit_0 = false;

#line 1414
    }

#line 1414
    if(ssrHit_0)
    {

#line 1414
        ssrHit_0 = giW_0 > 0.0010000000474974513f;

#line 1414
    }
    else
    {

#line 1414
        ssrHit_0 = false;

#line 1414
    }

#line 1414
    if(ssrHit_0)
    {

#line 1414
        ssrHit_0 = volDensity_0 <= 0.0f;

#line 1414
    }
    else
    {

#line 1414
        ssrHit_0 = false;

#line 1414
    }

#line 1414
    if(ssrHit_0)
    {

#line 1414
        ssrHit_0 = transmission_0 < 0.5f;

#line 1414
    }
    else
    {

#line 1414
        ssrHit_0 = false;

#line 1414
    }
    if(ssrHit_0)
    {

#line 1415
        float _S369 = evalGtao_0(_S304, p_4, n_12, depth_1, w_5, h_5, aspect_4, _S312, camOrg_8, _S335, effAoStrength_0, seed_6, &kernelContext_22);

#line 1415
        gtao_0 = _S369;

#line 1415
    }
    else
    {

#line 1415
        gtao_0 = 1.0f;

#line 1415
    }

    bool _S370 = gtao_0 < 0.99900001287460327f;

#line 1417
    if(_S370)
    {

#line 1417
        indirectDiffuse_1 = indirectDiffuse_1 * gtaoMultiBounce_0(gtao_0, albedo_1);

#line 1417
    }

#line 1417
    float3 _S371 = float3(giW_0) ;



    float3 finalInd_0 = _S330.xyz + _S371 * indirectDiffuse_1;
    (&kernelContext_22)->texIndirectOut_0.write(float4(finalInd_0, 0.0f),_S304);

#line 1422
    float effRough_0;



    if(coat_0 > 0.34999999403953552f)
    {

#line 1426
        effRough_0 = min(rough_0, coatRough_0);

#line 1426
    }
    else
    {

#line 1426
        effRough_0 = rough_0;

#line 1426
    }
    float _S372 = max(effRough_0 * effRough_0, 0.0010000000474974513f);

#line 1427
    float specMaxRad_0;
    if(_S333 > 0.0f)
    {

#line 1428
        specMaxRad_0 = _S333 * 4.0f;

#line 1428
    }
    else
    {

#line 1428
        specMaxRad_0 = 0.0f;

#line 1428
    }
    if(willTraceSpec_0)
    {
        float2 bnSpec_0 = stBlueNoise2_0(_S304, frameIdx_0, 2U);

        if(effRough_0 < 0.02500000037252903f)
        {

#line 1433
            hT_0 = n_12;

#line 1433
        }
        else
        {

#line 1433
            hT_0 = sampleVndfWorld_0(wo_1, n_12, _S372, bnSpec_0.x, bnSpec_0.y);

#line 1433
        }

        float3 wiSpec_0 = normalize(reflect(- wo_1, hT_0));
        float wiN_0 = dot(wiSpec_0, n_12);
        if(wiN_0 > 0.0f)
        {
            thread float3 specRad_0 = _S344;

            if(useSS_0)
            {

#line 1441
                useSS_0 = transmission_0 < 0.05000000074505806f;

#line 1441
            }
            else
            {

#line 1441
                useSS_0 = false;

#line 1441
            }

#line 1441
            if(useSS_0)
            {

#line 1441
                bool _S373 = screenSpaceTrace_0(giOrigin_0, wiSpec_0, float(w_5), float(h_5), aspect_4, _S312, _S332, true, stBlueNoise2_0(_S304, frameIdx_0, 3U).x, &specRad_0, &kernelContext_22);

#line 1441
                ssrHit_0 = _S373;

#line 1441
            }
            else
            {

#line 1441
                ssrHit_0 = false;

#line 1441
            }

#line 1447
            if(!ssrHit_0)
            {

#line 1447
                float3 _S374 = traceSpecularChain_0(giOrigin_0, wiSpec_0, float3(1.0f) , camOrg_8, _S332, useCache_0, seed_6 + 89U, &kernelContext_22);

                specRad_0 = _S374;

#line 1447
            }

#line 1452
            specRad_0 = clampFirefly_0(max(specRad_0, _S344), specMaxRad_0);
            float _S375 = max(dot(wo_1, hT_0), 9.9999997473787516e-05f);

#line 1453
            float gBase_0;
            if(rough_0 < 0.02500000037252903f)
            {

#line 1454
                gBase_0 = 1.0f;

#line 1454
            }
            else
            {

#line 1454
                gBase_0 = G1_0(wiN_0, _S338);

#line 1454
            }

#line 1454
            float gCoat_0;
            if(coatRough_0 < 0.02500000037252903f)
            {

#line 1455
                gCoat_0 = 1.0f;

#line 1455
            }
            else
            {

#line 1455
                gCoat_0 = G1_0(wiN_0, _S339);

#line 1455
            }
            if(multiscatter_0)
            {

#line 1456
                useSS_0 = metallic_0 > 0.0f;

#line 1456
            }
            else
            {

#line 1456
                useSS_0 = false;

#line 1456
            }

#line 1456
            if(useSS_0)
            {

#line 1456
                useSS_0 = rough_0 >= 0.02500000037252903f;

#line 1456
            }
            else
            {

#line 1456
                useSS_0 = false;

#line 1456
            }
            if(useSS_0)
            {

#line 1457
                float _S376 = ggxAlbedo_0(_S337, _S338, &kernelContext_22);

#line 1457
                addedSpec_0 = float3(1.0f)  + albedo_1 * float3((1.0f / max(_S376, 0.05000000074505806f) - 1.0f)) ;

#line 1457
            }
            else
            {

#line 1457
                addedSpec_0 = float3(1.0f) ;

#line 1457
            }

#line 1463
            float3 F_0 = mix(float3(fresnelDielectric_0(_S375, _S329)) , schlick_0(albedo_1, _S375) * addedSpec_0, float3(metallic_0) ) * float3(gBase_0)  * float3(_S343)  + float3((coat_0 * fresnelDielectric_0(_S375, 1.5f) * gCoat_0)) ;

#line 1463
            float specAo_0;


            if(_S370)
            {

#line 1466
                specAo_0 = mix(1.0f, saturate(pow(_S337 + gtao_0, exp2(-16.0f * effRough_0 - 1.0f)) - 1.0f + gtao_0), clamp(aoStrength_1 * 0.64999997615814209f, 0.0f, 1.0f));

#line 1466
            }
            else
            {

#line 1466
                specAo_0 = 1.0f;

#line 1466
            }

#line 1466
            addedSpec_0 = F_0 * specRad_0 * float3(specAo_0) ;

#line 1437
        }
        else
        {

#line 1437
            addedSpec_0 = _S344;

#line 1437
        }

#line 1429
    }
    else
    {

#line 1429
        addedSpec_0 = _S344;

#line 1429
    }

#line 1473
    if(transmission_0 > 0.0010000000474974513f)
    {

#line 1473
        useSS_0 = metallic_0 < 0.99900001287460327f;

#line 1473
    }
    else
    {

#line 1473
        useSS_0 = false;

#line 1473
    }

#line 1473
    if(useSS_0)
    {
        float2 bnTr_0 = stBlueNoise2_0(_S304, frameIdx_0, 4U);

        if(rough_0 > 0.019999999552965164f)
        {

#line 1477
            hT_0 = sampleVndfWorld_0(wo_1, n_12, _S338, bnTr_0.x, bnTr_0.y);

#line 1477
        }
        else
        {

#line 1477
            hT_0 = n_12;

#line 1477
        }

        if((dot(wo_1, hT_0)) <= 0.0f)
        {

#line 1479
            hT_0 = n_12;

#line 1479
        }

        float _S377 = max(dot(wo_1, hT_0), 9.9999997473787516e-05f);
        float fEntry_0 = fresnelDielectric_0(_S377, _S329);
        float r_5 = 1.0f / _S329;
        float _S378 = r_5 * r_5;

#line 1484
        float k_3 = 1.0f - _S378 * (1.0f - _S377 * _S377);
        if(k_3 > 0.0f)
        {
            float3 _S379 = - wo_1 * float3(r_5) ;

#line 1487
            float3 wiTrans_0 = normalize(_S379 + float3((r_5 * _S377 - sqrt(k_3)))  * hT_0);

#line 1487
            float3 wiTrans_1;
            if((dot(wiTrans_0, n_12)) >= 0.0f)
            {

#line 1488
                wiTrans_1 = normalize(_S379 + float3((r_5 * _S337 - sqrt(max(1.0f - _S378 * (1.0f - _S337 * _S337), 0.0f))))  * n_12);

#line 1488
            }
            else
            {

#line 1488
                wiTrans_1 = wiTrans_0;

#line 1488
            }

#line 1488
            float3 _S380 = traceSpecularChain_0(p_4 - n_12 * float3(max(_S332 * 0.019999999552965164f, 0.0020000000949949026f)) , wiTrans_1, albedo_1 * float3(_S342)  * float3(transmission_0)  * float3((1.0f - fEntry_0))  * float3(_S378) , camOrg_8, _S332, useCache_0, seed_6 + 193U, &kernelContext_22);

#line 1488
            addedSpec_0 = addedSpec_0 + clampFirefly_0(max(_S380, _S344), specMaxRad_0);

#line 1485
        }

#line 1473
    }

#line 1502
    float3 finalSpecAdd_0 = _S371 * addedSpec_0;
    if(any(finalSpecAdd_0 > _S344))
    {

#line 1503
        useSS_0 = true;

#line 1503
    }
    else
    {

#line 1503
        useSS_0 = _S327 != 0.0f;

#line 1503
    }

#line 1503
    if(useSS_0)
    {
        (&kernelContext_22)->texSpecOut_0.write(float4(_S324.xyz + finalSpecAdd_0, 0.0f),_S304);

#line 1503
    }

#line 1509
    if((&kernelContext_22)->params_0[47U] == 0U)
    {
        uint _S381 = 3U * pixel_0;

#line 1511
        float device* _S382 = (&kernelContext_22)->beautyOut_0+_S381;

#line 1511
        float _S383 = finalSpecAdd_0.x;

#line 1511
        *_S382 = *_S382 + (giW_0 * indirectDiffuse_1.x + _S383);
        float device* _S384 = (&kernelContext_22)->beautyOut_0+(_S381 + 1U);

#line 1512
        float _S385 = finalSpecAdd_0.y;

#line 1512
        *_S384 = *_S384 + (giW_0 * indirectDiffuse_1.y + _S385);
        float device* _S386 = (&kernelContext_22)->beautyOut_0+(_S381 + 2U);

#line 1513
        float _S387 = finalSpecAdd_0.z;

#line 1513
        *_S386 = *_S386 + (giW_0 * indirectDiffuse_1.z + _S387);
        if((&kernelContext_22)->params_0[12U] != 0U)
        {
            uint lo_1 = 65U * pixel_0;
            *((&kernelContext_22)->lightingOut_0+(lo_1 + 3U)) = finalInd_0.x;
            *((&kernelContext_22)->lightingOut_0+(lo_1 + 4U)) = finalInd_0.y;
            *((&kernelContext_22)->lightingOut_0+(lo_1 + 5U)) = finalInd_0.z;
            float device* _S388 = (&kernelContext_22)->lightingOut_0+(lo_1 + 6U);

#line 1520
            *_S388 = *_S388 + _S383;
            float device* _S389 = (&kernelContext_22)->lightingOut_0+(lo_1 + 7U);

#line 1521
            *_S389 = *_S389 + _S385;
            float device* _S390 = (&kernelContext_22)->lightingOut_0+(lo_1 + 8U);

#line 1522
            *_S390 = *_S390 + _S387;

#line 1514
        }

#line 1509
    }

#line 1525
    return;
}

