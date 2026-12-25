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
            

#line 80 "shaders/include/pt_core.slang"
constant bool fc_alphaCompiled_0 [[function_constant(6)]];
constant bool alphaCompiled_0 = is_function_constant_defined(fc_alphaCompiled_0) ? fc_alphaCompiled_0 : true;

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


#line 21 "shaders/include/vcm_core.slang"
struct KernelContext_0
{
    uint device* vcmParams_0;
    uint device* params_0;
    uint device* vcmLightPaths_0;
    float device* vcmLightWeights_0;
    uint device* lights_0;
    uint device* vcmGuideHist_0;
    float device* emitCdf_0;
    float device* emitters_0;
    float device* envMarginal_0;
    float device* envCond_0;
    float device* envPixels_0;
    metal::raytracing::acceleration_structure<metal::raytracing::instancing> scene_0;
    uint device* instances_0;
    float device* materials_0;
    uint device* indices_0;
    float device* uvs_0;
    uint device* texInfo_0;
    TexHeap_default_0 constant* texHeap_0;
    uint device* vcmCounters_0;
    uint device* vcmLightImage_0;
    float device* positions_0;
    float device* vnormals_0;
    uint device* vcmLightVerts_0;
    uint device* vcmGridCounts_0;
};


#line 325
float vpf_0(uint i_0, KernelContext_0 thread* kernelContext_0)
{

#line 325
    return (as_type<float>((kernelContext_0->vcmParams_0[i_0])));
}


#line 326
bool vcmVcEnabled_0(KernelContext_0 thread* kernelContext_1)
{

#line 326
    return (kernelContext_1->vcmParams_0[int(3)] & 1U) != 0U;
}


#line 327
bool vcmVmEnabled_0(KernelContext_0 thread* kernelContext_2)
{

#line 327
    return (kernelContext_2->vcmParams_0[int(3)] & 2U) != 0U;
}


#line 328
bool vcmLtEnabled_0(KernelContext_0 thread* kernelContext_3)
{

#line 328
    return (kernelContext_3->vcmParams_0[int(3)] & 4U) != 0U;
}


#line 100 "shaders/include/pt_core.slang"
uint pcg_0(uint v_0)
{
    uint s_0 = v_0 * 747796405U + 2891336453U;
    uint w_0 = ((s_0 >> ((s_0 >> 28U) + 4U)) ^ s_0) * 277803737U;
    return (w_0 >> 22U) ^ w_0;
}

struct Rng_0
{
    uint state_0;
};


#line 110
float Rng_next_0(Rng_0 thread* this_0)
{
    uint _S1 = pcg_0(this_0->state_0);

#line 112
    this_0->state_0 = _S1;
    return float(_S1 >> 8U) * 5.9604644775390625e-08f;
}


#line 464
uint sampleAlias_0(float device* table_0, uint base_0, uint n_0, float u_0)
{
    float x_1 = u_0 * float(n_0);
    uint _S2 = min(uint(x_1), n_0 - 1U);

    uint _S3 = base_0 + 2U * _S2;

#line 469
    uint _S4;

#line 469
    if((x_1 - float(_S2)) < table_0[_S3])
    {

#line 469
        _S4 = _S2;

#line 469
    }
    else
    {

#line 469
        _S4 = (as_type<uint>((table_0[_S3 + 1U])));

#line 469
    }

#line 469
    return _S4;
}


#line 288
void basis_0(float3 n_1, float3 thread* t_0, float3 thread* b_0)
{

#line 288
    float3 a_0;

    if((abs(n_1.x)) > 0.89999997615814209f)
    {

#line 290
        a_0 = float3(0.0f, 1.0f, 0.0f);

#line 290
    }
    else
    {

#line 290
        a_0 = float3(1.0f, 0.0f, 0.0f);

#line 290
    }
    float3 _S5 = normalize(cross(n_1, a_0));

#line 291
    *b_0 = _S5;
    *t_0 = cross(_S5, n_1);
    return;
}


#line 329 "shaders/include/vcm_core.slang"
bool vcmGuideEnabled_0(KernelContext_0 thread* kernelContext_4)
{

#line 329
    return (kernelContext_4->vcmParams_0[int(3)] & 8U) != 0U;
}


#line 89
float4 vcmLoadCaster_0(uint ci_0, KernelContext_0 thread* kernelContext_5)
{
    uint o_0 = kernelContext_5->vcmParams_0[int(19)] + ci_0 * 4U;
    return float4(kernelContext_5->vcmLightWeights_0[o_0], kernelContext_5->vcmLightWeights_0[o_0 + 1U], kernelContext_5->vcmLightWeights_0[o_0 + 2U], kernelContext_5->vcmLightWeights_0[o_0 + 3U]);
}


#line 1281
float2 vcmConcentricDisk_0(float u1_0, float u2_0)
{
    float r_0 = sqrt(u1_0);
    float phi_0 = 6.2831854820251465f * u2_0;
    return float2(r_0 * cos(phi_0), r_0 * sin(phi_0));
}


#line 294
float vcmDirLightPosPdf_0(float3 worldPos_0, float3 lightDir_0, KernelContext_0 thread* kernelContext_6)
{

#line 294
    float _S6 = vpf_0(4U, kernelContext_6);

#line 294
    float _S7 = vpf_0(5U, kernelContext_6);

#line 294
    float _S8 = vpf_0(6U, kernelContext_6);

    float3 sceneCenter_0 = float3(_S6, _S7, _S8);

#line 296
    float _S9 = vpf_0(7U, kernelContext_6);

    float fullDiskPdf_0 = 1.0f / (3.1415927410125732f * _S9 * _S9);

#line 298
    bool _S10 = vcmGuideEnabled_0(kernelContext_6);

#line 298
    uint casterCount_0;
    if(_S10)
    {

#line 299
        casterCount_0 = kernelContext_6->vcmParams_0[int(20)];

#line 299
    }
    else
    {

#line 299
        casterCount_0 = 0U;

#line 299
    }
    if(casterCount_0 == 0U)
    {

#line 301
        return fullDiskPdf_0;
    }
    float3 dScene_0 = worldPos_0 - sceneCenter_0;
    float3 perpScene_0 = dScene_0 - lightDir_0 * float3(dot(dScene_0, lightDir_0)) ;

#line 304
    float pdf_0;
    if((dot(perpScene_0, perpScene_0)) <= (_S9 * _S9))
    {

#line 305
        pdf_0 = 0.5f * fullDiskPdf_0;

#line 305
    }
    else
    {

#line 305
        pdf_0 = 0.0f;

#line 305
    }

#line 305
    uint ci_1 = 0U;

#line 305
    float casterPdfSum_0 = 0.0f;


    for(;;)
    {

#line 308
        if(ci_1 < casterCount_0)
        {
        }
        else
        {

#line 308
            break;
        }

#line 308
        float4 _S11 = vcmLoadCaster_0(ci_1, kernelContext_6);


        float3 dC_0 = worldPos_0 - _S11.xyz;
        float3 perpC_0 = dC_0 - lightDir_0 * float3(dot(dC_0, lightDir_0)) ;
        float _S12 = _S11.w;

#line 313
        if((dot(perpC_0, perpC_0)) <= (_S12 * _S12))
        {

#line 313
            casterPdfSum_0 = casterPdfSum_0 + 1.0f / (3.1415927410125732f * _S12 * _S12);

#line 313
        }

#line 308
        ci_1 = ci_1 + 1U;

#line 308
    }

#line 317
    return pdf_0 + 0.5f * (casterPdfSum_0 / float(casterCount_0));
}


#line 333
float vcmMis_0(float x_2)
{

#line 333
    return x_2 * x_2;
}


#line 51
uint vcmDirToGuideBin_0(float3 dir_0)
{
    float phi_1 = atan2(dir_0.z, dir_0.x);

#line 53
    float phi_2;
    if(phi_1 < 0.0f)
    {

#line 54
        phi_2 = phi_1 + 6.2831854820251465f;

#line 54
    }
    else
    {

#line 54
        phi_2 = phi_1;

#line 54
    }



    return min(uint((clamp(dir_0.y, -1.0f, 1.0f) * 0.5f + 0.5f) * 16.0f), 15U) * 16U + min(uint(phi_2 * 2.5464789867401123f), 15U);
}


#line 215
float vcmSpotLightDirPdf_0(float3 lightPos_0, float3 spotAxis_0, float cosOuter_0, float3 dir_1, KernelContext_0 thread* kernelContext_7)
{

    if((dot(spotAxis_0, dir_1)) < cosOuter_0)
    {

#line 219
        return 0.0f;
    }

#line 220
    float unifPdf_0 = 1.0f / (6.2831854820251465f * max(1.0f - cosOuter_0, 9.9999997473787516e-06f));

#line 220
    bool _S13 = vcmGuideEnabled_0(kernelContext_7);

#line 220
    uint casterCount_1;
    if(_S13)
    {

#line 221
        casterCount_1 = kernelContext_7->vcmParams_0[int(20)];

#line 221
    }
    else
    {

#line 221
        casterCount_1 = 0U;

#line 221
    }
    if(casterCount_1 == 0U)
    {

#line 223
        return unifPdf_0;
    }

#line 223
    uint ci_2 = 0U;

#line 223
    float casterPdfSum_1 = 0.0f;


    for(;;)
    {

#line 226
        if(ci_2 < casterCount_1)
        {
        }
        else
        {

#line 226
            break;
        }

#line 226
        float4 _S14 = vcmLoadCaster_0(ci_2, kernelContext_7);


        float3 toC_0 = _S14.xyz - lightPos_0;
        float d2_0 = dot(toC_0, toC_0);
        float _S15 = _S14.w;

#line 231
        float r2_0 = _S15 * _S15;
        if(d2_0 <= (r2_0 * 1.0399999618530273f))
        {

#line 232
            casterPdfSum_1 = casterPdfSum_1 + unifPdf_0;

#line 232
        }
        else
        {

#line 239
            float cosMax_0 = sqrt(max(0.0f, 1.0f - r2_0 / d2_0));

#line 239
            float casterPdfSum_2;
            if((dot(dir_1, toC_0 / float3(sqrt(d2_0)) )) >= cosMax_0)
            {

#line 240
                casterPdfSum_2 = casterPdfSum_1 + 1.0f / (6.2831854820251465f * max(1.0f - cosMax_0, 9.99999997475242708e-07f));

#line 240
            }
            else
            {

#line 240
                casterPdfSum_2 = casterPdfSum_1;

#line 240
            }

#line 240
            casterPdfSum_1 = casterPdfSum_2;

#line 232
        }

#line 226
        ci_2 = ci_2 + 1U;

#line 226
    }

#line 244
    return 0.5f * unifPdf_0 + 0.5f * (casterPdfSum_1 / float(casterCount_1));
}

float3 vcmSpotLightSampleDir_0(float3 lightPos_1, float3 spotAxis_1, float cosOuter_1, Rng_0 thread* rng_0, float thread* pdfDir_0, KernelContext_0 thread* kernelContext_8)
{

#line 247
    bool _S16 = vcmGuideEnabled_0(kernelContext_8);

#line 247
    uint casterCount_2;

    if(_S16)
    {

#line 249
        casterCount_2 = kernelContext_8->vcmParams_0[int(20)];

#line 249
    }
    else
    {

#line 249
        casterCount_2 = 0U;

#line 249
    }

#line 249
    bool _S17;

    if(casterCount_2 == 0U)
    {

#line 251
        _S17 = true;

#line 251
    }
    else
    {

#line 251
        float _S18 = Rng_next_0(rng_0);

#line 251
        _S17 = _S18 < 0.5f;

#line 251
    }

#line 251
    float3 dir_2;

#line 251
    if(_S17)
    {
        float _S19 = Rng_next_0(rng_0);

#line 253
        float cosT_0 = mix(cosOuter_1, 1.0f, _S19);
        float sinT_0 = sqrt(max(0.0f, 1.0f - cosT_0 * cosT_0));
        float _S20 = Rng_next_0(rng_0);

#line 255
        float phi_3 = 6.2831854820251465f * _S20;
        thread float3 lt_0;

#line 256
        thread float3 lb_0;
        basis_0(spotAxis_1, &lt_0, &lb_0);

#line 257
        dir_2 = normalize(lt_0 * float3((cos(phi_3) * sinT_0))  + lb_0 * float3((sin(phi_3) * sinT_0))  + spotAxis_1 * float3(cosT_0) );

#line 251
    }
    else
    {

#line 262
        float _S21 = Rng_next_0(rng_0);

#line 262
        float4 _S22 = vcmLoadCaster_0(min(uint(_S21 * float(casterCount_2)), casterCount_2 - 1U), kernelContext_8);

        float3 toC_1 = _S22.xyz - lightPos_1;
        float d2_1 = dot(toC_1, toC_1);
        float _S23 = _S22.w;

#line 266
        float r2_1 = _S23 * _S23;
        if(d2_1 <= (r2_1 * 1.0399999618530273f))
        {
            float _S24 = Rng_next_0(rng_0);

#line 269
            float cosT_1 = mix(cosOuter_1, 1.0f, _S24);
            float sinT_1 = sqrt(max(0.0f, 1.0f - cosT_1 * cosT_1));
            float _S25 = Rng_next_0(rng_0);

#line 271
            float phi_4 = 6.2831854820251465f * _S25;
            thread float3 lt_1;

#line 272
            thread float3 lb_1;
            basis_0(spotAxis_1, &lt_1, &lb_1);

#line 273
            dir_2 = normalize(lt_1 * float3((cos(phi_4) * sinT_1))  + lb_1 * float3((sin(phi_4) * sinT_1))  + spotAxis_1 * float3(cosT_1) );

#line 267
        }
        else
        {

#line 279
            float3 axis_0 = toC_1 / float3(sqrt(d2_1)) ;
            float cosMax_1 = sqrt(max(0.0f, 1.0f - r2_1 / d2_1));
            float _S26 = Rng_next_0(rng_0);

#line 281
            float cosT_2 = mix(cosMax_1, 1.0f, _S26);
            float sinT_2 = sqrt(max(0.0f, 1.0f - cosT_2 * cosT_2));
            float _S27 = Rng_next_0(rng_0);

#line 283
            float phi_5 = 6.2831854820251465f * _S27;
            thread float3 lt_2;

#line 284
            thread float3 lb_2;
            basis_0(axis_0, &lt_2, &lb_2);

#line 285
            dir_2 = normalize(lt_2 * float3((cos(phi_5) * sinT_2))  + lb_2 * float3((sin(phi_5) * sinT_2))  + axis_0 * float3(cosT_2) );

#line 267
        }

#line 251
    }

#line 251
    float _S28 = vcmSpotLightDirPdf_0(lightPos_1, spotAxis_1, cosOuter_1, dir_2, kernelContext_8);

#line 289
    *pdfDir_0 = _S28;
    return dir_2;
}


#line 364 "shaders/include/pt_core.slang"
float iesFactor_0(uint po_0, float3 d_0, KernelContext_0 thread* kernelContext_9)
{
    float _S29 = dot(d_0, float3((as_type<float>((kernelContext_9->lights_0[po_0]))), (as_type<float>((kernelContext_9->lights_0[po_0 + 1U]))), (as_type<float>((kernelContext_9->lights_0[po_0 + 2U])))));
    float _S30 = dot(d_0, float3((as_type<float>((kernelContext_9->lights_0[po_0 + 3U]))), (as_type<float>((kernelContext_9->lights_0[po_0 + 4U]))), (as_type<float>((kernelContext_9->lights_0[po_0 + 5U])))));

    float th_0 = degrees_0(acos(clamp(- dot(d_0, float3((as_type<float>((kernelContext_9->lights_0[po_0 + 6U]))), (as_type<float>((kernelContext_9->lights_0[po_0 + 7U]))), (as_type<float>((kernelContext_9->lights_0[po_0 + 8U]))))), -1.0f, 1.0f)));

#line 369
    float ph_0;
    if((abs(_S29) + abs(_S30)) > 1.00000001168609742e-07f)
    {

#line 370
        ph_0 = degrees_0(atan2(_S30, _S29));

#line 370
    }
    else
    {

#line 370
        ph_0 = 0.0f;

#line 370
    }
    if(ph_0 < 0.0f)
    {

#line 371
        ph_0 = ph_0 + 360.0f;

#line 371
    }

    uint _S31 = min(uint(th_0), 179U);
    uint _S32 = min(uint(ph_0), 359U);
    float ft_0 = th_0 - float(_S31);

    uint t_1 = po_0 + 9U;
    uint _S33 = t_1 + _S32 * 181U + _S31;
    uint _S34 = t_1 + (_S32 + 1U) * 181U + _S31;
    return mix(mix((as_type<float>((kernelContext_9->lights_0[_S33]))), (as_type<float>((kernelContext_9->lights_0[_S33 + 1U]))), ft_0), mix((as_type<float>((kernelContext_9->lights_0[_S34]))), (as_type<float>((kernelContext_9->lights_0[_S34 + 1U]))), ft_0), ph_0 - float(_S32));
}


#line 48 "shaders/include/vcm_core.slang"
uint vcmGuideReadBase_0(KernelContext_0 thread* kernelContext_10)
{

#line 48
    return (kernelContext_10->vcmParams_0[int(2)] & 1U) * 4112U;
}


#line 61
float3 vcmSampleGuideBinDir_0(uint bin_0, float u1_1, float u2_1)
{


    float phi_6 = (float(bin_0 & 15U) + u1_1) / 16.0f * 6.2831854820251465f;
    float cosT_3 = clamp((float(bin_0 >> 4U) + u2_1) / 16.0f * 2.0f - 1.0f, -1.0f, 1.0f);
    float sinT_3 = sqrt(max(0.0f, 1.0f - cosT_3 * cosT_3));
    return float3(sinT_3 * cos(phi_6), cosT_3, sinT_3 * sin(phi_6));
}


#line 96
float vcmPointLightDirPdf_0(uint li_0, float3 lightPos_2, float3 dir_3, KernelContext_0 thread* kernelContext_11)
{

#line 96
    bool _S35 = vcmGuideEnabled_0(kernelContext_11);

#line 96
    uint casterCount_3;

    if(_S35)
    {

#line 98
        casterCount_3 = kernelContext_11->vcmParams_0[int(20)];

#line 98
    }
    else
    {

#line 98
        casterCount_3 = 0U;

#line 98
    }
    uint slot_0 = li_0 & 15U;

#line 99
    uint _S36 = vcmGuideReadBase_0(kernelContext_11);

#line 99
    bool _S37 = vcmGuideEnabled_0(kernelContext_11);

#line 99
    bool _S38;

    if(_S37)
    {

#line 101
        _S38 = slot_0 < 14U;

#line 101
    }
    else
    {

#line 101
        _S38 = false;

#line 101
    }

#line 101
    uint histTotal_0;

#line 101
    if(_S38)
    {

#line 101
        histTotal_0 = *(kernelContext_11->vcmGuideHist_0+(_S36 + 4096U + slot_0));

#line 101
    }
    else
    {

#line 101
        histTotal_0 = 0U;

#line 101
    }
    bool hasCasters_0 = casterCount_3 > 0U;
    bool hasHist_0 = histTotal_0 >= 64U;
    if(!hasCasters_0)
    {

#line 104
        _S38 = !hasHist_0;

#line 104
    }
    else
    {

#line 104
        _S38 = false;

#line 104
    }

#line 104
    if(_S38)
    {

#line 105
        return 0.07957746833562851f;
    }

#line 105
    float wCaster_0;

    if(hasCasters_0)
    {

#line 107
        wCaster_0 = 0.5f;

#line 107
    }
    else
    {

#line 107
        wCaster_0 = 0.0f;

#line 107
    }

#line 107
    float wHist_0;
    if(hasHist_0)
    {

#line 108
        if(hasCasters_0)
        {

#line 108
            wHist_0 = 0.25f;

#line 108
        }
        else
        {

#line 108
            wHist_0 = 0.40000000596046448f;

#line 108
        }

#line 108
    }
    else
    {

#line 108
        wHist_0 = 0.0f;

#line 108
    }


    float pdf_1 = (1.0f - wCaster_0 - wHist_0) * 0.07957746833562851f;

#line 111
    float pdf_2;
    if(hasCasters_0)
    {

#line 112
        uint ci_3 = 0U;

#line 112
        pdf_2 = 0.0f;


        for(;;)
        {

#line 115
            if(ci_3 < casterCount_3)
            {
            }
            else
            {

#line 115
                break;
            }

#line 115
            float4 _S39 = vcmLoadCaster_0(ci_3, kernelContext_11);


            float3 toC_2 = _S39.xyz - lightPos_2;
            float d2_2 = dot(toC_2, toC_2);
            float _S40 = _S39.w;

#line 120
            float r2_2 = _S40 * _S40;
            if(d2_2 <= (r2_2 * 1.0399999618530273f))
            {

#line 121
                pdf_2 = pdf_2 + 0.07957746833562851f;

#line 121
            }
            else
            {

#line 128
                float cosMax_2 = sqrt(max(0.0f, 1.0f - r2_2 / d2_2));

#line 128
                float casterPdfSum_3;
                if((dot(dir_3, toC_2 / float3(sqrt(d2_2)) )) >= cosMax_2)
                {

#line 129
                    casterPdfSum_3 = pdf_2 + 1.0f / (6.2831854820251465f * max(1.0f - cosMax_2, 9.99999997475242708e-07f));

#line 129
                }
                else
                {

#line 129
                    casterPdfSum_3 = pdf_2;

#line 129
                }

#line 129
                pdf_2 = casterPdfSum_3;

#line 121
            }

#line 115
            ci_3 = ci_3 + 1U;

#line 115
        }

#line 115
        pdf_2 = pdf_1 + wCaster_0 * (pdf_2 / float(casterCount_3));

#line 112
    }
    else
    {

#line 112
        pdf_2 = pdf_1;

#line 112
    }

#line 135
    if(hasHist_0)
    {

#line 135
        pdf_2 = pdf_2 + wHist_0 * (float(*(kernelContext_11->vcmGuideHist_0+(_S36 + slot_0 * 256U + vcmDirToGuideBin_0(dir_3)))) / float(histTotal_0)) * 20.371831893920898f;

#line 135
    }

#line 141
    return pdf_2;
}

float3 vcmPointLightSampleDir_0(uint li_1, float3 lightPos_3, Rng_0 thread* rng_1, float thread* pdfDir_1, KernelContext_0 thread* kernelContext_12)
{

#line 144
    uint chosen_0;

#line 144
    bool _S41 = vcmGuideEnabled_0(kernelContext_12);

#line 144
    uint casterCount_4;

    if(_S41)
    {

#line 146
        casterCount_4 = kernelContext_12->vcmParams_0[int(20)];

#line 146
    }
    else
    {

#line 146
        casterCount_4 = 0U;

#line 146
    }
    uint slot_1 = li_1 & 15U;

#line 147
    uint _S42 = vcmGuideReadBase_0(kernelContext_12);

#line 147
    bool _S43 = vcmGuideEnabled_0(kernelContext_12);

#line 147
    bool _S44;

    if(_S43)
    {

#line 149
        _S44 = slot_1 < 14U;

#line 149
    }
    else
    {

#line 149
        _S44 = false;

#line 149
    }

#line 149
    uint histTotal_1;

#line 149
    if(_S44)
    {

#line 149
        histTotal_1 = *(kernelContext_12->vcmGuideHist_0+(_S42 + 4096U + slot_1));

#line 149
    }
    else
    {

#line 149
        histTotal_1 = 0U;

#line 149
    }
    bool hasCasters_1 = casterCount_4 > 0U;
    bool hasHist_1 = histTotal_1 >= 64U;

#line 151
    float wCaster_1;

    if(hasCasters_1)
    {

#line 153
        wCaster_1 = 0.5f;

#line 153
    }
    else
    {

#line 153
        wCaster_1 = 0.0f;

#line 153
    }

#line 153
    float wHist_1;
    if(hasHist_1)
    {

#line 154
        if(hasCasters_1)
        {

#line 154
            wHist_1 = 0.25f;

#line 154
        }
        else
        {

#line 154
            wHist_1 = 0.40000000596046448f;

#line 154
        }

#line 154
    }
    else
    {

#line 154
        wHist_1 = 0.0f;

#line 154
    }
    float wUnif_0 = 1.0f - wCaster_1 - wHist_1;


    float uMix_0 = Rng_next_0(rng_1);
    if(uMix_0 < wUnif_0)
    {

#line 159
        _S44 = true;

#line 159
    }
    else
    {

#line 159
        if(!hasCasters_1)
        {

#line 159
            _S44 = !hasHist_1;

#line 159
        }
        else
        {

#line 159
            _S44 = false;

#line 159
        }

#line 159
    }

#line 159
    float3 dir_4;

#line 159
    if(_S44)
    {
        float _S45 = Rng_next_0(rng_1);

#line 161
        float cosT_4 = 1.0f - 2.0f * _S45;
        float sinT_4 = sqrt(max(0.0f, 1.0f - cosT_4 * cosT_4));
        float _S46 = Rng_next_0(rng_1);

#line 163
        float phi_7 = 6.2831854820251465f * _S46;

#line 163
        dir_4 = float3(sinT_4 * cos(phi_7), cosT_4, sinT_4 * sin(phi_7));

#line 159
    }
    else
    {

#line 166
        if(uMix_0 < (wUnif_0 + wCaster_1))
        {
            float _S47 = Rng_next_0(rng_1);

#line 168
            float4 _S48 = vcmLoadCaster_0(min(uint(_S47 * float(casterCount_4)), casterCount_4 - 1U), kernelContext_12);

            float3 toC_3 = _S48.xyz - lightPos_3;
            float d2_3 = dot(toC_3, toC_3);
            float _S49 = _S48.w;

#line 172
            float r2_3 = _S49 * _S49;
            if(d2_3 <= (r2_3 * 1.0399999618530273f))
            {
                float _S50 = Rng_next_0(rng_1);

#line 175
                float cosT_5 = 1.0f - 2.0f * _S50;
                float sinT_5 = sqrt(max(0.0f, 1.0f - cosT_5 * cosT_5));
                float _S51 = Rng_next_0(rng_1);

#line 177
                float phi_8 = 6.2831854820251465f * _S51;

#line 177
                dir_4 = float3(sinT_5 * cos(phi_8), cosT_5, sinT_5 * sin(phi_8));

#line 173
            }
            else
            {

#line 183
                float3 axis_1 = toC_3 / float3(sqrt(d2_3)) ;
                float cosMax_3 = sqrt(max(0.0f, 1.0f - r2_3 / d2_3));
                float _S52 = Rng_next_0(rng_1);

#line 185
                float cosT_6 = mix(cosMax_3, 1.0f, _S52);
                float sinT_6 = sqrt(max(0.0f, 1.0f - cosT_6 * cosT_6));
                float _S53 = Rng_next_0(rng_1);

#line 187
                float phi_9 = 6.2831854820251465f * _S53;
                thread float3 lt_3;

#line 188
                thread float3 lb_3;
                basis_0(axis_1, &lt_3, &lb_3);

#line 189
                dir_4 = normalize(lt_3 * float3((cos(phi_9) * sinT_6))  + lb_3 * float3((sin(phi_9) * sinT_6))  + axis_1 * float3(cosT_6) );

#line 173
            }

#line 166
        }
        else
        {

#line 195
            float _S54 = Rng_next_0(rng_1);

#line 195
            uint _S55 = min(uint(_S54 * float(histTotal_1)), histTotal_1 - 1U);


            uint _S56 = _S42 + slot_1 * 256U;

#line 198
            uint bi_0 = 0U;

#line 198
            uint acc_0 = 0U;
            for(;;)
            {

#line 199
                if(bi_0 < 256U)
                {
                }
                else
                {

#line 199
                    chosen_0 = 0U;

#line 199
                    break;
                }
                uint acc_1 = acc_0 + *(kernelContext_12->vcmGuideHist_0+(_S56 + bi_0));
                if(acc_1 > _S55)
                {

#line 202
                    chosen_0 = bi_0;


                    break;
                }

#line 199
                bi_0 = bi_0 + 1U;

#line 199
                acc_0 = acc_1;

#line 199
            }

#line 208
            float _S57 = Rng_next_0(rng_1);

#line 208
            float _S58 = Rng_next_0(rng_1);

#line 208
            dir_4 = vcmSampleGuideBinDir_0(chosen_0, _S57, _S58);

#line 166
        }

#line 159
    }

#line 159
    float _S59 = vcmPointLightDirPdf_0(li_1, lightPos_3, dir_4, kernelContext_12);

#line 210
    *pdfDir_1 = _S59;
    return dir_4;
}


#line 232 "shaders/include/pt_core.slang"
float3 cosineLocal_0(float u1_2, float u2_2)
{
    float r_1 = sqrt(u1_2);
    float phi_10 = 6.2831854820251465f * u2_2;
    return float3(r_1 * cos(phi_10), r_1 * sin(phi_10), sqrt(max(0.0f, 1.0f - u1_2)));
}


#line 336
uint emitterLightGroup_0(float packed_0)
{

#line 336
    return uint(floor(max(packed_0, 0.0f) * 0.5f)) & 7U;
}


#line 337
float emitterSpreadCos_0(float packed_1)
{

#line 337
    return packed_1 - float(emitterLightGroup_0(packed_1) * 2U);
}

float areaSpreadFactor_0(float cosOut_0, float packed_2)
{
    float cosHalf_0 = emitterSpreadCos_0(packed_2);
    if(cosHalf_0 <= 0.0f)
    {

#line 344
        return 1.0f;
    }

#line 345
    if(cosOut_0 <= cosHalf_0)
    {

#line 346
        return 0.0f;
    }

    return saturate((cosOut_0 - cosHalf_0) / max(1.0f - cosHalf_0, 9.9999997473787516e-05f)) * (1.0f / max(1.0f - cosHalf_0 * cosHalf_0, 9.9999997473787516e-05f));
}


#line 141
float pf_0(uint i_1, KernelContext_0 thread* kernelContext_13)
{

#line 141
    return (as_type<float>((kernelContext_13->params_0[i_1])));
}


#line 406
float3 envTexel_0(uint i_2, uint j_0, KernelContext_0 thread* kernelContext_14)
{
    uint o_1 = 3U * (j_0 * kernelContext_14->params_0[int(24)] + i_2);
    return float3(kernelContext_14->envPixels_0[o_1], kernelContext_14->envPixels_0[o_1 + 1U], kernelContext_14->envPixels_0[o_1 + 2U]);
}


#line 319
float lum_0(float3 c_0)
{

#line 319
    return dot(c_0, float3(0.2125999927520752f, 0.71520000696182251f, 0.072200000286102295f));
}


#line 472
float3 envSample_0(float u1_3, float u2_3, float u3_0, float u4_0, float thread* pdf_3, float3 thread* le_0, KernelContext_0 thread* kernelContext_15)
{
    uint w_1 = kernelContext_15->params_0[int(24)];
    uint h_0 = kernelContext_15->params_0[int(25)];
    uint j_1 = sampleAlias_0(kernelContext_15->envMarginal_0, 0U, h_0, u1_3);
    uint i_3 = sampleAlias_0(kernelContext_15->envCond_0, j_1 * w_1 * 2U, w_1, u2_3);
    float phi_11 = ((float(i_3) + u3_0) / float(w_1) - 0.5f) * 2.0f * 3.1415927410125732f;
    float theta_0 = (float(j_1) + u4_0) / float(h_0) * 3.1415927410125732f;
    float st_0 = sin(theta_0);

#line 480
    float3 _S60 = envTexel_0(i_3, j_1, kernelContext_15);
    *le_0 = _S60;
    float _S61 = lum_0(_S60);

#line 482
    float _S62 = pf_0(26U, kernelContext_15);

#line 482
    *pdf_3 = _S61 * _S62;
    return float3(st_0 * sin(phi_11), cos(theta_0), - st_0 * cos(phi_11));
}


#line 406 "shaders/include/vcm_core.slang"
struct VcmMisState_0
{
    float dVCM_0;
    float dVC_0;
    float dVM_0;
};


#line 1267
struct VcmLightEmission_0
{
    bool valid_0;
    float3 org_0;
    float3 dir_5;
    float3 thr_0;
    VcmMisState_0 mis_0;
    bool isFinite_0;
    bool isDelta_0;
    uint lightLinkMask_0;
    uint guideKey_0;
};


#line 1313
VcmLightEmission_0 vcmSampleLightEmission_0(Rng_0 thread* rng_2, KernelContext_0 thread* kernelContext_16)
{
    float3 _S63 = float3(0.0f) ;

#line 1315
    VcmMisState_0 _S64 = { 0.0f, 0.0f, 0.0f };

#line 1315
    thread VcmLightEmission_0 em_0;

#line 1315
    (&em_0)->valid_0 = false;

#line 1315
    (&em_0)->org_0 = _S63;

#line 1315
    (&em_0)->dir_5 = _S63;

#line 1315
    (&em_0)->thr_0 = _S63;

#line 1315
    (&em_0)->mis_0 = _S64;

#line 1315
    (&em_0)->isFinite_0 = false;

#line 1315
    (&em_0)->isDelta_0 = false;

#line 1315
    (&em_0)->lightLinkMask_0 = 0U;

#line 1315
    (&em_0)->guideKey_0 = 0U;

#line 1315
    float _S65 = vpf_0(13U, kernelContext_16);

#line 1315
    float _S66 = vpf_0(14U, kernelContext_16);

#line 1315
    float _S67 = vpf_0(15U, kernelContext_16);

#line 1315
    float _S68 = vpf_0(12U, kernelContext_16);

#line 1320
    float _S69 = _S65 + _S66;

#line 1320
    if((_S69 + _S67) <= 0.0f)
    {

#line 1321
        return em_0;
    }
    float uCat_0 = Rng_next_0(rng_2);
    uint realLights_0 = kernelContext_16->vcmParams_0[int(16)];
    uint emitterCount_0 = kernelContext_16->params_0[int(23)];

#line 1325
    float _S70 = vpf_0(4U, kernelContext_16);

#line 1325
    float _S71 = vpf_0(5U, kernelContext_16);

#line 1325
    float _S72 = vpf_0(6U, kernelContext_16);
    float3 sceneCenter_1 = float3(_S70, _S71, _S72);

#line 1326
    float _S73 = vpf_0(7U, kernelContext_16);

#line 1326
    bool hasBg_0;


    if(realLights_0 > 0U)
    {

#line 1329
        hasBg_0 = uCat_0 < _S65;

#line 1329
    }
    else
    {

#line 1329
        hasBg_0 = false;

#line 1329
    }

#line 1329
    float3 orgPos_0;

#line 1329
    float att2_0;

#line 1329
    if(hasBg_0)
    {

        float _S74 = Rng_next_0(rng_2);

#line 1332
        uint li_2 = sampleAlias_0(kernelContext_16->vcmLightWeights_0, realLights_0, realLights_0, _S74);

        float lightPickProb_0 = _S65 * kernelContext_16->vcmLightWeights_0[li_2];
        uint o_2 = li_2 * 20U;
        uint kind_0 = kernelContext_16->lights_0[o_2];
        float3 col_0 = float3((as_type<float>((kernelContext_16->lights_0[o_2 + 1U]))), (as_type<float>((kernelContext_16->lights_0[o_2 + 2U]))), (as_type<float>((kernelContext_16->lights_0[o_2 + 3U])))) * float3((as_type<float>((kernelContext_16->lights_0[o_2 + 4U])))) ;
        float3 vec_0 = float3((as_type<float>((kernelContext_16->lights_0[o_2 + 5U]))), (as_type<float>((kernelContext_16->lights_0[o_2 + 6U]))), (as_type<float>((kernelContext_16->lights_0[o_2 + 7U]))));
        (&em_0)->lightLinkMask_0 = kernelContext_16->lights_0[o_2 + 14U];
        (&em_0)->isDelta_0 = true;

        if(kind_0 == 1U)
        {


            float3 dir_6 = normalize(vec_0);
            thread float3 lt_4;

#line 1347
            thread float3 lb_4;
            basis_0(dir_6, &lt_4, &lb_4);

#line 1348
            bool _S75 = vcmGuideEnabled_0(kernelContext_16);

#line 1348
            uint casterCount_5;
            if(_S75)
            {

#line 1349
                casterCount_5 = kernelContext_16->vcmParams_0[int(20)];

#line 1349
            }
            else
            {

#line 1349
                casterCount_5 = 0U;

#line 1349
            }

            if(casterCount_5 > 0U)
            {

#line 1351
                float _S76 = Rng_next_0(rng_2);

#line 1351
                hasBg_0 = _S76 < 0.5f;

#line 1351
            }
            else
            {

#line 1351
                hasBg_0 = false;

#line 1351
            }

#line 1351
            if(hasBg_0)
            {
                float _S77 = Rng_next_0(rng_2);

#line 1353
                float4 _S78 = vcmLoadCaster_0(min(uint(_S77 * float(casterCount_5)), casterCount_5 - 1U), kernelContext_16);

                float _S79 = Rng_next_0(rng_2);

#line 1355
                float _S80 = Rng_next_0(rng_2);

#line 1355
                float _S81 = _S78.w;

#line 1355
                float2 disk_0 = vcmConcentricDisk_0(_S79, _S80) * float2(_S81) ;

                float3 _S82 = _S78.xyz;

#line 1357
                orgPos_0 = _S82 - dir_6 * float3((max(_S73, length(_S82 - sceneCenter_1) + _S81) + 0.10000000149011612f))  + lt_4 * float3(disk_0.x)  + lb_4 * float3(disk_0.y) ;

#line 1351
            }
            else
            {

#line 1362
                float _S83 = Rng_next_0(rng_2);

#line 1362
                float _S84 = Rng_next_0(rng_2);

#line 1362
                float2 disk_1 = vcmConcentricDisk_0(_S83, _S84) * float2(_S73) ;

#line 1362
                orgPos_0 = sceneCenter_1 - dir_6 * float3(_S73)  + lt_4 * float3(disk_1.x)  + lb_4 * float3(disk_1.y) ;

#line 1351
            }

#line 1351
            float _S85 = vcmDirLightPosPdf_0(orgPos_0, dir_6, kernelContext_16);

#line 1366
            float emissionPdfW_0 = lightPickProb_0 * _S85;



            (&em_0)->valid_0 = emissionPdfW_0 > 9.999999960041972e-13f;
            (&em_0)->org_0 = orgPos_0;
            (&em_0)->dir_5 = dir_6;
            float _S86 = max(emissionPdfW_0, 9.999999960041972e-13f);

#line 1373
            (&em_0)->thr_0 = col_0 / float3(_S86) ;
            (&em_0)->isFinite_0 = false;
            (&(&em_0)->mis_0)->dVCM_0 = vcmMis_0(1.0f / _S86);
            (&(&em_0)->mis_0)->dVC_0 = 0.0f;
            (&(&em_0)->mis_0)->dVM_0 = 0.0f;
            (&em_0)->guideKey_0 = ((li_2 & 15U) << 16U) | (vcmDirToGuideBin_0(dir_6));

#line 1342
        }
        else
        {

#line 1380
            if(kind_0 == 2U)
            {

                float3 axis_2 = normalize(float3((as_type<float>((kernelContext_16->lights_0[o_2 + 8U]))), (as_type<float>((kernelContext_16->lights_0[o_2 + 9U]))), (as_type<float>((kernelContext_16->lights_0[o_2 + 10U])))));
                float scale_0 = (as_type<float>((kernelContext_16->lights_0[o_2 + 11U])));
                float offset_0 = (as_type<float>((kernelContext_16->lights_0[o_2 + 12U])));

                thread float pdfDir_2;

#line 1387
                float3 _S87 = vcmSpotLightSampleDir_0(vec_0, axis_2, clamp(- offset_0 / max(scale_0, 9.9999997473787516e-06f), -1.0f, 0.99989998340606689f), rng_2, &pdfDir_2, kernelContext_16);


                float att_0 = saturate(dot(axis_2, _S87) * scale_0 + offset_0);
                float att2_1 = att_0 * att_0;
                uint _S88 = o_2 + 15U;

#line 1392
                if(kernelContext_16->lights_0[_S88] != 0U)
                {

#line 1392
                    float _S89 = iesFactor_0(kernelContext_16->lights_0[_S88] - 1U, _S87, kernelContext_16);

#line 1392
                    att2_0 = att2_1 * _S89;

#line 1392
                }
                else
                {

#line 1392
                    att2_0 = att2_1;

#line 1392
                }

                float emissionPdfW_1 = lightPickProb_0 * pdfDir_2;


                if(att2_0 > 0.0f)
                {

#line 1397
                    hasBg_0 = emissionPdfW_1 > 9.999999960041972e-13f;

#line 1397
                }
                else
                {

#line 1397
                    hasBg_0 = false;

#line 1397
                }

#line 1397
                (&em_0)->valid_0 = hasBg_0;
                (&em_0)->org_0 = vec_0;
                (&em_0)->dir_5 = _S87;
                float _S90 = max(emissionPdfW_1, 9.999999960041972e-13f);

#line 1400
                (&em_0)->thr_0 = col_0 * float3((att2_0 / _S90)) ;
                (&em_0)->isFinite_0 = true;
                (&(&em_0)->mis_0)->dVCM_0 = vcmMis_0(1.0f / _S90);
                (&(&em_0)->mis_0)->dVC_0 = 0.0f;
                (&(&em_0)->mis_0)->dVM_0 = 0.0f;
                (&em_0)->guideKey_0 = ((li_2 & 15U) << 16U) | (vcmDirToGuideBin_0(_S87));

#line 1380
            }
            else
            {

#line 1411
                thread float pdfDir_3;

#line 1411
                float3 _S91 = vcmPointLightSampleDir_0(li_2, vec_0, rng_2, &pdfDir_3, kernelContext_16);

                uint _S92 = o_2 + 15U;

#line 1413
                if(kernelContext_16->lights_0[_S92] != 0U)
                {

#line 1413
                    float _S93 = iesFactor_0(kernelContext_16->lights_0[_S92] - 1U, _S91, kernelContext_16);

#line 1413
                    att2_0 = _S93;

#line 1413
                }
                else
                {

#line 1413
                    att2_0 = 1.0f;

#line 1413
                }
                float emissionPdfW_2 = lightPickProb_0 * pdfDir_3;


                if(att2_0 > 0.0f)
                {

#line 1417
                    hasBg_0 = emissionPdfW_2 > 9.999999960041972e-13f;

#line 1417
                }
                else
                {

#line 1417
                    hasBg_0 = false;

#line 1417
                }

#line 1417
                (&em_0)->valid_0 = hasBg_0;
                (&em_0)->org_0 = vec_0;
                (&em_0)->dir_5 = _S91;
                float _S94 = max(emissionPdfW_2, 9.999999960041972e-13f);

#line 1420
                (&em_0)->thr_0 = col_0 * float3((att2_0 / _S94)) ;
                (&em_0)->isFinite_0 = true;
                (&(&em_0)->mis_0)->dVCM_0 = vcmMis_0(1.0f / _S94);
                (&(&em_0)->mis_0)->dVC_0 = 0.0f;
                (&(&em_0)->mis_0)->dVM_0 = 0.0f;
                (&em_0)->guideKey_0 = ((li_2 & 15U) << 16U) | (vcmDirToGuideBin_0(_S91));

#line 1380
            }

#line 1342
        }

#line 1329
    }
    else
    {

#line 1428
        bool _S95 = emitterCount_0 > 0U;

#line 1428
        if(_S95)
        {

#line 1428
            hasBg_0 = uCat_0 < _S69;

#line 1428
        }
        else
        {

#line 1428
            hasBg_0 = false;

#line 1428
        }

#line 1428
        if(hasBg_0)
        {

            float _S96 = Rng_next_0(rng_2);
            uint e_0 = sampleAlias_0(kernelContext_16->emitCdf_0, 0U, emitterCount_0, _S96) * 16U;
            float3 a_1 = float3(kernelContext_16->emitters_0[e_0], kernelContext_16->emitters_0[e_0 + 1U], kernelContext_16->emitters_0[e_0 + 2U]);
            float3 b_1 = float3(kernelContext_16->emitters_0[e_0 + 3U], kernelContext_16->emitters_0[e_0 + 4U], kernelContext_16->emitters_0[e_0 + 5U]);
            float3 c_1 = float3(kernelContext_16->emitters_0[e_0 + 6U], kernelContext_16->emitters_0[e_0 + 7U], kernelContext_16->emitters_0[e_0 + 8U]);
            float area_0 = kernelContext_16->emitters_0[e_0 + 12U];
            float selPdf_0 = kernelContext_16->emitters_0[e_0 + 13U];
            if(area_0 <= 1.00000001335143196e-10f)
            {

#line 1438
                hasBg_0 = true;

#line 1438
            }
            else
            {

#line 1438
                hasBg_0 = selPdf_0 <= 0.0f;

#line 1438
            }

#line 1438
            if(hasBg_0)
            {

#line 1439
                return em_0;
            }
            float _S97 = Rng_next_0(rng_2);

#line 1441
            float su_0 = sqrt(_S97);
            float ub_0 = Rng_next_0(rng_2);
            float3 pos_0 = a_1 * float3((1.0f - su_0))  + b_1 * float3((su_0 * (1.0f - ub_0)))  + c_1 * float3((su_0 * ub_0)) ;
            float3 nLight_0 = normalize(cross(b_1 - a_1, c_1 - a_1));

            float _S98 = Rng_next_0(rng_2);

#line 1446
            if(_S98 < 0.5f)
            {

#line 1446
                orgPos_0 = - nLight_0;

#line 1446
            }
            else
            {

#line 1446
                orgPos_0 = nLight_0;

#line 1446
            }

            thread float3 lt_5;

#line 1448
            thread float3 lb_5;
            basis_0(orgPos_0, &lt_5, &lb_5);
            float _S99 = Rng_next_0(rng_2);

#line 1450
            float _S100 = Rng_next_0(rng_2);

#line 1450
            float3 dLoc_0 = cosineLocal_0(_S99, _S100);
            float _S101 = dLoc_0.z;

#line 1451
            float3 dir_7 = normalize(float3(dLoc_0.x)  * lt_5 + float3(dLoc_0.y)  * lb_5 + float3(_S101)  * orgPos_0);
            float _S102 = max(_S101, 9.9999997473787516e-06f);
            float sp_0 = areaSpreadFactor_0(_S102, kernelContext_16->emitters_0[e_0 + 15U]);
            if(sp_0 <= 0.0f)
            {

#line 1455
                return em_0;
            }
            float3 le_1 = float3(kernelContext_16->emitters_0[e_0 + 9U], kernelContext_16->emitters_0[e_0 + 10U], kernelContext_16->emitters_0[e_0 + 11U]) * float3(sp_0) ;


            float emissionPdfW_3 = _S66 * selPdf_0 / area_0 * (0.5f * _S102 / 3.1415927410125732f);

#line 1460
            float _S103 = pf_0(20U, kernelContext_16);

#line 1460
            float _S104 = pf_0(21U, kernelContext_16);

#line 1460
            float _S105 = pf_0(22U, kernelContext_16);

            float3 sky_0 = float3(_S103, _S104, _S105);
            if(kernelContext_16->params_0[int(24)] > 0U)
            {

#line 1463
                hasBg_0 = true;

#line 1463
            }
            else
            {

#line 1463
                hasBg_0 = any(sky_0 > (float3(0.0f) ));

#line 1463
            }
            if(hasBg_0)
            {

#line 1464
                att2_0 = 0.5f;

#line 1464
            }
            else
            {

#line 1464
                att2_0 = 1.0f;

#line 1464
            }
            float directPdfA_0 = att2_0 * selPdf_0 / area_0;

            (&em_0)->valid_0 = emissionPdfW_3 > 9.999999960041972e-13f;
            (&em_0)->org_0 = pos_0 + orgPos_0 * float3(9.9999997473787516e-05f) ;
            (&em_0)->dir_5 = dir_7;
            float _S106 = max(emissionPdfW_3, 9.999999960041972e-13f);

#line 1470
            (&em_0)->thr_0 = le_1 * float3((_S102 / _S106)) ;
            (&em_0)->isFinite_0 = true;
            (&em_0)->isDelta_0 = false;
            (&em_0)->lightLinkMask_0 = (as_type<uint>((kernelContext_16->emitters_0[e_0 + 14U])));
            (&(&em_0)->mis_0)->dVCM_0 = vcmMis_0(directPdfA_0 / _S106);
            float _S107 = vcmMis_0(_S102 / _S106);

#line 1475
            (&(&em_0)->mis_0)->dVC_0 = _S107;
            (&(&em_0)->mis_0)->dVM_0 = _S107 * _S68;
            (&em_0)->guideKey_0 = 917504U;

#line 1428
        }
        else
        {

#line 1479
            if(_S67 > 0.0f)
            {

#line 1479
                float _S108 = pf_0(20U, kernelContext_16);

#line 1479
                float _S109 = pf_0(21U, kernelContext_16);

#line 1479
                float _S110 = pf_0(22U, kernelContext_16);


                float3 sky_1 = float3(_S108, _S109, _S110);



                thread float pdfDir_4;

#line 1486
                float3 le_2;
                if(kernelContext_16->params_0[int(24)] > 0U)
                {

                    float _S111 = Rng_next_0(rng_2);

#line 1490
                    float _S112 = Rng_next_0(rng_2);

#line 1490
                    float _S113 = Rng_next_0(rng_2);

#line 1490
                    float _S114 = Rng_next_0(rng_2);

#line 1489
                    thread float3 envLe_0;

#line 1489
                    float3 _S115 = envSample_0(_S111, _S112, _S113, _S114, &pdfDir_4, &envLe_0, kernelContext_16);

                    float3 _S116 = envLe_0 + sky_1;

#line 1491
                    orgPos_0 = _S115;

#line 1491
                    le_2 = _S116;

#line 1487
                }
                else
                {

#line 1495
                    float _S117 = Rng_next_0(rng_2);

#line 1495
                    float cosT_7 = 1.0f - 2.0f * _S117;
                    float sinT_7 = sqrt(max(0.0f, 1.0f - cosT_7 * cosT_7));
                    float _S118 = Rng_next_0(rng_2);

#line 1497
                    float phi_12 = 6.2831854820251465f * _S118;
                    float3 _S119 = float3(sinT_7 * cos(phi_12), cosT_7, sinT_7 * sin(phi_12));

                    pdfDir_4 = 0.07957746833562851f;

#line 1500
                    orgPos_0 = _S119;

#line 1500
                    le_2 = sky_1;

#line 1487
                }

#line 1502
                if(pdfDir_4 <= 9.999999960041972e-13f)
                {

#line 1503
                    return em_0;
                }
                float3 dir_8 = - orgPos_0;
                thread float3 lt_6;

#line 1506
                thread float3 lb_6;
                basis_0(dir_8, &lt_6, &lb_6);
                float _S120 = Rng_next_0(rng_2);

#line 1508
                float _S121 = Rng_next_0(rng_2);

#line 1508
                float2 disk_2 = vcmConcentricDisk_0(_S120, _S121) * float2(_S73) ;

                float emissionPdfW_4 = _S67 * pdfDir_4 * (1.0f / (3.1415927410125732f * _S73 * _S73));
                if(_S95)
                {

#line 1511
                    att2_0 = 0.5f;

#line 1511
                }
                else
                {

#line 1511
                    att2_0 = 1.0f;

#line 1511
                }
                float directPdfW_0 = att2_0 * pdfDir_4;

                (&em_0)->valid_0 = emissionPdfW_4 > 9.999999960041972e-13f;
                (&em_0)->org_0 = sceneCenter_1 - dir_8 * float3(_S73)  + lt_6 * float3(disk_2.x)  + lb_6 * float3(disk_2.y) ;
                (&em_0)->dir_5 = dir_8;
                float _S122 = max(emissionPdfW_4, 9.999999960041972e-13f);

#line 1517
                (&em_0)->thr_0 = le_2 / float3(_S122) ;
                (&em_0)->isFinite_0 = false;
                (&em_0)->isDelta_0 = false;
                (&em_0)->lightLinkMask_0 = 4294967295U;
                (&(&em_0)->mis_0)->dVCM_0 = vcmMis_0(directPdfW_0 / _S122);
                float _S123 = vcmMis_0(1.0f / _S122);

#line 1522
                (&(&em_0)->mis_0)->dVC_0 = _S123;
                (&(&em_0)->mis_0)->dVM_0 = _S123 * _S68;
                (&em_0)->guideKey_0 = 983040U;

#line 1479
            }

#line 1428
        }

#line 1329
    }

#line 1527
    return em_0;
}


#line 1163 "shaders/include/pt_core.slang"
struct Hit_0
{
    bool hit_0;
    uint inst_0;
    uint prim_0;
    float t_2;
    float2 bary_0;
    bool hasBary_0;
};


#line 20995 "hlsl.meta.slang"
struct RayDesc_0
{
    float3 Origin_0;
    float TMin_0;
    float3 Direction_0;
    float TMax_0;
};


#line 1297 "shaders/include/pt_core.slang"
Hit_0 traceClosestMasked_0(float3 org_1, float3 dir_9, float tMin_0, float tMax_0, uint rayMask_0, KernelContext_0 thread* kernelContext_17)
{
    thread RayDesc_0 ray_0;
    (&ray_0)->Origin_0 = org_1;
    (&ray_0)->Direction_0 = dir_9;
    (&ray_0)->TMin_0 = tMin_0;
    (&ray_0)->TMax_0 = tMax_0;
    thread raytracing::intersection_query<raytracing::triangle_data, raytracing::instancing> q_0;
    (&q_0)->reset({ (ray_0.Origin_0), (ray_0.Direction_0), (ray_0.TMin_0), (ray_0.TMax_0) }, (kernelContext_17->scene_0), (rayMask_0), _slang_ray_flags_to_intersection_params((1U)));
    for(;;)
    {

#line 1306
        bool _S124 = ((&q_0)->next());

#line 1306
        if(_S124)
        {
        }
        else
        {

#line 1306
            break;
        }

#line 1306
    }
    thread Hit_0 h_1;
    uint _S125 = (_slang_committed_intersection_type_to_uint((&q_0)->get_committed_intersection_type()));

#line 1308
    bool _S126 = _S125 == 1U;

#line 1308
    (&h_1)->hit_0 = _S126;

#line 1308
    uint _S127;
    if(_S126)
    {

#line 1309
        uint _S128 = ((&q_0)->get_committed_instance_id());

#line 1309
        _S127 = _S128;

#line 1309
    }
    else
    {

#line 1309
        _S127 = 0U;

#line 1309
    }

#line 1309
    (&h_1)->inst_0 = _S127;
    if((&h_1)->hit_0)
    {

#line 1310
        uint _S129 = ((&q_0)->get_committed_primitive_id());

#line 1310
        _S127 = _S129;

#line 1310
    }
    else
    {

#line 1310
        _S127 = 0U;

#line 1310
    }

#line 1310
    (&h_1)->prim_0 = _S127;

#line 1310
    float _S130;
    if((&h_1)->hit_0)
    {

#line 1311
        float _S131 = ((&q_0)->get_committed_distance());

#line 1311
        _S130 = _S131;

#line 1311
    }
    else
    {

#line 1311
        _S130 = 0.0f;

#line 1311
    }

#line 1311
    (&h_1)->t_2 = _S130;

#line 1311
    float2 _S132;
    if((&h_1)->hit_0)
    {

#line 1312
        float2 _S133 = ((&q_0)->get_committed_triangle_barycentric_coord());

#line 1312
        _S132 = _S133;

#line 1312
    }
    else
    {

#line 1312
        _S132 = float2(0.0f) ;

#line 1312
    }

#line 1312
    (&h_1)->bary_0 = _S132;
    (&h_1)->hasBary_0 = true;
    return h_1;
}


#line 1322
Hit_0 traceClosest_0(float3 org_2, float3 dir_10, KernelContext_0 thread* kernelContext_18)
{

#line 1322
    Hit_0 _S134 = traceClosestMasked_0(org_2, dir_10, 0.0f, 1.00000001504746622e+30f, 255U, kernelContext_18);

    return _S134;
}


#line 488
float3 sampleTexture_0(uint tex_0, float2 uv_0, float footprint_0, KernelContext_0 thread* kernelContext_19)
{
    uint ti_0 = tex_0 * 4U;



    float lod_0 = clamp(log2(max(footprint_0 * float(max(kernelContext_19->texInfo_0[ti_0 + 1U], kernelContext_19->texInfo_0[ti_0 + 2U])), 9.99999993922529029e-09f)), 0.0f, float(kernelContext_19->texInfo_0[ti_0 + 3U] - 1U));
    return (((&kernelContext_19->texHeap_0->textures_0)->data_0[tex_0]).sample((kernelContext_19->texHeap_0->linearSampler_0), (uv_0), level((lod_0)))).xyz;
}


#line 764
float opacityAt_0(uint instIdx_0, uint prim_1, float2 bary_1, KernelContext_0 thread* kernelContext_20)
{
    uint _S135 = instIdx_0 * 16U;

#line 766
    uint mi_0 = kernelContext_20->instances_0[_S135 + 2U] * 56U;
    float op_0 = kernelContext_20->materials_0[mi_0 + 22U];
    uint tex_1 = uint(kernelContext_20->materials_0[mi_0 + 23U]);

#line 768
    bool _S136;
    if(tex_1 > 0U)
    {

#line 769
        _S136 = op_0 > 0.0f;

#line 769
    }
    else
    {

#line 769
        _S136 = false;

#line 769
    }

#line 769
    float op_1;

#line 769
    if(_S136)
    {
        uint tri_0 = kernelContext_20->instances_0[_S135 + 1U] + 3U * prim_1;
        uint vo_0 = kernelContext_20->instances_0[_S135];
        float2 uv0_0 = float2(kernelContext_20->uvs_0[8U * (kernelContext_20->indices_0[tri_0] + vo_0)], kernelContext_20->uvs_0[8U * (kernelContext_20->indices_0[tri_0] + vo_0) + 1U]);
        uint _S137 = tri_0 + 1U;
        uint _S138 = tri_0 + 2U;

#line 775
        float3 _S139 = sampleTexture_0(tex_1 - 1U, uv0_0 + float2(bary_1.x)  * (float2(kernelContext_20->uvs_0[8U * (kernelContext_20->indices_0[_S137] + vo_0)], kernelContext_20->uvs_0[8U * (kernelContext_20->indices_0[_S137] + vo_0) + 1U]) - uv0_0) + float2(bary_1.y)  * (float2(kernelContext_20->uvs_0[8U * (kernelContext_20->indices_0[_S138] + vo_0)], kernelContext_20->uvs_0[8U * (kernelContext_20->indices_0[_S138] + vo_0) + 1U]) - uv0_0), 0.0f, kernelContext_20);

#line 775
        op_1 = op_0 * _S139.x;

#line 769
    }
    else
    {

#line 769
        op_1 = op_0;

#line 769
    }

#line 778
    return op_1;
}


#line 332
uint recvMask_0(uint inst_1, KernelContext_0 thread* kernelContext_21)
{

#line 332
    return kernelContext_21->lights_0[kernelContext_21->params_0[int(5)] * 20U + 5888U + 2U * inst_1];
}


#line 52 "shaders/include/spectral.slang"
float spectralUpsample_0(float3 rgb_0, float lam_0)
{
    float s1_0 = 1.0f / (1.0f + exp(- (lam_0 - 495.0f) / 14.0f));
    float s2_0 = 1.0f / (1.0f + exp(- (lam_0 - 578.0f) / 16.0f));


    float _S140 = rgb_0.x;

#line 58
    float _S141 = rgb_0.y;

#line 58
    float _S142 = rgb_0.z;



    return max(dot(float3(0.97537100315093994f * _S140 - 0.014611000195145607f * _S141 + 0.039239998906850815f * _S142, -0.17695799469947815f * _S140 + 1.2392250299453735f * _S141 - 0.0622670017182827f * _S142, 0.048197001218795776f * _S140 - 0.034299999475479126f * _S141 + 0.98610299825668335f * _S142), float3(s1_0 * s2_0, s1_0 * (1.0f - s2_0), 1.0f - s1_0)), 0.0f);
}


#line 1119 "shaders/include/vcm_core.slang"
float3 vcmWorldToCam_0(float3 p_0, KernelContext_0 thread* kernelContext_22)
{

#line 1119
    float _S143 = vpf_0(32U, kernelContext_22);


    float _S144 = p_0.x;

#line 1122
    float _S145 = _S143 * _S144;

#line 1122
    float _S146 = vpf_0(33U, kernelContext_22);

#line 1122
    float _S147 = p_0.y;

#line 1122
    float _S148 = _S145 + _S146 * _S147;

#line 1122
    float _S149 = vpf_0(34U, kernelContext_22);

#line 1122
    float _S150 = p_0.z;

#line 1122
    float _S151 = _S148 + _S149 * _S150;

#line 1122
    float _S152 = vpf_0(35U, kernelContext_22);

#line 1122
    float _S153 = _S151 + _S152;

#line 1122
    float _S154 = vpf_0(36U, kernelContext_22);
    float _S155 = _S154 * _S144;

#line 1123
    float _S156 = vpf_0(37U, kernelContext_22);

#line 1123
    float _S157 = _S155 + _S156 * _S147;

#line 1123
    float _S158 = vpf_0(38U, kernelContext_22);

#line 1123
    float _S159 = _S157 + _S158 * _S150;

#line 1123
    float _S160 = vpf_0(39U, kernelContext_22);

#line 1123
    float _S161 = _S159 + _S160;

#line 1123
    float _S162 = vpf_0(40U, kernelContext_22);
    float _S163 = _S162 * _S144;

#line 1124
    float _S164 = vpf_0(41U, kernelContext_22);

#line 1124
    float _S165 = _S163 + _S164 * _S147;

#line 1124
    float _S166 = vpf_0(42U, kernelContext_22);

#line 1124
    float _S167 = _S165 + _S166 * _S150;

#line 1124
    float _S168 = vpf_0(43U, kernelContext_22);

#line 1121
    return float3(_S153, _S161, _S167 + _S168);
}


#line 1174 "shaders/include/pt_core.slang"
float2 sampleAperture_0(float2 q_1, float aperture_0, uint blades_0, float rot_0)
{
    if(blades_0 < 3U)
    {
        float r_2 = aperture_0 * sqrt(q_1.x);
        float a_2 = 6.2831854820251465f * q_1.y;
        return float2(r_2 * cos(a_2), r_2 * sin(a_2));
    }
    float fn_0 = float(blades_0);
    float _S169 = q_1.y * fn_0;

#line 1183
    float _S170 = min(floor(_S169), fn_0 - 1.0f);

    float dTheta_0 = 6.2831854820251465f / fn_0;
    float a0_0 = _S170 * dTheta_0 + rot_0;
    float a1_0 = a0_0 + dTheta_0;


    return float2((aperture_0 * sqrt(q_1.x)))  * mix(float2(cos(a0_0), sin(a0_0)), float2(cos(a1_0), sin(a1_0)), float2((_S169 - _S170)) );
}


#line 1106 "shaders/include/vcm_core.slang"
struct VcmCamProj_0
{
    bool valid_1;
    uint px_0;
    uint py_0;
    uint pixel_0;
    float3 lensPos_0;
    float3 dirToCam_0;
    float distToCam_0;
    float cameraPdfW_0;
    float cameraPdfA_0;
};


#line 1128
VcmCamProj_0 vcmProjectToCamera_0(float3 worldPos_1, float3 ng_0, Rng_0 thread* rng_3, KernelContext_0 thread* kernelContext_23)
{
    float3 _S171 = float3(0.0f) ;

#line 1130
    thread VcmCamProj_0 outP_0;

#line 1130
    (&outP_0)->valid_1 = false;

#line 1130
    (&outP_0)->px_0 = 0U;

#line 1130
    (&outP_0)->py_0 = 0U;

#line 1130
    (&outP_0)->pixel_0 = 0U;

#line 1130
    (&outP_0)->lensPos_0 = _S171;

#line 1130
    (&outP_0)->dirToCam_0 = _S171;

#line 1130
    (&outP_0)->distToCam_0 = 0.0f;

#line 1130
    (&outP_0)->cameraPdfW_0 = 0.0f;

#line 1130
    (&outP_0)->cameraPdfA_0 = 0.0f;
    uint w_2 = kernelContext_23->params_0[int(0)];
    uint h_2 = kernelContext_23->params_0[int(1)];

#line 1132
    uint fullW_0;
    if(kernelContext_23->params_0[int(108)] > 0U)
    {

#line 1133
        fullW_0 = kernelContext_23->params_0[int(108)];

#line 1133
    }
    else
    {

#line 1133
        fullW_0 = w_2;

#line 1133
    }

#line 1133
    uint fullH_0;
    if(kernelContext_23->params_0[int(109)] > 0U)
    {

#line 1134
        fullH_0 = kernelContext_23->params_0[int(109)];

#line 1134
    }
    else
    {

#line 1134
        fullH_0 = h_2;

#line 1134
    }

#line 1134
    float _S172 = pf_0(2U, kernelContext_23);

#line 1134
    float _S173 = pf_0(105U, kernelContext_23);

#line 1134
    float pixelAspect_0;

    if(_S173 > 0.0f)
    {

#line 1136
        float _S174 = pf_0(105U, kernelContext_23);

#line 1136
        pixelAspect_0 = _S174;

#line 1136
    }
    else
    {

#line 1136
        pixelAspect_0 = 1.0f;

#line 1136
    }
    float _S175 = float(fullW_0);

#line 1137
    float _S176 = float(fullH_0);

#line 1137
    float aspect_0 = _S175 / _S176 * pixelAspect_0;
    bool isOrtho_0 = (kernelContext_23->params_0[int(100)] & 1U) != 0U;

#line 1138
    float _S177 = pf_0(8U, kernelContext_23);

#line 1138
    float _S178 = pf_0(12U, kernelContext_23);

#line 1138
    float _S179 = pf_0(16U, kernelContext_23);

    float3 cx_0 = float3(_S177, _S178, _S179);

#line 1140
    float _S180 = pf_0(9U, kernelContext_23);

#line 1140
    float _S181 = pf_0(13U, kernelContext_23);

#line 1140
    float _S182 = pf_0(17U, kernelContext_23);
    float3 cy_0 = float3(_S180, _S181, _S182);

#line 1141
    float _S183 = pf_0(10U, kernelContext_23);

#line 1141
    float _S184 = pf_0(14U, kernelContext_23);

#line 1141
    float _S185 = pf_0(18U, kernelContext_23);
    float3 cz_0 = float3(_S183, _S184, _S185);

#line 1142
    float _S186 = pf_0(11U, kernelContext_23);

#line 1142
    float _S187 = pf_0(15U, kernelContext_23);

#line 1142
    float _S188 = pf_0(19U, kernelContext_23);
    float3 cp_0 = float3(_S186, _S187, _S188);

#line 1143
    float3 _S189 = vcmWorldToCam_0(worldPos_1, kernelContext_23);


    float _S190 = _S189.z;

#line 1146
    if(_S190 >= -9.9999997473787516e-06f)
    {

#line 1147
        return outP_0;
    }

#line 1147
    float _S191 = pf_0(101U, kernelContext_23);

#line 1147
    float _S192 = pf_0(102U, kernelContext_23);



    float camZ_0 = - _S190;

#line 1151
    bool _S193;
    if(_S191 > 0.0f)
    {

#line 1152
        _S193 = camZ_0 < _S191;

#line 1152
    }
    else
    {

#line 1152
        _S193 = false;

#line 1152
    }

#line 1152
    if(_S193)
    {

#line 1152
        _S193 = true;

#line 1152
    }
    else
    {

#line 1152
        if(_S192 > 0.0f)
        {

#line 1152
            _S193 = camZ_0 > _S192;

#line 1152
        }
        else
        {

#line 1152
            _S193 = false;

#line 1152
        }

#line 1152
    }

#line 1152
    if(_S193)
    {

#line 1153
        return outP_0;
    }

#line 1153
    float _S194 = pf_0(3U, kernelContext_23);

#line 1153
    float _S195 = pf_0(4U, kernelContext_23);



    float2 _S196 = float2(0.0f) ;
    bool _S197 = _S194 > 0.0f;

#line 1158
    float2 lp_0;

#line 1158
    if(_S197)
    {

#line 1159
        float _S198 = Rng_next_0(rng_3);

#line 1159
        float _S199 = Rng_next_0(rng_3);

#line 1159
        float2 _S200 = float2(_S198, _S199);

#line 1159
        uint _S201 = kernelContext_23->params_0[int(103)];

#line 1159
        float _S202 = pf_0(104U, kernelContext_23);

#line 1159
        lp_0 = sampleAperture_0(_S200, _S194, _S201, _S202);

#line 1158
    }
    else
    {

#line 1158
        lp_0 = _S196;

#line 1158
    }

#line 1158
    float _S203 = vpf_0(21U, kernelContext_23);

#line 1158
    float u_1;

#line 1158
    float v_1;

#line 1158
    float cosAtCam_0;

#line 1158
    float distToCam_1;

#line 1158
    float3 dirToCam_1;

#line 1158
    float3 lensWorld_0;

#line 1168
    if(isOrtho_0)
    {
        if(_S197)
        {



            float _S204 = lp_0.x;

#line 1175
            float _S205 = 1.0f - camZ_0 / max(_S195, 9.9999997473787516e-05f);

#line 1175
            float u_2 = _S189.x - _S204 * _S205;
            float _S206 = lp_0.y;

#line 1176
            float v_2 = _S189.y - _S206 * _S205;
            float3 lensWorld_1 = cp_0 + cx_0 * float3((u_2 + _S204))  + cy_0 * float3((v_2 + _S206)) ;
            float3 toL_0 = lensWorld_1 - worldPos_1;
            float distToCam_2 = length(toL_0);
            if(distToCam_2 < 9.9999997473787516e-06f)
            {

#line 1181
                return outP_0;
            }

#line 1182
            float3 dirToCam_2 = toL_0 / float3(distToCam_2) ;
            float _S207 = max(dot(- dirToCam_2, - cz_0), 9.9999997473787516e-05f);

#line 1183
            u_1 = u_2;

#line 1183
            v_1 = v_2;

#line 1183
            dirToCam_1 = dirToCam_2;

#line 1183
            cosAtCam_0 = _S207;

#line 1183
            distToCam_1 = distToCam_2;

#line 1183
            lensWorld_0 = lensWorld_1;

#line 1170
        }
        else
        {

#line 1187
            float u_3 = _S189.x;
            float v_3 = _S189.y;
            float3 _S208 = cp_0 + cx_0 * float3(u_3)  + cy_0 * float3(v_3) ;

            float3 _S209 = normalize(cz_0);

#line 1191
            u_1 = u_3;

#line 1191
            v_1 = v_3;

#line 1191
            dirToCam_1 = _S209;

#line 1191
            cosAtCam_0 = 1.0f;

#line 1191
            distToCam_1 = camZ_0;

#line 1191
            lensWorld_0 = _S208;

#line 1170
        }

#line 1168
    }
    else
    {

#line 1197
        float _S210 = lp_0.x;

#line 1197
        float _S211 = lp_0.y;

#line 1197
        float3 lensWorld_2 = cp_0 + cx_0 * float3(_S210)  + cy_0 * float3(_S211) ;
        float3 _S212 = float3(_S210, _S211, 0.0f);

#line 1198
        float3 dCam_0 = _S189 - _S212;
        float _S213 = dCam_0.z;

#line 1199
        if(_S213 >= -9.9999997473787516e-06f)
        {

#line 1200
            return outP_0;
        }

#line 1201
        if(_S197)
        {

            float3 pFocus_0 = _S212 + dCam_0 * float3((- _S195 / _S213)) ;
            float _S214 = max(_S195, 9.9999997473787516e-05f);
            float _S215 = pFocus_0.y / _S214;

#line 1206
            u_1 = pFocus_0.x / _S214;

#line 1206
            v_1 = _S215;

#line 1201
        }
        else
        {

#line 1210
            float _S216 = - _S213;
            float _S217 = dCam_0.y / _S216;

#line 1211
            u_1 = dCam_0.x / _S216;

#line 1211
            v_1 = _S217;

#line 1201
        }

#line 1213
        float3 toL_1 = lensWorld_2 - worldPos_1;
        float distToCam_3 = length(toL_1);
        if(distToCam_3 < 9.9999997473787516e-06f)
        {

#line 1216
            return outP_0;
        }

#line 1217
        float3 dirToCam_3 = toL_1 / float3(distToCam_3) ;
        float cosAtCam_1 = dot(- dirToCam_3, - cz_0);
        if(cosAtCam_1 <= 9.9999997473787516e-05f)
        {

#line 1220
            return outP_0;
        }

#line 1220
        dirToCam_1 = dirToCam_3;

#line 1220
        cosAtCam_0 = cosAtCam_1;

#line 1220
        distToCam_1 = distToCam_3;

#line 1220
        lensWorld_0 = lensWorld_2;

#line 1168
    }

#line 1223
    float _S218 = u_1 / max(aspect_0 * _S172, 9.99999997475242708e-07f);

#line 1223
    float _S219 = pf_0(39U, kernelContext_23);

#line 1223
    float ndcX_0 = _S218 - _S219;
    float _S220 = v_1 / max(_S172, 9.99999997475242708e-07f);

#line 1224
    float _S221 = pf_0(40U, kernelContext_23);


    float rx_0 = 0.5f * (ndcX_0 + 1.0f) * _S175 - float(kernelContext_23->params_0[int(106)]);
    float ry_0 = 0.5f * (1.0f - (_S220 - _S221)) * _S176 - float(kernelContext_23->params_0[int(107)]);
    if(rx_0 < 0.0f)
    {

#line 1229
        _S193 = true;

#line 1229
    }
    else
    {

#line 1229
        _S193 = ry_0 < 0.0f;

#line 1229
    }

#line 1229
    if(_S193)
    {

#line 1229
        _S193 = true;

#line 1229
    }
    else
    {

#line 1229
        _S193 = rx_0 >= float(w_2);

#line 1229
    }

#line 1229
    if(_S193)
    {

#line 1229
        _S193 = true;

#line 1229
    }
    else
    {

#line 1229
        _S193 = ry_0 >= float(h_2);

#line 1229
    }

#line 1229
    if(_S193)
    {

#line 1230
        return outP_0;
    }
    uint _S222 = min(uint(rx_0), w_2 - 1U);
    uint _S223 = min(uint(ry_0), h_2 - 1U);
    float cosGeoCam_0 = dot(ng_0, dirToCam_1);
    if(cosGeoCam_0 <= 9.9999997473787516e-06f)
    {

#line 1236
        return outP_0;
    }

#line 1236
    float cameraPdfW_1;

    if(isOrtho_0)
    {

#line 1238
        cameraPdfW_1 = 1.0f / max(_S203, 9.999999960041972e-13f);

#line 1238
    }
    else
    {

#line 1238
        cameraPdfW_1 = 1.0f / max(_S203 * cosAtCam_0 * cosAtCam_0 * cosAtCam_0, 9.999999960041972e-13f);

#line 1238
    }

#line 1238
    float cameraPdfA_1;
    if(isOrtho_0)
    {

#line 1239
        cameraPdfA_1 = cameraPdfW_1 * cosGeoCam_0;

#line 1239
    }
    else
    {

#line 1239
        cameraPdfA_1 = cameraPdfW_1 * cosGeoCam_0 / max(distToCam_1 * distToCam_1, 1.00000001335143196e-10f);

#line 1239
    }

    (&outP_0)->valid_1 = true;
    (&outP_0)->px_0 = _S222;
    (&outP_0)->py_0 = _S223;
    (&outP_0)->pixel_0 = _S223 * w_2 + _S222;
    (&outP_0)->lensPos_0 = lensWorld_0;
    (&outP_0)->dirToCam_0 = dirToCam_1;
    (&outP_0)->distToCam_0 = distToCam_1;
    (&outP_0)->cameraPdfW_0 = cameraPdfW_1;
    (&outP_0)->cameraPdfA_0 = cameraPdfA_1;
    return outP_0;
}


#line 1097
VcmCamProj_0 vcmProjectVolumeToCamera_0(float3 worldPos_2, Rng_0 thread* rng_4, KernelContext_0 thread* kernelContext_24)
{

#line 1097
    float _S224 = pf_0(11U, kernelContext_24);

#line 1097
    float _S225 = pf_0(15U, kernelContext_24);

#line 1097
    float _S226 = pf_0(19U, kernelContext_24);

#line 1097
    VcmCamProj_0 _S227 = vcmProjectToCamera_0(worldPos_2, normalize(float3(_S224, _S225, _S226) - worldPos_2), rng_4, kernelContext_24);



    return _S227;
}


#line 783 "shaders/include/pt_core.slang"
bool occluded_0(float3 o_3, float3 d_1, float tmax_0, KernelContext_0 thread* kernelContext_25)
{

#line 783
    bool _S228;

    if(!alphaCompiled_0)
    {

#line 785
        _S228 = true;

#line 785
    }
    else
    {

#line 785
        _S228 = kernelContext_25->params_0[int(81)] == 0U;

#line 785
    }

#line 785
    if(_S228)
    {
        thread RayDesc_0 ray_1;
        (&ray_1)->Origin_0 = o_3;
        (&ray_1)->Direction_0 = d_1;
        (&ray_1)->TMin_0 = 0.0f;
        (&ray_1)->TMax_0 = tmax_0;
        thread raytracing::intersection_query<raytracing::triangle_data, raytracing::instancing> q_2;
        (&q_2)->reset({ (ray_1.Origin_0), (ray_1.Direction_0), (ray_1.TMin_0), (ray_1.TMax_0) }, (kernelContext_25->scene_0), (16U), _slang_ray_flags_to_intersection_params((5U)));
        for(;;)
        {

#line 794
            bool _S229 = ((&q_2)->next());

#line 794
            if(_S229)
            {
            }
            else
            {

#line 794
                break;
            }

#line 794
        }
        uint _S230 = (_slang_committed_intersection_type_to_uint((&q_2)->get_committed_intersection_type()));

#line 795
        return _S230 == 1U;
    }

#line 795
    uint layer_0 = 0U;

#line 795
    float3 _S231 = o_3;

#line 795
    float _S232 = tmax_0;

    for(;;)
    {

#line 797
        if(layer_0 < 8U)
        {
        }
        else
        {

#line 797
            break;
        }
        thread RayDesc_0 ray_2;
        (&ray_2)->Origin_0 = _S231;
        (&ray_2)->Direction_0 = d_1;
        (&ray_2)->TMin_0 = 0.0f;
        (&ray_2)->TMax_0 = _S232;
        thread raytracing::intersection_query<raytracing::triangle_data, raytracing::instancing> q_3;
        (&q_3)->reset({ (ray_2.Origin_0), (ray_2.Direction_0), (ray_2.TMin_0), (ray_2.TMax_0) }, (kernelContext_25->scene_0), (16U), _slang_ray_flags_to_intersection_params((1U)));
        for(;;)
        {

#line 806
            bool _S233 = ((&q_3)->next());

#line 806
            if(_S233)
            {
            }
            else
            {

#line 806
                break;
            }

#line 806
        }
        uint _S234 = (_slang_committed_intersection_type_to_uint((&q_3)->get_committed_intersection_type()));

#line 807
        if(_S234 != 1U)
        {

#line 808
            return false;
        }

#line 809
        uint _S235 = ((&q_3)->get_committed_instance_id());

#line 809
        uint _S236 = ((&q_3)->get_committed_primitive_id());

#line 809
        float2 _S237 = ((&q_3)->get_committed_triangle_barycentric_coord());

#line 809
        float _S238 = opacityAt_0(_S235, _S236, _S237, kernelContext_25);
        if(_S238 >= 1.0f)
        {

#line 811
            return true;
        }
        uint h_3 = (((((((as_type<uint>((_S231.x))) * 73856093U) ^ ((as_type<uint>((_S231.y))) * 19349663U)) ^ ((as_type<uint>((_S231.z))) * 83492791U)) ^ ((as_type<uint>((d_1.x))) * 2654435761U)) ^ ((as_type<uint>((d_1.y))) * 40503U)) ^ ((as_type<uint>((d_1.z))) * 2246822519U)) ^ (layer_0 * 3266489917U);

        uint h_4 = (h_3 ^ (h_3 >> 16U)) * 2146121005U;

        uint h_5 = (h_4 ^ (h_4 >> 15U)) * 2221713035U;

        if((float((h_5 ^ (h_5 >> 16U)) >> 8U) * 5.9604644775390625e-08f) < _S238)
        {

#line 820
            return true;
        }

#line 821
        float _S239 = ((&q_3)->get_committed_distance());

#line 821
        float adv_0 = _S239 + 9.9999997473787516e-05f;
        float3 _S240 = _S231 + d_1 * float3(adv_0) ;
        float _S241 = _S232 - adv_0;
        if(_S241 <= 0.0f)
        {

#line 825
            return false;
        }

#line 797
        layer_0 = layer_0 + 1U;

#line 797
        _S231 = _S240;

#line 797
        _S232 = _S241;

#line 797
    }

#line 827
    return true;
}


#line 1082 "shaders/include/vcm_core.slang"
float vcmHgPhase_0(float cosTheta_0, float g_0)
{
    float g2_0 = g_0 * g_0;
    float _S242 = max(1.0f + g2_0 - 2.0f * g_0 * cosTheta_0, 9.9999997473787516e-05f);
    return (1.0f - g2_0) / (12.566370964050293f * _S242 * sqrt(_S242));
}


#line 20 "shaders/include/spectral.slang"
float3 cie1931Xyz_0(float lam_1)
{
    float _S243 = lam_1 - 442.0f;

#line 22
    float _S244;

#line 22
    if(lam_1 < 442.0f)
    {

#line 22
        _S244 = 0.062399998307228088f;

#line 22
    }
    else
    {

#line 22
        _S244 = 0.037399999797344208f;

#line 22
    }

#line 22
    float t1_0 = _S243 * _S244;
    float _S245 = lam_1 - 599.79998779296875f;

#line 23
    if(lam_1 < 599.79998779296875f)
    {

#line 23
        _S244 = 0.026399999856948853f;

#line 23
    }
    else
    {

#line 23
        _S244 = 0.03229999914765358f;

#line 23
    }

#line 23
    float t2_0 = _S245 * _S244;
    float _S246 = lam_1 - 501.10000610351562f;

#line 24
    if(lam_1 < 501.10000610351562f)
    {

#line 24
        _S244 = 0.048999998718500137f;

#line 24
    }
    else
    {

#line 24
        _S244 = 0.038199998438358307f;

#line 24
    }

#line 24
    float t3_0 = _S246 * _S244;
    float x_3 = 0.3619999885559082f * exp(-0.5f * t1_0 * t1_0) + 1.0559999942779541f * exp(-0.5f * t2_0 * t2_0) - 0.064999997615814209f * exp(-0.5f * t3_0 * t3_0);

    float _S247 = lam_1 - 568.79998779296875f;

#line 27
    if(lam_1 < 568.79998779296875f)
    {

#line 27
        _S244 = 0.021299999207258224f;

#line 27
    }
    else
    {

#line 27
        _S244 = 0.024700000882148743f;

#line 27
    }

#line 27
    float u1_4 = _S247 * _S244;
    float _S248 = lam_1 - 530.9000244140625f;

#line 28
    if(lam_1 < 530.9000244140625f)
    {

#line 28
        _S244 = 0.061299998313188553f;

#line 28
    }
    else
    {

#line 28
        _S244 = 0.032200001180171967f;

#line 28
    }

#line 28
    float u2_4 = _S248 * _S244;
    float y_0 = 0.82099997997283936f * exp(-0.5f * u1_4 * u1_4) + 0.28600001335144043f * exp(-0.5f * u2_4 * u2_4);

    float _S249 = lam_1 - 437.0f;

#line 31
    if(lam_1 < 437.0f)
    {

#line 31
        _S244 = 0.08449999988079071f;

#line 31
    }
    else
    {

#line 31
        _S244 = 0.027799999341368675f;

#line 31
    }

#line 31
    float v1_0 = _S249 * _S244;
    float _S250 = lam_1 - 459.0f;

#line 32
    if(lam_1 < 459.0f)
    {

#line 32
        _S244 = 0.038499999791383743f;

#line 32
    }
    else
    {

#line 32
        _S244 = 0.072499997913837433f;

#line 32
    }

#line 32
    float v2_0 = _S250 * _S244;

    return float3(x_3, y_0, 1.2170000076293945f * exp(-0.5f * v1_0 * v1_0) + 0.6809999942779541f * exp(-0.5f * v2_0 * v2_0));
}



float3 spectralCmfRgb_0(float lam_2)
{
    float3 xyz_0 = cie1931Xyz_0(lam_2);

    float _S251 = xyz_0.x;

#line 43
    float _S252 = xyz_0.y;

#line 43
    float _S253 = xyz_0.z;



    return float3(3.2404541969299316f * _S251 - 1.5371384620666504f * _S252 - 0.49853140115737915f * _S253, -0.96926599740982056f * _S251 + 1.8760107755661011f * _S252 + 0.041556000709533691f * _S253, 0.055643398314714432f * _S251 - 0.20402589440345764f * _S252 + 1.057225227355957f * _S253) * float3(2.6528232097625732f, 3.3457438945770264f, 3.5037717819213867f);
}


#line 143 "shaders/include/pt_core.slang"
float3 clampIndirect_0(uint depth_0, float3 c_2, KernelContext_0 thread* kernelContext_26)
{
    float limit_0 = (as_type<float>((kernelContext_26->params_0[int(83)])));

#line 145
    bool _S254;
    if(depth_0 > 0U)
    {

#line 146
        _S254 = limit_0 > 0.0f;

#line 146
    }
    else
    {

#line 146
        _S254 = false;

#line 146
    }

#line 146
    float3 _S255;

#line 146
    if(_S254)
    {
        float _S256 = max(c_2.x, max(c_2.y, c_2.z));
        if(_S256 > limit_0)
        {

#line 149
            _S255 = c_2 * float3((limit_0 / _S256)) ;

#line 149
        }
        else
        {

#line 149
            _S255 = c_2;

#line 149
        }

#line 146
    }
    else
    {

#line 146
        _S255 = c_2;

#line 146
    }

#line 152
    return _S255;
}


#line 336 "shaders/include/vcm_core.slang"
void vcmAtomicAddFloat_0(uint idx_0, float val_0, KernelContext_0 thread* kernelContext_27)
{

#line 336
    bool _S257;

    if(val_0 == 0.0f)
    {

#line 338
        _S257 = true;

#line 338
    }
    else
    {

#line 338
        _S257 = isnan(val_0);

#line 338
    }

#line 338
    if(_S257)
    {

#line 338
        _S257 = true;

#line 338
    }
    else
    {

#line 338
        _S257 = isinf(val_0);

#line 338
    }

#line 338
    if(_S257)
    {

#line 339
        return;
    }

#line 339
    uint expected_0 = *(kernelContext_27->vcmLightImage_0+idx_0);

#line 339
    uint iter_0 = 0U;

    for(;;)
    {

#line 341
        if(iter_0 < 64U)
        {
        }
        else
        {

#line 341
            break;
        }


        uint original_0;
        {
        uint _metal_cas_comparand = expected_0;
        atomic_compare_exchange_weak_explicit(((atomic_uint device*)(kernelContext_27->vcmLightImage_0+idx_0)), &_metal_cas_comparand, (as_type<uint>(((as_type<float>((expected_0))) + val_0))), memory_order_relaxed, memory_order_relaxed);
        original_0 = _metal_cas_comparand;
        }

#line 346
        if(original_0 == expected_0)
        {

#line 347
            return;
        }

#line 341
        uint _S258 = iter_0 + 1U;

#line 341
        expected_0 = original_0;

#line 341
        iter_0 = _S258;

#line 341
    }

#line 350
    return;
}


#line 352
void vcmSplatPixel_0(uint pixel_1, float3 rad_0, KernelContext_0 thread* kernelContext_28)
{

#line 352
    bool _S259;

    if(any(isnan(rad_0)))
    {

#line 354
        _S259 = true;

#line 354
    }
    else
    {

#line 354
        _S259 = any(isinf(rad_0));

#line 354
    }

#line 354
    if(_S259)
    {

#line 355
        return;
    }

    float _S260 = rad_0.x;

#line 358
    float _S261 = rad_0.y;

#line 358
    float _S262 = rad_0.z;

#line 358
    if((abs(_S260) + abs(_S261) + abs(_S262)) <= 0.0f)
    {

#line 359
        return;
    }

#line 360
    uint base_1 = 3U * pixel_1;

#line 360
    vcmAtomicAddFloat_0(base_1, _S260, kernelContext_28);

#line 360
    vcmAtomicAddFloat_0(base_1 + 1U, _S261, kernelContext_28);

#line 360
    vcmAtomicAddFloat_0(base_1 + 2U, _S262, kernelContext_28);



    return;
}


#line 330
bool vcmSpectralEnabled_0(KernelContext_0 thread* kernelContext_29)
{

#line 330
    return (kernelContext_29->vcmParams_0[int(3)] & 16U) != 0U;
}


#line 10 "shaders/include/spectral.slang"
float4 sampleHeroWavelengths_0(float u_4)
{

#line 16
    return float4(380.0f)  + float4(fract(u_4), fract(u_4 + 0.25f), fract(u_4 + 0.5f), fract(u_4 + 0.75f)) * float4(340.0f) ;
}


#line 171 "shaders/include/pt_core.slang"
struct InstXform_0
{
    float4 r0_0;
    float4 r1_0;
    float4 r2_4;
};


#line 185
InstXform_0 loadInstXform_0(uint base_2, KernelContext_0 thread* kernelContext_30)
{
    thread InstXform_0 xf_0;
    (&xf_0)->r0_0 = float4((as_type<float>((kernelContext_30->instances_0[base_2]))), (as_type<float>((kernelContext_30->instances_0[base_2 + 1U]))), (as_type<float>((kernelContext_30->instances_0[base_2 + 2U]))), (as_type<float>((kernelContext_30->instances_0[base_2 + 3U]))));
    (&xf_0)->r1_0 = float4((as_type<float>((kernelContext_30->instances_0[base_2 + 4U]))), (as_type<float>((kernelContext_30->instances_0[base_2 + 5U]))), (as_type<float>((kernelContext_30->instances_0[base_2 + 6U]))), (as_type<float>((kernelContext_30->instances_0[base_2 + 7U]))));
    (&xf_0)->r2_4 = float4((as_type<float>((kernelContext_30->instances_0[base_2 + 8U]))), (as_type<float>((kernelContext_30->instances_0[base_2 + 9U]))), (as_type<float>((kernelContext_30->instances_0[base_2 + 10U]))), (as_type<float>((kernelContext_30->instances_0[base_2 + 11U]))));
    return xf_0;
}


#line 169
float3 vertexPos_0(uint v_4, KernelContext_0 thread* kernelContext_31)
{

#line 169
    uint _S263 = 3U * v_4;

#line 169
    return float3(kernelContext_31->positions_0[_S263], kernelContext_31->positions_0[_S263 + 1U], kernelContext_31->positions_0[_S263 + 2U]);
}


#line 194
float3 xformPoint_0(const InstXform_0 thread* xf_1, float3 p_1)
{
    return float3(dot(xf_1->r0_0.xyz, p_1) + xf_1->r0_0.w, dot(xf_1->r1_0.xyz, p_1) + xf_1->r1_0.w, dot(xf_1->r2_4.xyz, p_1) + xf_1->r2_4.w);
}


#line 49 "shaders/include/terminator.slang"
float3 offsetRayT_0(float3 p_2, float3 ng_1, float rayT_0)
{

    return p_2 + ng_1 * float3(max(max(max(abs(p_2.x), abs(p_2.y)), max(abs(p_2.z), rayT_0)) * 1.9999999494757503e-05f, 9.99999997475242708e-07f)) ;
}


#line 230 "shaders/include/pt_core.slang"
float3 vertexNormal_0(uint v_5, KernelContext_0 thread* kernelContext_32)
{

#line 230
    uint _S264 = 3U * v_5;

#line 230
    return float3(kernelContext_32->vnormals_0[_S264], kernelContext_32->vnormals_0[_S264 + 1U], kernelContext_32->vnormals_0[_S264 + 2U]);
}


#line 178
struct NormalXform_0
{
    float3 c0_0;
    float3 c1_0;
    float3 c2_0;
};


#line 202
NormalXform_0 makeNormalXform_0(const InstXform_0 thread* xf_2)
{
    float3 _S265 = xf_2->r1_0.xyz;

#line 204
    float3 _S266 = xf_2->r2_4.xyz;

#line 204
    float3 c0_1 = cross(_S265, _S266);
    float3 _S267 = xf_2->r0_0.xyz;

#line 205
    float s_1;

#line 205
    if((dot(_S267, c0_1)) < 0.0f)
    {

#line 205
        s_1 = -1.0f;

#line 205
    }
    else
    {

#line 205
        s_1 = 1.0f;

#line 205
    }
    thread NormalXform_0 nx_0;
    (&nx_0)->c0_0 = float3(s_1)  * c0_1;
    (&nx_0)->c1_0 = float3(s_1)  * cross(_S266, _S267);
    (&nx_0)->c2_0 = float3(s_1)  * cross(_S267, _S265);
    return nx_0;
}

float3 xformNormal_0(const NormalXform_0 thread* nx_1, float3 n_2)
{
    return float3(dot(nx_1->c0_0, n_2), dot(nx_1->c1_0, n_2), dot(nx_1->c2_0, n_2));
}


#line 11 "shaders/include/terminator.slang"
float3 terminatorLift_0(float3 d_2, float3 n_3)
{
    float l_0 = dot(n_3, n_3);
    if(l_0 < 9.99999968265522539e-21f)
    {

#line 15
        return float3(0.0f) ;
    }

#line 16
    float3 _S268 = n_3 * float3(rsqrt(l_0)) ;
    return float3(- min(dot(d_2, _S268), 0.0f))  * _S268;
}

float3 shadingPointOffset_0(float3 p_3, float3 p0_0, float3 p1_0, float3 p2_0, float3 n0_0, float3 n1_0, float3 n2_0, float b1_0, float b2_0, float3 ng_2)
{

#line 20
    float3 _S269 = float3((1.0f - b1_0 - b2_0)) ;

#line 20
    float3 _S270 = float3(b1_0) ;

#line 20
    float3 _S271 = float3(b2_0) ;

#line 20
    float s_2;



    if((dot(_S269 * n0_0 + _S270 * n1_0 + _S271 * n2_0, ng_2)) < 0.0f)
    {

#line 24
        s_2 = -1.0f;

#line 24
    }
    else
    {

#line 24
        s_2 = 1.0f;

#line 24
    }
    return p_3 + _S269 * terminatorLift_0(p_3 - p0_0, float3(s_2)  * n0_0) + _S270 * terminatorLift_0(p_3 - p1_0, float3(s_2)  * n1_0) + _S271 * terminatorLift_0(p_3 - p2_0, float3(s_2)  * n2_0);
}


#line 88 "shaders/include/spectral.slang"
float dispersiveIorNm_0(float ior_0, float dispersion_0, float lamNm_0)
{
    float lam_3 = clamp(lamNm_0, 380.0f, 720.0f);

    return max(ior_0 + (ior_0 - 1.0f) * 0.05000000074505806f * dispersion_0 * ((1.0f / (lam_3 * lam_3) - 3.35317099597887136e-06f) / 1.91029403140419163e-06f), 1.0f);
}


#line 536 "shaders/include/vcm_core.slang"
struct VcmHitInfo_0
{
    float3 hit_1;
    float3 p_4;
    float3 nOut_0;
    float3 ng_3;
    float3 n_4;
    float3 T_0;
    float3 B_0;
    float3 albedo_0;
    float3 le_3;
    float metallic_0;
    float rough_0;
    float alpha_0;
    float alphaX_0;
    float alphaY_0;
    float transmission_0;
    float ior_1;
    float dispersion_1;
    float coat_0;
    float coatRough_0;
    float3 sheenColor_0;
    float sheenRough_0;
    float iridescence_0;
    float iridescenceIor_0;
    float iridescenceThickness_0;
    float3 volAbs_0;
    float volDensity_0;
    bool outside_0;
    uint instIdx_1;
    uint primIdx_0;
    uint matIdx_0;
    float hitT_0;
};



VcmHitInfo_0 vcmDecodeHit_0(const Hit_0 thread* hq_0, float3 org_3, float3 dir_11, float pathLen_0, float lambdaDisp_0, KernelContext_0 thread* kernelContext_33)
{
    float3 _S272 = float3(0.0f) ;

#line 575
    thread VcmHitInfo_0 hi_0;

#line 575
    (&hi_0)->hit_1 = _S272;

#line 575
    (&hi_0)->p_4 = _S272;

#line 575
    (&hi_0)->nOut_0 = _S272;

#line 575
    (&hi_0)->ng_3 = _S272;

#line 575
    (&hi_0)->n_4 = _S272;

#line 575
    (&hi_0)->T_0 = _S272;

#line 575
    (&hi_0)->B_0 = _S272;

#line 575
    (&hi_0)->albedo_0 = _S272;

#line 575
    (&hi_0)->le_3 = _S272;

#line 575
    (&hi_0)->metallic_0 = 0.0f;

#line 575
    (&hi_0)->rough_0 = 0.0f;

#line 575
    (&hi_0)->alpha_0 = 0.0f;

#line 575
    (&hi_0)->alphaX_0 = 0.0f;

#line 575
    (&hi_0)->alphaY_0 = 0.0f;

#line 575
    (&hi_0)->transmission_0 = 0.0f;

#line 575
    (&hi_0)->ior_1 = 0.0f;

#line 575
    (&hi_0)->dispersion_1 = 0.0f;

#line 575
    (&hi_0)->coat_0 = 0.0f;

#line 575
    (&hi_0)->coatRough_0 = 0.0f;

#line 575
    (&hi_0)->sheenColor_0 = _S272;

#line 575
    (&hi_0)->sheenRough_0 = 0.0f;

#line 575
    (&hi_0)->iridescence_0 = 0.0f;

#line 575
    (&hi_0)->iridescenceIor_0 = 0.0f;

#line 575
    (&hi_0)->iridescenceThickness_0 = 0.0f;

#line 575
    (&hi_0)->volAbs_0 = _S272;

#line 575
    (&hi_0)->volDensity_0 = 0.0f;

#line 575
    (&hi_0)->outside_0 = false;

#line 575
    (&hi_0)->instIdx_1 = 0U;

#line 575
    (&hi_0)->primIdx_0 = 0U;

#line 575
    (&hi_0)->matIdx_0 = 0U;

#line 575
    (&hi_0)->hitT_0 = 0.0f;
    (&hi_0)->instIdx_1 = hq_0->inst_0;
    (&hi_0)->primIdx_0 = hq_0->prim_0;

#line 577
    float _S273 = hq_0->t_2;
    (&hi_0)->hitT_0 = hq_0->t_2;

    uint inst_2 = hq_0->inst_0 * 16U;
    uint tri_1 = kernelContext_33->instances_0[inst_2 + 1U] + 3U * hq_0->prim_0;
    uint vo_1 = kernelContext_33->instances_0[inst_2];
    uint i0_0 = kernelContext_33->indices_0[tri_1] + vo_1;
    uint i1_0 = kernelContext_33->indices_0[tri_1 + 1U] + vo_1;
    uint i2_0 = kernelContext_33->indices_0[tri_1 + 2U] + vo_1;

#line 585
    InstXform_0 _S274 = loadInstXform_0(inst_2 + 4U, kernelContext_33);

#line 585
    float3 _S275 = vertexPos_0(i0_0, kernelContext_33);

#line 585
    thread InstXform_0 _S276 = _S274;

#line 585
    float3 _S277 = xformPoint_0(&_S276, _S275);

#line 585
    float3 _S278 = vertexPos_0(i1_0, kernelContext_33);

#line 585
    thread InstXform_0 _S279 = _S274;

#line 585
    float3 _S280 = xformPoint_0(&_S279, _S278);

#line 585
    float3 _S281 = vertexPos_0(i2_0, kernelContext_33);

#line 585
    thread InstXform_0 _S282 = _S274;

#line 585
    float3 _S283 = xformPoint_0(&_S282, _S281);

#line 590
    float3 e1_0 = _S280 - _S277;
    float3 e2_0 = _S283 - _S277;
    float3 _S284 = cross(e1_0, e2_0);

#line 592
    float3 nOut_1 = normalize(_S284);
    float3 wo_0 = - dir_11;
    bool outside_1 = (dot(nOut_1, wo_0)) > 0.0f;

#line 594
    float3 ng_4;
    if(outside_1)
    {

#line 595
        ng_4 = nOut_1;

#line 595
    }
    else
    {

#line 595
        ng_4 = - nOut_1;

#line 595
    }
    float3 hit_2 = org_3 + dir_11 * float3(_S273) ;
    float b1_1 = hq_0->bary_0.x;
    float b2_1 = hq_0->bary_0.y;
    float b0_0 = 1.0f - b1_1 - b2_1;

    float3 _S285 = offsetRayT_0(hit_2, ng_4, _S273);

#line 601
    float3 _S286 = vertexNormal_0(i0_0, kernelContext_33);

#line 601
    float3 _S287 = vertexNormal_0(i1_0, kernelContext_33);

#line 601
    float3 _S288 = vertexNormal_0(i2_0, kernelContext_33);

#line 601
    float3 _S289 = float3(b0_0) ;

#line 601
    float3 _S290 = float3(b1_1) ;

#line 601
    float3 _S291 = float3(b2_1) ;



    float3 nsObj_0 = _S289 * _S286 + _S290 * _S287 + _S291 * _S288;

#line 605
    float3 ns_0;

#line 605
    float3 p_5;

    if((dot(nsObj_0, nsObj_0)) > 9.999999960041972e-13f)
    {

#line 607
        thread InstXform_0 _S292 = _S274;

#line 607
        NormalXform_0 _S293 = makeNormalXform_0(&_S292);

#line 607
        thread NormalXform_0 _S294 = _S293;

#line 607
        float3 _S295 = xformNormal_0(&_S294, _S286);

#line 607
        thread NormalXform_0 _S296 = _S293;

#line 607
        float3 _S297 = xformNormal_0(&_S296, _S287);

#line 607
        thread NormalXform_0 _S298 = _S293;

#line 607
        float3 _S299 = xformNormal_0(&_S298, _S288);

#line 613
        float3 ns_1 = normalize(_S289 * _S295 + _S290 * _S297 + _S291 * _S299);
        if((dot(ns_1, nOut_1)) < 0.0f)
        {

#line 614
            ns_0 = - ns_1;

#line 614
        }
        else
        {

#line 614
            ns_0 = ns_1;

#line 614
        }

#line 614
        p_5 = offsetRayT_0(shadingPointOffset_0(hit_2, _S277, _S280, _S283, _S295, _S297, _S299, b1_1, b2_1, ng_4), ng_4, _S273);

#line 607
    }
    else
    {

#line 607
        ns_0 = nOut_1;

#line 607
        p_5 = _S285;

#line 607
    }

#line 607
    float3 n_5;

#line 618
    if(outside_1)
    {

#line 618
        n_5 = ns_0;

#line 618
    }
    else
    {

#line 618
        n_5 = - ns_0;

#line 618
    }

    uint matIdx_1 = kernelContext_33->instances_0[inst_2 + 2U];
    uint mi_1 = matIdx_1 * 56U;
    uint matFlags_0 = (as_type<uint>((kernelContext_33->materials_0[mi_1 + 35U])));
    float3 albedo_1 = float3(kernelContext_33->materials_0[mi_1], kernelContext_33->materials_0[mi_1 + 1U], kernelContext_33->materials_0[mi_1 + 2U]);

#line 623
    float3 albedo_2;
    if((matFlags_0 & 1U) != 0U)
    {
        uint _S300 = 8U * i0_0;
        uint _S301 = 8U * i1_0;
        uint _S302 = 8U * i2_0;

#line 628
        albedo_2 = albedo_1 * (_S289 * float3(kernelContext_33->uvs_0[_S300 + 4U], kernelContext_33->uvs_0[_S300 + 5U], kernelContext_33->uvs_0[_S300 + 6U]) + _S290 * float3(kernelContext_33->uvs_0[_S301 + 4U], kernelContext_33->uvs_0[_S301 + 5U], kernelContext_33->uvs_0[_S301 + 6U]) + _S291 * float3(kernelContext_33->uvs_0[_S302 + 4U], kernelContext_33->uvs_0[_S302 + 5U], kernelContext_33->uvs_0[_S302 + 6U]));

#line 624
    }
    else
    {

#line 624
        albedo_2 = albedo_1;

#line 624
    }

#line 632
    uint texBase_0 = uint(kernelContext_33->materials_0[mi_1 + 10U]);
    uint texMR_0 = uint(kernelContext_33->materials_0[mi_1 + 11U]);
    uint texEm_0 = uint(kernelContext_33->materials_0[mi_1 + 12U]);
    uint texNm_0 = uint(kernelContext_33->materials_0[mi_1 + 13U]);
    float aniso_0 = clamp(kernelContext_33->materials_0[mi_1 + 32U], 0.0f, 1.0f);
    float anisoRot_0 = kernelContext_33->materials_0[mi_1 + 33U];
    uint texAniso_0 = uint(kernelContext_33->materials_0[mi_1 + 34U]);
    uint texCoat_0 = uint(kernelContext_33->materials_0[mi_1 + 36U]);
    uint texCoatRough_0 = uint(kernelContext_33->materials_0[mi_1 + 37U]);
    uint texSheenCol_0 = uint(kernelContext_33->materials_0[mi_1 + 38U]);
    uint texSheenRough_0 = uint(kernelContext_33->materials_0[mi_1 + 39U]);
    uint texTrans_0 = uint(kernelContext_33->materials_0[mi_1 + 40U]);
    uint texIrid_0 = uint(kernelContext_33->materials_0[mi_1 + 46U]);
    uint texIridThick_0 = uint(kernelContext_33->materials_0[mi_1 + 47U]);

    float2 _S303 = float2(1.0f) ;
    float3 _S304 = float3(1.0f) ;
    float3 _S305 = float3(1.0f, 0.5f, 1.0f);

#line 649
    bool hasUvTg_0;

#line 660
    if((texBase_0 + texMR_0 + texEm_0 + texNm_0 + texAniso_0 + texCoat_0 + texCoatRough_0 + texSheenCol_0 + texSheenRough_0 + texTrans_0 + texIrid_0 + texIridThick_0) > 0U)
    {

#line 660
        hasUvTg_0 = true;

#line 660
    }
    else
    {

#line 660
        hasUvTg_0 = aniso_0 > 9.9999997473787516e-05f;

#line 660
    }

#line 660
    float3 texEmission_0;

#line 660
    float3 anisoTexVal_0;

#line 660
    float3 texSheenColMul_0;

#line 660
    float3 uvTg_0;

#line 660
    float2 texRM_0;

#line 660
    float texCoatMul_0;

#line 660
    float texCoatRoughMul_0;

#line 660
    float texSheenRoughMul_0;

#line 660
    float texTransMul_0;

#line 660
    float texIridMul_0;

#line 660
    float texIridThickVal_0;

#line 660
    if(hasUvTg_0)
    {
        uint _S306 = 8U * i0_0;

#line 662
        float2 uv0_1 = float2(kernelContext_33->uvs_0[_S306], kernelContext_33->uvs_0[_S306 + 1U]);
        uint _S307 = 8U * i1_0;
        uint _S308 = 8U * i2_0;
        float2 _S309 = float2(kernelContext_33->uvs_0[_S307], kernelContext_33->uvs_0[_S307 + 1U]) - uv0_1;

#line 665
        float2 _S310 = float2(b1_1) ;

#line 665
        float2 _S311 = float2(kernelContext_33->uvs_0[_S308], kernelContext_33->uvs_0[_S308 + 1U]) - uv0_1;

#line 665
        float2 _S312 = float2(b2_1) ;

#line 665
        float2 uv_1 = uv0_1 + _S310 * _S309 + _S312 * _S311;


        float _S313 = _S309.x;

#line 668
        float _S314 = _S311.y;

#line 668
        float _S315 = _S313 * _S314;

#line 668
        float _S316 = _S309.y;

#line 668
        float _S317 = _S311.x;

#line 668
        float uvPerWorld_0 = sqrt(abs(_S315 - _S316 * _S317) / max(length(_S284), 9.99999968265522539e-21f));

#line 668
        float _S318 = pf_0(27U, kernelContext_33);
        float footprint_1 = pathLen_0 * _S318 / max(abs(dot(nOut_1, dir_11)), 0.10000000149011612f) * uvPerWorld_0;
        if(texBase_0 > 0U)
        {

            if((matFlags_0 & 2U) != 0U)
            {
                float2 u10_0 = float2(kernelContext_33->uvs_0[_S306 + 2U], kernelContext_33->uvs_0[_S306 + 3U]);

#line 675
                texRM_0 = u10_0 + _S310 * (float2(kernelContext_33->uvs_0[_S307 + 2U], kernelContext_33->uvs_0[_S307 + 3U]) - u10_0) + _S312 * (float2(kernelContext_33->uvs_0[_S308 + 2U], kernelContext_33->uvs_0[_S308 + 3U]) - u10_0);

#line 673
            }
            else
            {

#line 673
                texRM_0 = uv_1;

#line 673
            }

#line 673
            float3 _S319 = sampleTexture_0(texBase_0 - 1U, texRM_0, footprint_1, kernelContext_33);

#line 673
            albedo_2 = albedo_2 * _S319;

#line 670
        }

#line 682
        if(texMR_0 > 0U)
        {

#line 682
            float3 _S320 = sampleTexture_0(texMR_0 - 1U, uv_1, footprint_1, kernelContext_33);

#line 682
            texRM_0 = _S320.yz;

#line 682
        }
        else
        {

#line 682
            texRM_0 = _S303;

#line 682
        }

        if(texEm_0 > 0U)
        {

#line 684
            float3 _S321 = sampleTexture_0(texEm_0 - 1U, uv_1, footprint_1, kernelContext_33);

#line 684
            texEmission_0 = _S321;

#line 684
        }
        else
        {

#line 684
            texEmission_0 = _S304;

#line 684
        }

        if(texAniso_0 > 0U)
        {

#line 686
            float3 _S322 = sampleTexture_0(texAniso_0 - 1U, uv_1, footprint_1, kernelContext_33);

#line 686
            anisoTexVal_0 = _S322;

#line 686
        }
        else
        {

#line 686
            anisoTexVal_0 = _S305;

#line 686
        }

        if(texCoat_0 > 0U)
        {

#line 688
            float3 _S323 = sampleTexture_0(texCoat_0 - 1U, uv_1, footprint_1, kernelContext_33);

#line 688
            texCoatMul_0 = _S323.x;

#line 688
        }
        else
        {

#line 688
            texCoatMul_0 = 1.0f;

#line 688
        }

        if(texCoatRough_0 > 0U)
        {

#line 690
            float3 _S324 = sampleTexture_0(texCoatRough_0 - 1U, uv_1, footprint_1, kernelContext_33);

#line 690
            texCoatRoughMul_0 = _S324.y;

#line 690
        }
        else
        {

#line 690
            texCoatRoughMul_0 = 1.0f;

#line 690
        }

        if(texSheenCol_0 > 0U)
        {

#line 692
            float3 _S325 = sampleTexture_0(texSheenCol_0 - 1U, uv_1, footprint_1, kernelContext_33);

#line 692
            texSheenColMul_0 = _S325;

#line 692
        }
        else
        {

#line 692
            texSheenColMul_0 = _S304;

#line 692
        }

        if(texSheenRough_0 > 0U)
        {

#line 694
            float3 _S326 = sampleTexture_0(texSheenRough_0 - 1U, uv_1, footprint_1, kernelContext_33);

#line 694
            texSheenRoughMul_0 = _S326.x;

#line 694
        }
        else
        {

#line 694
            texSheenRoughMul_0 = 1.0f;

#line 694
        }

        if(texTrans_0 > 0U)
        {

#line 696
            float3 _S327 = sampleTexture_0(texTrans_0 - 1U, uv_1, footprint_1, kernelContext_33);

#line 696
            texTransMul_0 = _S327.x;

#line 696
        }
        else
        {

#line 696
            texTransMul_0 = 1.0f;

#line 696
        }

        if(texIrid_0 > 0U)
        {

#line 698
            float3 _S328 = sampleTexture_0(texIrid_0 - 1U, uv_1, footprint_1, kernelContext_33);

#line 698
            texIridMul_0 = _S328.x;

#line 698
        }
        else
        {

#line 698
            texIridMul_0 = 1.0f;

#line 698
        }

        if(texIridThick_0 > 0U)
        {

#line 700
            float3 _S329 = sampleTexture_0(texIridThick_0 - 1U, uv_1, footprint_1, kernelContext_33);

#line 700
            texIridThickVal_0 = _S329.y;

#line 700
        }
        else
        {

#line 700
            texIridThickVal_0 = 1.0f;

#line 700
        }

        bool _S330 = texNm_0 > 0U;

#line 702
        if(_S330)
        {

#line 702
            hasUvTg_0 = true;

#line 702
        }
        else
        {

#line 702
            hasUvTg_0 = aniso_0 > 9.9999997473787516e-05f;

#line 702
        }

#line 702
        if(hasUvTg_0)
        {
            float det_0 = _S315 - _S317 * _S316;

#line 704
            float3 _S331 = float3(det_0) ;
            float3 dPdu_0 = (e1_0 * float3(_S314)  - e2_0 * float3(_S316) ) / _S331;
            float3 dPdv_0 = (e2_0 * float3(_S313)  - e1_0 * float3(_S317) ) / _S331;
            float3 tg_0 = dPdu_0 - ns_0 * float3(dot(ns_0, dPdu_0)) ;
            if((abs(det_0)) > 9.99999968265522539e-21f)
            {

#line 708
                hasUvTg_0 = (dot(tg_0, tg_0)) > 9.99999968265522539e-21f;

#line 708
            }
            else
            {

#line 708
                hasUvTg_0 = false;

#line 708
            }

#line 708
            if(hasUvTg_0)
            {
                float3 tg_1 = normalize(tg_0);


                if(_S330)
                {
                    float3 bt_0 = cross(ns_0, tg_1);
                    if((dot(bt_0, dPdv_0)) > 0.0f)
                    {

#line 716
                        n_5 = - bt_0;

#line 716
                    }
                    else
                    {

#line 716
                        n_5 = bt_0;

#line 716
                    }

#line 716
                    float3 _S332 = sampleTexture_0(texNm_0 - 1U, uv_1, footprint_1, kernelContext_33);

                    float3 nt_0 = _S332 * float3(2.0f)  - float3(1.0f) ;
                    uint _S333 = mi_1 + 14U;

#line 719
                    float3 ns_2 = normalize(float3((nt_0.x * kernelContext_33->materials_0[_S333]))  * tg_1 + float3((nt_0.y * kernelContext_33->materials_0[_S333]))  * n_5 + float3(nt_0.z)  * ns_0);
                    if(outside_1)
                    {

#line 720
                        ns_0 = ns_2;

#line 720
                    }
                    else
                    {

#line 720
                        ns_0 = - ns_2;

#line 720
                    }

#line 720
                    n_5 = ns_0;

#line 713
                }

#line 713
                hasUvTg_0 = true;

#line 713
                uvTg_0 = tg_1;

#line 708
            }
            else
            {

#line 708
                hasUvTg_0 = false;

#line 708
                uvTg_0 = _S272;

#line 708
            }

#line 702
        }
        else
        {

#line 702
            hasUvTg_0 = false;

#line 702
            uvTg_0 = _S272;

#line 702
        }

#line 660
    }
    else
    {

#line 660
        texRM_0 = _S303;

#line 660
        texTransMul_0 = 1.0f;

#line 660
        hasUvTg_0 = false;

#line 660
        uvTg_0 = _S272;

#line 660
        anisoTexVal_0 = _S305;

#line 660
        texEmission_0 = _S304;

#line 660
        texCoatMul_0 = 1.0f;

#line 660
        texCoatRoughMul_0 = 1.0f;

#line 660
        texSheenColMul_0 = _S304;

#line 660
        texSheenRoughMul_0 = 1.0f;

#line 660
        texIridMul_0 = 1.0f;

#line 660
        texIridThickVal_0 = 1.0f;

#line 660
    }

#line 726
    float woN_0 = dot(n_5, wo_0);
    if(woN_0 < 0.05000000074505806f)
    {

#line 727
        n_5 = normalize(n_5 + wo_0 * float3((0.05000000074505806f - woN_0)) );

#line 727
    }


    float metallic_1 = clamp(kernelContext_33->materials_0[mi_1 + 6U] * texRM_0.y, 0.0f, 1.0f);
    float rough_1 = clamp(kernelContext_33->materials_0[mi_1 + 7U] * texRM_0.x, 0.0f, 1.0f);
    float transmission_1 = clamp(kernelContext_33->materials_0[mi_1 + 8U] * texTransMul_0, 0.0f, 1.0f);
    float ior_2 = kernelContext_33->materials_0[mi_1 + 9U];
    float dispersion_2 = kernelContext_33->materials_0[mi_1 + 21U];

#line 734
    bool _S334;
    if(dispersion_2 > 0.0f)
    {

#line 735
        _S334 = transmission_1 > 0.0f;

#line 735
    }
    else
    {

#line 735
        _S334 = false;

#line 735
    }

#line 735
    if(_S334)
    {

#line 735
        _S334 = lambdaDisp_0 > 0.0f;

#line 735
    }
    else
    {

#line 735
        _S334 = false;

#line 735
    }

#line 735
    float ior_3;

#line 735
    if(_S334)
    {

#line 735
        ior_3 = dispersiveIorNm_0(ior_2, dispersion_2, lambdaDisp_0);

#line 735
    }
    else
    {

#line 735
        ior_3 = ior_2;

#line 735
    }


    float _S335 = max(rough_1 * rough_1, 0.0010000000474974513f);
    thread float3 T_1;

#line 739
    thread float3 B_1;

#line 739
    float alphaX_1;


    if(aniso_0 > 9.9999997473787516e-05f)
    {
        if(hasUvTg_0)
        {
            float3 tg_2 = uvTg_0 - n_5 * float3(dot(n_5, uvTg_0)) ;
            if((dot(tg_2, tg_2)) > 9.999999960041972e-13f)
            {
                float3 _S336 = normalize(tg_2);

#line 749
                T_1 = _S336;
                B_1 = cross(n_5, _S336);

#line 747
            }
            else
            {

#line 754
                basis_0(n_5, &T_1, &B_1);

#line 747
            }

#line 744
        }
        else
        {

#line 759
            basis_0(n_5, &T_1, &B_1);

#line 744
        }

#line 761
        float cs_0 = cos(anisoRot_0);
        float sn_0 = sin(anisoRot_0);
        float2 _S337 = float2(cs_0, sn_0);

#line 763
        float2 dir2_0;
        if(texAniso_0 > 0U)
        {
            float2 mapDir_0 = anisoTexVal_0.xy * float2(2.0f)  - float2(1.0f) ;
            float mLen_0 = length(mapDir_0);
            if(mLen_0 > 9.9999997473787516e-05f)
            {
                float2 mapDir_1 = mapDir_0 / float2(mLen_0) ;
                float _S338 = mapDir_1.x;

#line 771
                float _S339 = mapDir_1.y;

#line 771
                dir2_0 = float2(cs_0 * _S338 - sn_0 * _S339, sn_0 * _S338 + cs_0 * _S339);

#line 768
            }
            else
            {

#line 768
                dir2_0 = _S337;

#line 768
            }

#line 768
            alphaX_1 = clamp(aniso_0 * anisoTexVal_0.z, 0.0f, 1.0f);

#line 764
        }
        else
        {

#line 764
            dir2_0 = _S337;

#line 764
            alphaX_1 = aniso_0;

#line 764
        }

#line 775
        float3 _S340 = normalize(float3(dir2_0.x)  * T_1 + float3(dir2_0.y)  * B_1);

#line 775
        T_1 = _S340;
        B_1 = cross(n_5, _S340);

#line 776
        alphaX_1 = max(mix(_S335, 1.0f, alphaX_1 * alphaX_1), 0.0010000000474974513f);

#line 742
    }
    else
    {

#line 782
        basis_0(n_5, &T_1, &B_1);

#line 782
        alphaX_1 = _S335;

#line 742
    }

#line 785
    (&hi_0)->hit_1 = hit_2;
    (&hi_0)->p_4 = p_5;
    (&hi_0)->nOut_0 = nOut_1;
    (&hi_0)->ng_3 = ng_4;
    (&hi_0)->n_4 = n_5;
    (&hi_0)->T_0 = T_1;
    (&hi_0)->B_0 = B_1;
    (&hi_0)->albedo_0 = albedo_2;
    (&hi_0)->le_3 = float3(kernelContext_33->materials_0[mi_1 + 3U], kernelContext_33->materials_0[mi_1 + 4U], kernelContext_33->materials_0[mi_1 + 5U]) * texEmission_0;
    (&hi_0)->metallic_0 = metallic_1;
    (&hi_0)->rough_0 = rough_1;
    (&hi_0)->alpha_0 = _S335;
    (&hi_0)->alphaX_0 = alphaX_1;
    (&hi_0)->alphaY_0 = _S335;
    (&hi_0)->transmission_0 = transmission_1;
    (&hi_0)->ior_1 = ior_3;
    (&hi_0)->dispersion_1 = dispersion_2;
    if(outside_1)
    {

#line 802
        texCoatMul_0 = clamp(kernelContext_33->materials_0[mi_1 + 15U] * texCoatMul_0, 0.0f, 1.0f);

#line 802
    }
    else
    {

#line 802
        texCoatMul_0 = 0.0f;

#line 802
    }

#line 802
    (&hi_0)->coat_0 = texCoatMul_0;
    (&hi_0)->coatRough_0 = clamp(kernelContext_33->materials_0[mi_1 + 16U] * texCoatRoughMul_0, 0.0f, 1.0f);
    if(outside_1)
    {

#line 804
        ng_4 = float3(kernelContext_33->materials_0[mi_1 + 18U], kernelContext_33->materials_0[mi_1 + 19U], kernelContext_33->materials_0[mi_1 + 20U]) * texSheenColMul_0;

#line 804
    }
    else
    {

#line 804
        ng_4 = _S272;

#line 804
    }

#line 804
    (&hi_0)->sheenColor_0 = ng_4;
    (&hi_0)->sheenRough_0 = max(kernelContext_33->materials_0[mi_1 + 17U] * texSheenRoughMul_0, 0.070000000298023224f);
    if(outside_1)
    {

#line 806
        texCoatMul_0 = clamp(kernelContext_33->materials_0[mi_1 + 42U] * texIridMul_0, 0.0f, 1.0f);

#line 806
    }
    else
    {

#line 806
        texCoatMul_0 = 0.0f;

#line 806
    }

#line 806
    (&hi_0)->iridescence_0 = texCoatMul_0;
    (&hi_0)->iridescenceIor_0 = max(kernelContext_33->materials_0[mi_1 + 43U], 1.0f);
    (&hi_0)->iridescenceThickness_0 = mix(kernelContext_33->materials_0[mi_1 + 44U], kernelContext_33->materials_0[mi_1 + 45U], texIridThickVal_0);
    (&hi_0)->volAbs_0 = clamp(float3(kernelContext_33->materials_0[mi_1 + 28U], kernelContext_33->materials_0[mi_1 + 29U], kernelContext_33->materials_0[mi_1 + 30U]), _S272, _S304);
    (&hi_0)->volDensity_0 = max(kernelContext_33->materials_0[mi_1 + 31U], 0.0f);
    (&hi_0)->outside_0 = outside_1;
    (&hi_0)->matIdx_0 = matIdx_1;
    return hi_0;
}


#line 275 "shaders/include/pt_core.slang"
float fresnelDielectric_0(float cosi_0, float eta_0)
{
    float s2_1 = (1.0f - cosi_0 * cosi_0) / (eta_0 * eta_0);
    if(s2_1 >= 1.0f)
    {

#line 279
        return 1.0f;
    }

#line 280
    float cost_0 = sqrt(1.0f - s2_1);
    float _S341 = eta_0 * cost_0;

#line 281
    float rs_0 = (cosi_0 - _S341) / (cosi_0 + _S341);
    float _S342 = eta_0 * cosi_0;

#line 282
    float rp_0 = (_S342 - cost_0) / (_S342 + cost_0);
    return 0.5f * (rs_0 * rs_0 + rp_0 * rp_0);
}


#line 330
float albedoAt_0(uint i_4, KernelContext_0 thread* kernelContext_34)
{

#line 330
    return (as_type<float>((kernelContext_34->lights_0[kernelContext_34->params_0[int(5)] * 20U + i_4])));
}


#line 531
float ggxAlbedo_0(float cosO_0, float alpha_1, KernelContext_0 thread* kernelContext_35)
{
    float x_4 = saturate(cosO_0) * 31.0f;
    float y_1 = saturate(sqrt(alpha_1)) * 31.0f;
    uint _S343 = min(uint(x_4), 30U);
    uint _S344 = min(uint(y_1), 30U);
    float fx_0 = x_4 - float(_S343);
    float fy_0 = y_1 - float(_S344);
    uint _S345 = _S344 * 32U + _S343;

#line 539
    float _S346 = albedoAt_0(_S345, kernelContext_35);

#line 539
    float _S347 = albedoAt_0(_S345 + 1U, kernelContext_35);

#line 539
    float a_3 = mix(_S346, _S347, fx_0);
    uint _S348 = (_S344 + 1U) * 32U + _S343;

#line 540
    float _S349 = albedoAt_0(_S348, kernelContext_35);

#line 540
    float _S350 = albedoAt_0(_S348 + 1U, kernelContext_35);
    return mix(a_3, mix(_S349, _S350, fx_0), fy_0);
}


#line 558
float dielectricAlbedo_0(float cosO_1, float rough_2, float ior_4, bool outside_2, KernelContext_0 thread* kernelContext_36)
{
    float x_5 = saturate(cosO_1) * 15.0f;
    float y_2 = saturate(rough_2) * 15.0f;
    float z_0 = clamp((ior_4 - 1.0f) * 4.0f, 0.0f, 7.999000072479248f);
    uint _S351 = min(uint(x_5), 14U);
    uint _S352 = min(uint(y_2), 14U);
    uint z0_0 = uint(z_0);
    float _S353 = x_5 - float(_S351);
    float _S354 = y_2 - float(_S352);
    float fz_0 = z_0 - float(z0_0);

#line 568
    uint k_0;
    if(outside_2)
    {

#line 569
        k_0 = 0U;

#line 569
    }
    else
    {

#line 569
        k_0 = 9U;

#line 569
    }

#line 569
    uint _S355 = k_0 * 16U * 16U;
    thread array<float, int(2)> c_3;

#line 570
    k_0 = 0U;
    for(;;)
    {

#line 571
        if(k_0 < 2U)
        {
        }
        else
        {

#line 571
            break;
        }

        uint _S356 = 1280U + (_S355 + ((z0_0 + k_0) * 16U + _S352) * 16U + _S351);

#line 574
        float _S357 = albedoAt_0(_S356, kernelContext_36);

#line 574
        float _S358 = albedoAt_0(_S356 + 1U, kernelContext_36);

#line 574
        float a_4 = mix(_S357, _S358, _S353);
        uint _S359 = _S356 + 16U;

#line 575
        float _S360 = albedoAt_0(_S359, kernelContext_36);

#line 575
        float _S361 = albedoAt_0(_S359 + 1U, kernelContext_36);
        c_3[k_0] = mix(a_4, mix(_S360, _S361, _S353), _S354);

#line 571
        k_0 = k_0 + 1U;

#line 571
    }

#line 578
    return mix(c_3[int(0)], c_3[int(1)], fz_0);
}


float sheenAlbedo_0(float cosO_2, float r_3, KernelContext_0 thread* kernelContext_37)
{
    float x_6 = saturate(cosO_2) * 15.0f;
    float y_3 = saturate(r_3) * 15.0f;
    uint _S362 = min(uint(x_6), 14U);
    uint _S363 = min(uint(y_3), 14U);
    float fx_1 = x_6 - float(_S362);
    float fy_1 = y_3 - float(_S363);
    uint _S364 = 1024U + _S363 * 16U + _S362;

#line 590
    float _S365 = albedoAt_0(_S364, kernelContext_37);

#line 590
    float _S366 = albedoAt_0(_S364 + 1U, kernelContext_37);

#line 590
    float a_5 = mix(_S365, _S366, fx_1);
    uint _S367 = 1024U + (_S363 + 1U) * 16U + _S362;

#line 591
    float _S368 = albedoAt_0(_S367, kernelContext_37);

#line 591
    float _S369 = albedoAt_0(_S367 + 1U, kernelContext_37);
    return mix(a_5, mix(_S368, _S369, fx_1), fy_1);
}


#line 97 "shaders/include/spectral.slang"
void fresnelAmplitudesDielectric_0(float cos1_0, float n1_1, float n2_1, float thread* rs_1, float thread* rp_1, float thread* cos2_0)
{
    float eta_1 = n1_1 / max(n2_1, 9.9999997473787516e-05f);
    float sin2Sq_0 = eta_1 * eta_1 * max(0.0f, 1.0f - cos1_0 * cos1_0);
    if(sin2Sq_0 >= 1.0f)
    {

        *rs_1 = 1.0f;
        *rp_1 = 1.0f;
        *cos2_0 = 0.0f;
        return;
    }
    float _S370 = sqrt(1.0f - sin2Sq_0);

#line 109
    *cos2_0 = _S370;
    float _S371 = n1_1 * cos1_0;

#line 110
    float _S372 = n2_1 * _S370;

#line 110
    *rs_1 = (_S371 - _S372) / max(_S371 + _S372, 9.99999997475242708e-07f);
    float _S373 = n2_1 * cos1_0;

#line 111
    *rp_1 = (_S373 - n1_1 * *cos2_0) / max(_S373 + n1_1 * *cos2_0, 9.99999997475242708e-07f);
    return;
}


float airyReflectancePol_0(float r12_0, float r23_0, float cosDelta_0)
{
    float r12Sq_0 = r12_0 * r12_0;
    float r23Sq_0 = r23_0 * r23_0;
    float cross2_0 = 2.0f * r12_0 * r23_0 * cosDelta_0;


    return saturate((r12Sq_0 + r23Sq_0 + cross2_0) / max(1.0f + r12Sq_0 * r23Sq_0 + cross2_0, 9.99999997475242708e-07f));
}




float evalThinFilmAirySingle_0(float cosI_0, float iorFilm_0, float thicknessNm_0, float iorBase_0, float metallic_2, float baseF0Lam_0, float lamNm_1)
{

#line 139
    if(thicknessNm_0 <= 0.0010000000474974513f)
    {

#line 140
        return mix(fresnelDielectric_0(cosI_0, iorBase_0), baseF0Lam_0, metallic_2);
    }
    thread float r12s_0;

#line 142
    thread float r12p_0;

#line 142
    thread float cos2_1;
    fresnelAmplitudesDielectric_0(cosI_0, 1.0f, iorFilm_0, &r12s_0, &r12p_0, &cos2_1);

#line 148
    float cosDelta_1 = cos(6.2831854820251465f * (2.0f * iorFilm_0 * thicknessNm_0 * cos2_1) / max(lamNm_1, 100.0f));


    thread float r23sD_0;

#line 151
    thread float r23pD_0;

#line 151
    thread float cos3_0;
    fresnelAmplitudesDielectric_0(cos2_1, iorFilm_0, iorBase_0, &r23sD_0, &r23pD_0, &cos3_0);
    float rDiel_0 = 0.5f * (airyReflectancePol_0(r12s_0, r23sD_0, cosDelta_1) + airyReflectancePol_0(r12p_0, r23pD_0, cosDelta_1));

    if(metallic_2 <= 9.9999997473787516e-05f)
    {

#line 156
        return rDiel_0;
    }


    float r23Metal_0 = - sqrt(saturate(baseF0Lam_0 + (1.0f - baseF0Lam_0) * pow(1.0f - saturate(cos2_1), 5.0f)));

    return mix(rDiel_0, 0.5f * (airyReflectancePol_0(r12s_0, r23Metal_0, cosDelta_1) + airyReflectancePol_0(r12p_0, r23Metal_0, cosDelta_1)), metallic_2);
}




float3 evalThinFilmFresnelRgb_0(float cosI_1, float iorFilm_1, float thicknessNm_1, float iorBase_1, float metallic_3, float3 albedo_3)
{

#line 177
    float3 _S374 = float3(0.0f) ;

#line 177
    uint k_1 = 0U;

#line 177
    float3 acc_2 = _S374;


    for(;;)
    {

#line 180
        if(k_1 < 8U)
        {
        }
        else
        {

#line 180
            break;
        }
        float lam_4 = 380.0f + (float(k_1) + 0.5f) * 42.5f;

#line 182
        float baseF0_0;
        if(metallic_3 > 9.9999997473787516e-05f)
        {

#line 183
            baseF0_0 = spectralUpsample_0(albedo_3, lam_4);

#line 183
        }
        else
        {

#line 183
            baseF0_0 = 0.039999999105930328f;

#line 183
        }

        float3 acc_3 = acc_2 + float3(evalThinFilmAirySingle_0(cosI_1, iorFilm_1, thicknessNm_1, iorBase_1, metallic_3, baseF0_0, lam_4))  * spectralCmfRgb_0(lam_4);

#line 180
        k_1 = k_1 + 1U;

#line 180
        acc_2 = acc_3;

#line 180
    }

#line 187
    return saturate(acc_2 * float3(0.125f) );
}


#line 498 "shaders/include/pt_core.slang"
struct Surface_0
{
    float3 albedo_4;
    float metallic_4;
    float alpha_2;
    float alphaX_2;
    float alphaY_1;
    float transmission_2;
    float ior_5;
    float eta_2;
    float fSel_0;
    float fSelEval_0;
    float tComp_0;
    float coat_1;
    float coatAlpha_0;
    float3 sheenColor_1;
    float sheenAlpha_0;
    float sheenP_0;
    float coatP_0;
    float coatAtten_0;
    float iridescence_1;
    float iridescenceIor_1;
    float iridescenceThickness_1;
};


#line 817 "shaders/include/vcm_core.slang"
Surface_0 vcmMakeSurface_0(const VcmHitInfo_0 thread* hi_1, float3 woW_0, float3 thread* woL_0, KernelContext_0 thread* kernelContext_38)
{
    *woL_0 = float3(dot(woW_0, hi_1->T_0), dot(woW_0, hi_1->B_0), max(dot(woW_0, hi_1->n_4), 9.9999997473787516e-05f));
    thread Surface_0 s_3;

#line 820
    float3 _S375 = hi_1->albedo_0;
    (&s_3)->albedo_4 = hi_1->albedo_0;

#line 821
    float _S376 = hi_1->metallic_0;
    (&s_3)->metallic_4 = hi_1->metallic_0;
    (&s_3)->alpha_2 = hi_1->alpha_0;

#line 823
    float _S377 = hi_1->alphaX_0;
    (&s_3)->alphaX_2 = hi_1->alphaX_0;

#line 824
    float _S378 = hi_1->alphaY_0;
    (&s_3)->alphaY_1 = hi_1->alphaY_0;

#line 825
    float _S379 = hi_1->transmission_0;
    (&s_3)->transmission_2 = hi_1->transmission_0;

#line 826
    float _S380 = hi_1->ior_1;
    (&s_3)->ior_5 = hi_1->ior_1;

#line 827
    bool _S381 = hi_1->outside_0;

#line 827
    float _S382;
    if(hi_1->outside_0)
    {

#line 828
        _S382 = _S380;

#line 828
    }
    else
    {

#line 828
        _S382 = 1.0f / _S380;

#line 828
    }

#line 828
    (&s_3)->eta_2 = _S382;
    (&s_3)->fSel_0 = fresnelDielectric_0((*woL_0).z, _S380);
    float alphaEff_0 = sqrt(0.5f * (_S377 * _S377 + _S378 * _S378));

#line 830
    bool _S383;
    if(kernelContext_38->params_0[int(29)] != 0U)
    {

#line 831
        _S383 = _S379 < 1.0f;

#line 831
    }
    else
    {

#line 831
        _S383 = false;

#line 831
    }
    if(_S383)
    {

#line 832
        float _S384 = ggxAlbedo_0((*woL_0).z, alphaEff_0, kernelContext_38);

#line 832
        _S382 = (&s_3)->fSel_0 * _S384;

#line 832
    }
    else
    {

#line 832
        _S382 = (&s_3)->fSel_0;

#line 832
    }

#line 831
    (&s_3)->fSelEval_0 = _S382;


    (&s_3)->tComp_0 = 1.0f;
    if(kernelContext_38->params_0[int(29)] != 0U)
    {

#line 835
        _S383 = _S379 > 0.0f;

#line 835
    }
    else
    {

#line 835
        _S383 = false;

#line 835
    }

#line 835
    if(_S383)
    {

#line 835
        _S383 = (hi_1->rough_0) > 0.0f;

#line 835
    }
    else
    {

#line 835
        _S383 = false;

#line 835
    }

#line 835
    if(_S383)
    {

#line 835
        float _S385 = dielectricAlbedo_0((*woL_0).z, hi_1->rough_0, _S380, _S381, kernelContext_38);
        (&s_3)->tComp_0 = 1.0f / max(_S385, 0.10000000149011612f);

#line 835
    }

    (&s_3)->coat_1 = hi_1->coat_0;
    (&s_3)->coatAlpha_0 = max(hi_1->coatRough_0 * hi_1->coatRough_0, 0.0010000000474974513f);

    (&s_3)->coatP_0 = hi_1->coat_0 * fresnelDielectric_0((*woL_0).z, 1.5f);
    if(kernelContext_38->params_0[int(29)] != 0U)
    {

#line 841
        _S383 = ((&s_3)->coat_1) > 0.0f;

#line 841
    }
    else
    {

#line 841
        _S383 = false;

#line 841
    }
    if(_S383)
    {

#line 842
        float _S386 = ggxAlbedo_0((*woL_0).z, (&s_3)->coatAlpha_0, kernelContext_38);

#line 842
        _S382 = (&s_3)->coatP_0 * _S386;

#line 842
    }
    else
    {

#line 842
        _S382 = (&s_3)->coatP_0;

#line 842
    }

#line 841
    (&s_3)->coatAtten_0 = _S382;


    (&s_3)->sheenColor_1 = hi_1->sheenColor_0;
    float _S387 = max(hi_1->sheenColor_0.x, max(hi_1->sheenColor_0.y, hi_1->sheenColor_0.z));

#line 845
    float _S388 = hi_1->sheenRough_0;
    (&s_3)->sheenAlpha_0 = hi_1->sheenRough_0 * hi_1->sheenRough_0;
    if(_S387 > 0.0f)
    {

#line 847
        float _S389 = sheenAlbedo_0((*woL_0).z, _S388, kernelContext_38);

#line 847
        _S382 = _S387 * _S389;

#line 847
    }
    else
    {

#line 847
        _S382 = 0.0f;

#line 847
    }

#line 847
    (&s_3)->sheenP_0 = _S382;
    (&s_3)->iridescence_1 = hi_1->iridescence_0;
    (&s_3)->iridescenceIor_1 = hi_1->iridescenceIor_0;
    (&s_3)->iridescenceThickness_1 = hi_1->iridescenceThickness_0;
    if((hi_1->iridescence_0) > 0.0f)
    {

#line 851
        _S383 = _S376 < 1.0f;

#line 851
    }
    else
    {

#line 851
        _S383 = false;

#line 851
    }

#line 851
    if(_S383)
    {

#line 851
        _S383 = _S379 < 1.0f;

#line 851
    }
    else
    {

#line 851
        _S383 = false;

#line 851
    }

#line 851
    if(_S383)
    {
        float3 fIridV_0 = evalThinFilmFresnelRgb_0((*woL_0).z, (&s_3)->iridescenceIor_1, (&s_3)->iridescenceThickness_1, _S380, 0.0f, _S375);

        (&s_3)->fSel_0 = mix((&s_3)->fSel_0, clamp(max(fIridV_0.x, max(fIridV_0.y, fIridV_0.z)), 0.019999999552965164f, 0.99000000953674316f), (&s_3)->iridescence_1);
        if(kernelContext_38->params_0[int(29)] != 0U)
        {

#line 856
            float _S390 = ggxAlbedo_0((*woL_0).z, alphaEff_0, kernelContext_38);

#line 856
            _S382 = (&s_3)->fSel_0 * _S390;

#line 856
        }
        else
        {

#line 856
            _S382 = (&s_3)->fSel_0;

#line 856
        }

#line 856
        (&s_3)->fSelEval_0 = _S382;

#line 851
    }

#line 858
    return s_3;
}


#line 912
bool vcmIsPureSpecular_0(const Surface_0 thread* s_4)
{
    bool sharpBase_0 = (max(s_4->alphaX_2, s_4->alphaY_1)) < 0.0099999997764825821f;

#line 914
    bool sharpCoat_0;
    if((s_4->coat_1) <= 0.0f)
    {

#line 915
        sharpCoat_0 = true;

#line 915
    }
    else
    {

#line 915
        sharpCoat_0 = (s_4->coatAlpha_0) < 0.0099999997764825821f;

#line 915
    }

#line 915
    bool noDiffuse_0;
    if((s_4->metallic_4) >= 0.99900001287460327f)
    {

#line 916
        noDiffuse_0 = true;

#line 916
    }
    else
    {

#line 916
        noDiffuse_0 = (s_4->transmission_2) >= 0.99900001287460327f;

#line 916
    }
    bool noSheen_0 = (s_4->sheenP_0) <= 9.9999997473787516e-05f;
    if(sharpBase_0)
    {
    }
    else
    {

#line 918
        sharpCoat_0 = false;

#line 918
    }

#line 918
    if(sharpCoat_0)
    {

#line 918
        sharpCoat_0 = noDiffuse_0;

#line 918
    }
    else
    {

#line 918
        sharpCoat_0 = false;

#line 918
    }

#line 918
    if(sharpCoat_0)
    {

#line 918
        sharpCoat_0 = noSheen_0;

#line 918
    }
    else
    {

#line 918
        sharpCoat_0 = false;

#line 918
    }

#line 918
    return sharpCoat_0;
}


#line 79 "shaders/include/pt_core.slang"
constant bool fc_layeredBsdfCompiled_0 [[function_constant(5)]];
constant bool layeredBsdfCompiled_0 = is_function_constant_defined(fc_layeredBsdfCompiled_0) ? fc_layeredBsdfCompiled_0 : true;

#line 259
float DAniso_0(float3 h_6, float ax_0, float ay_0)
{
    float hx_0 = h_6.x / ax_0;
    float hy_0 = h_6.y / ay_0;
    float _S391 = h_6.z;

#line 263
    float d_3 = hx_0 * hx_0 + hy_0 * hy_0 + _S391 * _S391;
    return 1.0f / (3.1415927410125732f * ax_0 * ay_0 * d_3 * d_3);
}


#line 246
float G1Aniso_0(float3 v_6, float ax_1, float ay_1)
{
    float _S392 = max(abs(v_6.z), 9.9999997473787516e-06f);
    float _S393 = v_6.x;

#line 249
    float _S394 = v_6.y;

#line 249
    return 2.0f * _S392 / (_S392 + sqrt(ax_1 * ax_1 * _S393 * _S393 + ay_1 * ay_1 * _S394 * _S394 + _S392 * _S392));
}

float D_0(float hz_0, float alpha_3)
{
    float a2_0 = alpha_3 * alpha_3;
    float d_4 = hz_0 * hz_0 * (a2_0 - 1.0f) + 1.0f;
    return a2_0 / (3.1415927410125732f * d_4 * d_4);
}


#line 239
float G1_0(float cosT_8, float alpha_4)
{
    float c2_1 = cosT_8 * cosT_8;

    return 2.0f / (1.0f + sqrt(1.0f + alpha_4 * alpha_4 * ((1.0f - c2_1) / max(c2_1, 9.99999993922529029e-09f))));
}


#line 78
constant bool fc_transmissionCompiled_0 [[function_constant(4)]];
constant bool transmissionCompiled_0 = is_function_constant_defined(fc_transmissionCompiled_0) ? fc_transmissionCompiled_0 : true;

#line 267
float3 schlick_0(float3 f0_0, float c_4)
{
    float m_0 = 1.0f - saturate(c_4);
    float m2_0 = m_0 * m_0;
    return f0_0 + (float3(1.0f)  - f0_0) * float3((m2_0 * m2_0 * m_0)) ;
}


#line 548
float3 multiscatterFactor_0(const Surface_0 thread* s_5, float cosO_3, KernelContext_0 thread* kernelContext_39)
{
    if(kernelContext_39->params_0[int(29)] == 0U)
    {

#line 551
        return float3(1.0f) ;
    }

#line 551
    float3 _S395 = s_5->albedo_4;

#line 551
    float _S396 = ggxAlbedo_0(cosO_3, sqrt(0.5f * (s_5->alphaX_2 * s_5->alphaX_2 + s_5->alphaY_1 * s_5->alphaY_1)), kernelContext_39);

    return float3(1.0f)  + _S395 * float3((1.0f / max(_S396, 0.05000000074505806f) - 1.0f)) ;
}


#line 597
float sheenCore_0(float woz_0, float wiz_0, float hz_1, float alpha_5)
{



    return (2.0f + 1.0f / alpha_5) * pow(sqrt(max(1.0f - hz_1 * hz_1, 0.0f)), 1.0f / alpha_5) / 6.2831854820251465f * (1.0f / (4.0f * (wiz_0 + woz_0 - wiz_0 * woz_0))) * wiz_0;
}


#line 523
struct Lobes_0
{
    float3 diffuse_0;
    float3 specular_0;
};


#line 607
Lobes_0 evalLobes_0(const Surface_0 thread* s_6, float3 woL_1, float3 wiL_0, KernelContext_0 thread* kernelContext_40)
{
    float3 hh_0 = normalize(woL_1 + wiL_0);
    float _S397 = max(dot(woL_1, hh_0), 0.0f);

#line 610
    float core_0;


    if(layeredBsdfCompiled_0)
    {

#line 613
        core_0 = DAniso_0(hh_0, s_6->alphaX_2, s_6->alphaY_1) * G1Aniso_0(woL_1, s_6->alphaX_2, s_6->alphaY_1) * G1Aniso_0(wiL_0, s_6->alphaX_2, s_6->alphaY_1) / (4.0f * woL_1.z);

#line 613
    }
    else
    {

#line 614
        float _S398 = woL_1.z;

#line 614
        core_0 = D_0(hh_0.z, s_6->alpha_2) * G1_0(_S398, s_6->alpha_2) * G1_0(wiL_0.z, s_6->alpha_2) / (4.0f * _S398);

#line 613
    }

#line 613
    float t_3;

    if(transmissionCompiled_0)
    {

#line 615
        t_3 = s_6->transmission_2;

#line 615
    }
    else
    {

#line 615
        t_3 = 0.0f;

#line 615
    }

#line 615
    float3 _S399 = s_6->albedo_4;
    float3 fMetal_0 = schlick_0(s_6->albedo_4, _S397);

#line 616
    float _S400 = s_6->ior_5;
    float3 fDielOpaque_0 = float3(fresnelDielectric_0(_S397, s_6->ior_5)) ;

#line 617
    float3 fDielTrans_0;
    if(transmissionCompiled_0)
    {

#line 618
        fDielTrans_0 = float3(fresnelDielectric_0(_S397, s_6->eta_2)) ;

#line 618
    }
    else
    {

#line 618
        fDielTrans_0 = fDielOpaque_0;

#line 618
    }

#line 618
    bool _S401;
    if(layeredBsdfCompiled_0)
    {

#line 619
        _S401 = (s_6->iridescence_1) > 0.0f;

#line 619
    }
    else
    {

#line 619
        _S401 = false;

#line 619
    }

#line 619
    float3 fMetal_1;

#line 619
    float3 fDielOpaque_1;

#line 619
    if(_S401)
    {
        float3 fIrid_0 = evalThinFilmFresnelRgb_0(_S397, s_6->iridescenceIor_1, s_6->iridescenceThickness_1, _S400, s_6->metallic_4, _S399);
        float3 _S402 = float3(s_6->iridescence_1) ;
        float3 _S403 = mix(fDielOpaque_0, fIrid_0, _S402);
        float3 _S404 = mix(fDielTrans_0, fIrid_0, _S402);

#line 624
        fMetal_1 = mix(fMetal_0, fIrid_0, _S402);

#line 624
        fDielTrans_0 = _S404;

#line 624
        fDielOpaque_1 = _S403;

#line 619
    }
    else
    {

#line 619
        fMetal_1 = fMetal_0;

#line 619
        fDielOpaque_1 = fDielOpaque_0;

#line 619
    }

#line 626
    thread Lobes_0 l_1;

#line 626
    float _S405 = s_6->metallic_4;
    float3 _S406 = float3(s_6->metallic_4)  * fMetal_1;

#line 627
    float _S407 = woL_1.z;

#line 627
    float3 _S408 = multiscatterFactor_0(s_6, _S407, kernelContext_40);
    float _S409 = 1.0f - _S405;

#line 628
    float _S410 = 1.0f - t_3;

#line 627
    (&l_1)->specular_0 = _S406 * _S408 * float3(core_0)  + float3(_S409)  * (float3(t_3)  * fDielTrans_0 * float3(s_6->tComp_0)  + float3(_S410)  * fDielOpaque_1) * float3(core_0) ;

    float _S411 = wiL_0.z;

#line 629
    (&l_1)->diffuse_0 = float3((_S409 * _S410 * (1.0f - s_6->fSelEval_0)))  * _S399 * float3((_S411 / 3.1415927410125732f)) ;

    if(layeredBsdfCompiled_0)
    {

#line 631
        _S401 = (s_6->sheenP_0) > 0.0f;

#line 631
    }
    else
    {

#line 631
        _S401 = false;

#line 631
    }

#line 631
    if(_S401)
    {

#line 631
        float3 _S412 = float3((1.0f - s_6->sheenP_0)) ;

        (&l_1)->specular_0 = _S412 * (&l_1)->specular_0 + s_6->sheenColor_1 * float3(sheenCore_0(_S407, _S411, hh_0.z, s_6->sheenAlpha_0)) ;
        (&l_1)->diffuse_0 = (&l_1)->diffuse_0 * _S412;

#line 631
    }

#line 636
    if(layeredBsdfCompiled_0)
    {

#line 636
        _S401 = (s_6->coat_1) > 0.0f;

#line 636
    }
    else
    {

#line 636
        _S401 = false;

#line 636
    }

#line 636
    if(_S401)
    {

#line 636
        float3 _S413 = float3((1.0f - s_6->coatAtten_0)) ;



        (&l_1)->specular_0 = _S413 * (&l_1)->specular_0 + float3((s_6->coat_1 * fresnelDielectric_0(_S397, 1.5f) * (D_0(hh_0.z, s_6->coatAlpha_0) * G1_0(_S407, s_6->coatAlpha_0) * G1_0(_S411, s_6->coatAlpha_0) / (4.0f * _S407)))) ;
        (&l_1)->diffuse_0 = (&l_1)->diffuse_0 * _S413;

#line 636
    }

#line 643
    return l_1;
}


#line 679
float3 evalReflective_0(const Surface_0 thread* s_7, float3 woL_2, float3 wiL_1, KernelContext_0 thread* kernelContext_41)
{

#line 679
    Lobes_0 _S414 = evalLobes_0(s_7, woL_2, wiL_1, kernelContext_41);


    return _S414.specular_0 + _S414.diffuse_0;
}


#line 741
float reflectivePdf_0(const Surface_0 thread* s_8, float3 woL_3, float3 wiL_2)
{
    float3 hh_1 = normalize(woL_3 + wiL_2);
    float _S415 = max(dot(woL_3, hh_1), 0.0f);

#line 744
    float spec_0;

    if(layeredBsdfCompiled_0)
    {

#line 746
        spec_0 = G1Aniso_0(woL_3, s_8->alphaX_2, s_8->alphaY_1) * DAniso_0(hh_1, s_8->alphaX_2, s_8->alphaY_1) / (4.0f * woL_3.z);

#line 746
    }
    else
    {

#line 747
        float _S416 = woL_3.z;

#line 747
        spec_0 = G1_0(_S416, s_8->alpha_2) * D_0(hh_1.z, s_8->alpha_2) / (4.0f * _S416);

#line 746
    }

#line 746
    float t_4;

    if(transmissionCompiled_0)
    {

#line 748
        t_4 = s_8->transmission_2;

#line 748
    }
    else
    {

#line 748
        t_4 = 0.0f;

#line 748
    }

#line 748
    float _S417 = s_8->metallic_4;
    float _S418 = 1.0f - s_8->metallic_4;

#line 749
    float q_4;

#line 749
    if(transmissionCompiled_0)
    {

#line 749
        q_4 = fresnelDielectric_0(_S415, s_8->eta_2);

#line 749
    }
    else
    {

#line 749
        q_4 = 0.0f;

#line 749
    }

#line 749
    float _S419 = 1.0f - t_4;
    float _S420 = wiL_2.z;
    float q_5 = (_S417 + _S418 * (t_4 * q_4 + _S419 * s_8->fSel_0)) * spec_0 + _S418 * _S419 * (1.0f - s_8->fSel_0) * _S420 / 3.1415927410125732f;

#line 751
    bool _S421;
    if(layeredBsdfCompiled_0)
    {

#line 752
        _S421 = (s_8->sheenP_0) > 0.0f;

#line 752
    }
    else
    {

#line 752
        _S421 = false;

#line 752
    }

#line 752
    if(_S421)
    {

#line 752
        q_4 = (1.0f - s_8->sheenP_0) * q_5 + s_8->sheenP_0 * _S420 / 3.1415927410125732f;

#line 752
    }
    else
    {

#line 752
        q_4 = q_5;

#line 752
    }

    if(layeredBsdfCompiled_0)
    {

#line 754
        _S421 = (s_8->coat_1) > 0.0f;

#line 754
    }
    else
    {

#line 754
        _S421 = false;

#line 754
    }

#line 754
    if(_S421)
    {
        float _S422 = woL_3.z;

#line 756
        q_4 = (1.0f - s_8->coatP_0) * q_4 + s_8->coatP_0 * (G1_0(_S422, s_8->coatAlpha_0) * D_0(hh_1.z, s_8->coatAlpha_0) / (4.0f * _S422));

#line 754
    }

#line 759
    return q_4;
}


#line 49 "shaders/include/vcm_core.slang"
uint vcmGuideWriteBase_0(KernelContext_0 thread* kernelContext_42)
{

#line 49
    return ((kernelContext_42->vcmParams_0[int(2)] + 1U) & 1U) * 4112U;
}


#line 71
void vcmRecordGuideFeedback_0(uint guideKey_1, float3 contrib_0, KernelContext_0 thread* kernelContext_43)
{

#line 71
    bool _S423 = vcmGuideEnabled_0(kernelContext_43);

#line 71
    bool _S424;



    if(!_S423)
    {

#line 75
        _S424 = true;

#line 75
    }
    else
    {

#line 75
        _S424 = kernelContext_43->vcmParams_0[int(2)] >= 32U;

#line 75
    }

#line 75
    if(_S424)
    {

#line 76
        return;
    }

#line 77
    uint slot_2 = guideKey_1 >> 16U;
    if(slot_2 >= 14U)
    {

#line 79
        return;
    }

#line 80
    float l_2 = lum_0(contrib_0);
    if(l_2 <= 9.99999997475242708e-07f)
    {

#line 81
        _S424 = true;

#line 81
    }
    else
    {

#line 81
        _S424 = isnan(l_2);

#line 81
    }

#line 81
    if(_S424)
    {

#line 81
        _S424 = true;

#line 81
    }
    else
    {

#line 81
        _S424 = isinf(l_2);

#line 81
    }

#line 81
    if(_S424)
    {

#line 82
        return;
    }

#line 83
    uint bin_1 = guideKey_1 & 255U;
    uint score_0 = clamp(uint(l_2 * 32.0f) + 1U, 1U, 512U);

#line 84
    uint _S425 = vcmGuideWriteBase_0(kernelContext_43);
    uint _S426 = atomic_fetch_add_explicit(((atomic_uint device*)(kernelContext_43->vcmGuideHist_0+(_S425 + slot_2 * 256U + bin_1))), score_0, memory_order_relaxed);
    return;
}


#line 296 "shaders/include/pt_core.slang"
float3 sampleVndfAniso_0(float3 wo_1, float ax_2, float ay_2, float u1_5, float u2_5)
{
    float3 vh_0 = normalize(float3(ax_2 * wo_1.x, ay_2 * wo_1.y, wo_1.z));
    float _S427 = vh_0.x;

#line 299
    float _S428 = vh_0.y;

#line 299
    float lensq_0 = _S427 * _S427 + _S428 * _S428;

#line 299
    float3 t1_1;
    if(lensq_0 > 0.0f)
    {

#line 300
        t1_1 = float3(- _S428, _S427, 0.0f) * float3(rsqrt(lensq_0)) ;

#line 300
    }
    else
    {

#line 300
        t1_1 = float3(1.0f, 0.0f, 0.0f);

#line 300
    }

    float r_4 = sqrt(u1_5);
    float phi_13 = 6.2831854820251465f * u2_5;
    float a_6 = r_4 * cos(phi_13);

    float s_9 = 0.5f * (1.0f + vh_0.z);
    float _S429 = 1.0f - a_6 * a_6;

#line 307
    float b_2 = (1.0f - s_9) * sqrt(_S429) + s_9 * (r_4 * sin(phi_13));
    float3 nh_0 = float3(a_6)  * t1_1 + float3(b_2)  * cross(vh_0, t1_1) + float3(sqrt(max(0.0f, _S429 - b_2 * b_2)))  * vh_0;
    return normalize(float3(ax_2 * nh_0.x, ay_2 * nh_0.y, max(0.0f, nh_0.z)));
}

float3 sampleVndf_0(float3 wo_2, float alpha_6, float u1_6, float u2_6)
{
    return sampleVndfAniso_0(wo_2, alpha_6, alpha_6, u1_6, u2_6);
}


#line 923 "shaders/include/vcm_core.slang"
struct VcmBsdfSample_0
{
    bool ok_0;
    float3 wiWorld_0;
    float3 weight_0;
    float pdfFwd_0;
    float pdfRev_0;
    float cosOut_1;
    bool isDelta_1;
    bool refracted_0;
    uint lobeCls_0;
};

VcmBsdfSample_0 vcmSampleBsdf_0(const VcmHitInfo_0 thread* hi_2, float3 woW_1, bool isLightPath_0, Rng_0 thread* rng_5, KernelContext_0 thread* kernelContext_44)
{
    float3 _S430 = float3(0.0f) ;

#line 938
    thread VcmBsdfSample_0 res_0;

#line 938
    (&res_0)->ok_0 = false;

#line 938
    (&res_0)->wiWorld_0 = _S430;

#line 938
    (&res_0)->weight_0 = _S430;

#line 938
    (&res_0)->pdfFwd_0 = 0.0f;

#line 938
    (&res_0)->pdfRev_0 = 0.0f;

#line 938
    (&res_0)->cosOut_1 = 0.0f;

#line 938
    (&res_0)->isDelta_1 = false;

#line 938
    (&res_0)->refracted_0 = false;

#line 938
    (&res_0)->lobeCls_0 = 0U;
    thread float3 woL_4;

#line 939
    Surface_0 _S431 = vcmMakeSurface_0(hi_2, woW_1, &woL_4, kernelContext_44);

    float coatF_0 = fresnelDielectric_0(woL_4.z, 1.5f);
    float coatBaseScale_0 = (1.0f - _S431.coatAtten_0) / max(1.0f - _S431.coatP_0, 9.9999997473787516e-05f);
    float diffMsScale_0 = (1.0f - _S431.fSelEval_0) / max(1.0f - _S431.fSel_0, 9.9999997473787516e-05f);

#line 943
    float uc_0;

    if((_S431.coat_1) > 0.0f)
    {

#line 945
        float _S432 = Rng_next_0(rng_5);

#line 945
        uc_0 = _S432;

#line 945
    }
    else
    {

#line 945
        uc_0 = 1.0f;

#line 945
    }

#line 945
    float us_0;
    if((_S431.sheenP_0) > 0.0f)
    {

#line 946
        float _S433 = Rng_next_0(rng_5);

#line 946
        us_0 = _S433;

#line 946
    }
    else
    {

#line 946
        us_0 = 1.0f;

#line 946
    }
    float lobe_0 = Rng_next_0(rng_5);
    float u1_7 = Rng_next_0(rng_5);
    float u2_7 = Rng_next_0(rng_5);
    float u3_1 = Rng_next_0(rng_5);

#line 950
    float pdfFwd_1;

#line 950
    float3 wiL_3;

#line 950
    float3 w_3;

#line 950
    bool ok_1;

#line 950
    bool refracted_1;

#line 950
    uint lobeCls_1;

#line 958
    if(uc_0 < (_S431.coatP_0))
    {
        float3 h_7 = sampleVndf_0(woL_4, _S431.coatAlpha_0, u1_7, u2_7);
        float woh_0 = dot(woL_4, h_7);
        float3 wiL_4 = float3((2.0f * woh_0))  * h_7 - woL_4;
        float _S434 = wiL_4.z;
        float3 _S435 = float3((fresnelDielectric_0(woh_0, 1.5f) / max(coatF_0, 9.9999997473787516e-06f) * G1_0(max(_S434, 0.0f), _S431.coatAlpha_0))) ;

#line 964
        ok_1 = _S434 > 0.0f;

#line 964
        wiL_3 = wiL_4;

#line 964
        refracted_1 = false;

#line 964
        lobeCls_1 = 1U;

#line 964
        w_3 = _S435;

#line 958
    }
    else
    {

#line 966
        if(us_0 < (_S431.sheenP_0))
        {
            float3 wiL_5 = cosineLocal_0(u1_7, u2_7);

            float _S436 = wiL_5.z;

#line 970
            float3 _S437 = _S431.sheenColor_1 * float3(sheenCore_0(woL_4.z, _S436, normalize(woL_4 + wiL_5).z, _S431.sheenAlpha_0))  * float3(3.1415927410125732f)  / float3(max(_S436 * _S431.sheenP_0, 9.99999997475242708e-07f))  * float3(coatBaseScale_0) ;

#line 970
            ok_1 = true;

#line 970
            wiL_3 = wiL_5;

#line 970
            refracted_1 = false;

#line 970
            lobeCls_1 = 1U;

#line 970
            w_3 = _S437;

#line 966
        }
        else
        {



            if(lobe_0 < (_S431.metallic_4))
            {
                float3 h_8 = sampleVndfAniso_0(woL_4, _S431.alphaX_2, _S431.alphaY_1, u1_7, u2_7);
                float woh_1 = dot(woL_4, h_8);
                float3 wiL_6 = float3((2.0f * woh_1))  * h_8 - woL_4;
                bool _S438 = (wiL_6.z) > 0.0f;
                float3 fM_0 = schlick_0(_S431.albedo_4, woh_1);
                if((_S431.iridescence_1) > 0.0f)
                {

#line 979
                    wiL_3 = mix(fM_0, evalThinFilmFresnelRgb_0(woh_1, _S431.iridescenceIor_1, _S431.iridescenceThickness_1, _S431.ior_5, 1.0f, _S431.albedo_4), float3(_S431.iridescence_1) );

#line 979
                }
                else
                {

#line 979
                    wiL_3 = fM_0;

#line 979
                }

                float _S439 = woL_4.z;

#line 981
                thread Surface_0 _S440 = _S431;

#line 981
                float3 _S441 = multiscatterFactor_0(&_S440, _S439, kernelContext_44);

#line 981
                float3 _S442 = wiL_3 * _S441 * float3(G1Aniso_0(wiL_6, _S431.alphaX_2, _S431.alphaY_1))  * float3(coatBaseScale_0) ;

#line 981
                ok_1 = _S438;

#line 981
                wiL_3 = wiL_6;

#line 981
                refracted_1 = false;

#line 981
                lobeCls_1 = 1U;

#line 981
                w_3 = _S442;

#line 972
            }
            else
            {

#line 983
                if(lobe_0 < (_S431.metallic_4 + (1.0f - _S431.metallic_4) * _S431.transmission_2))
                {
                    float3 h_9 = sampleVndfAniso_0(woL_4, _S431.alphaX_2, _S431.alphaY_1, u1_7, u2_7);
                    float woh_2 = dot(woL_4, h_9);
                    float fDie_0 = fresnelDielectric_0(woh_2, _S431.eta_2);

                    if((_S431.iridescence_1) > 0.0f)
                    {

#line 989
                        wiL_3 = mix(float3(fDie_0) , evalThinFilmFresnelRgb_0(woh_2, _S431.iridescenceIor_1, _S431.iridescenceThickness_1, _S431.ior_5, 0.0f, _S431.albedo_4), float3(_S431.iridescence_1) );

#line 989
                    }
                    else
                    {

#line 989
                        wiL_3 = float3(fDie_0) ;

#line 989
                    }

#line 989
                    float3 w_4;

                    if(u3_1 < fDie_0)
                    {
                        float3 wiL_7 = float3((2.0f * woh_2))  * h_9 - woL_4;

                        float3 _S443 = wiL_3 / float3(max(fDie_0, 9.9999997473787516e-05f))  * float3((G1Aniso_0(wiL_7, _S431.alphaX_2, _S431.alphaY_1) * _S431.tComp_0 * coatBaseScale_0)) ;

#line 995
                        ok_1 = (wiL_7.z) > 0.0f;

#line 995
                        w_3 = wiL_7;

#line 995
                        refracted_1 = false;

#line 995
                        lobeCls_1 = 1U;

#line 995
                        w_4 = _S443;

#line 991
                    }
                    else
                    {

#line 999
                        float r_5 = 1.0f / _S431.eta_2;
                        float _S444 = r_5 * r_5;

#line 1000
                        float k_2 = 1.0f - _S444 * (1.0f - woh_2 * woh_2);
                        float3 wiL_8 = - woL_4 * float3(r_5)  + float3((r_5 * woh_2 - sqrt(max(k_2, 0.0f))))  * h_9;
                        if((wiL_8.z) < 0.0f)
                        {

#line 1002
                            ok_1 = k_2 > 0.0f;

#line 1002
                        }
                        else
                        {

#line 1002
                            ok_1 = false;

#line 1002
                        }

#line 1007
                        if(isLightPath_0)
                        {

#line 1007
                            pdfFwd_1 = 1.0f;

#line 1007
                        }
                        else
                        {

#line 1007
                            pdfFwd_1 = _S444;

#line 1007
                        }
                        float3 _S445 = _S431.albedo_4 * ((float3(1.0f)  - wiL_3) / float3(max(1.0f - fDie_0, 9.9999997473787516e-05f)) ) * float3((G1Aniso_0(wiL_8, _S431.alphaX_2, _S431.alphaY_1) * pdfFwd_1 * _S431.tComp_0 * coatBaseScale_0)) ;

#line 1008
                        w_3 = wiL_8;

#line 1008
                        refracted_1 = true;

#line 1008
                        lobeCls_1 = 2U;

#line 1008
                        w_4 = _S445;

#line 991
                    }

#line 991
                    wiL_3 = w_3;

#line 991
                    w_3 = w_4;

#line 983
                }
                else
                {

#line 1011
                    if(u3_1 < (_S431.fSel_0))
                    {
                        float3 h_10 = sampleVndfAniso_0(woL_4, _S431.alphaX_2, _S431.alphaY_1, u1_7, u2_7);
                        float woh_3 = dot(woL_4, h_10);
                        float3 wiL_9 = float3((2.0f * woh_3))  * h_10 - woL_4;
                        bool _S446 = (wiL_9.z) > 0.0f;
                        float3 fD_0 = float3(fresnelDielectric_0(woh_3, _S431.ior_5)) ;
                        if((_S431.iridescence_1) > 0.0f)
                        {

#line 1018
                            wiL_3 = mix(fD_0, evalThinFilmFresnelRgb_0(woh_3, _S431.iridescenceIor_1, _S431.iridescenceThickness_1, _S431.ior_5, 0.0f, _S431.albedo_4), float3(_S431.iridescence_1) );

#line 1018
                        }
                        else
                        {

#line 1018
                            wiL_3 = fD_0;

#line 1018
                        }

                        float3 _S447 = wiL_3 / float3(max(_S431.fSel_0, 9.9999997473787516e-06f))  * float3((G1Aniso_0(wiL_9, _S431.alphaX_2, _S431.alphaY_1) * coatBaseScale_0)) ;

#line 1020
                        ok_1 = _S446;

#line 1020
                        wiL_3 = wiL_9;

#line 1020
                        lobeCls_1 = 1U;

#line 1020
                        w_3 = _S447;

#line 1011
                    }
                    else
                    {

#line 1024
                        float3 _S448 = cosineLocal_0(u1_7, u2_7);
                        float3 _S449 = _S431.albedo_4 * float3((diffMsScale_0 * coatBaseScale_0)) ;

#line 1025
                        ok_1 = true;

#line 1025
                        wiL_3 = _S448;

#line 1025
                        lobeCls_1 = 0U;

#line 1025
                        w_3 = _S449;

#line 1011
                    }

#line 1011
                    refracted_1 = false;

#line 983
                }

#line 972
            }

#line 966
        }

#line 958
    }

#line 1029
    if(!ok_1)
    {

#line 1030
        return res_0;
    }
    float _S450 = wiL_3.z;

#line 1032
    float3 _S451 = hi_2->n_4;

#line 1032
    float3 wiWorld_1 = normalize(float3(wiL_3.x)  * hi_2->T_0 + float3(wiL_3.y)  * hi_2->B_0 + float3(_S450)  * hi_2->n_4);

#line 1032
    float3 _S452 = hi_2->ng_3;
    float side_0 = dot(wiWorld_1, hi_2->ng_3);
    if(refracted_1)
    {

#line 1034
        ok_1 = side_0 >= 0.0f;

#line 1034
    }
    else
    {

#line 1034
        ok_1 = side_0 <= 0.0f;

#line 1034
    }

#line 1034
    if(ok_1)
    {

#line 1035
        return res_0;
    }

#line 1035
    thread Surface_0 _S453 = _S431;

#line 1035
    bool _S454 = vcmIsPureSpecular_0(&_S453);

#line 1035
    bool isDelta_2;


    if(refracted_1)
    {

#line 1038
        isDelta_2 = true;

#line 1038
    }
    else
    {

#line 1038
        isDelta_2 = _S454;

#line 1038
    }
    float _S455 = max(abs(_S450), 9.9999997473787516e-05f);

#line 1039
    float pdfRev_1;



    if(!isDelta_2)
    {

#line 1043
        thread Surface_0 _S456 = _S431;

#line 1043
        float _S457 = reflectivePdf_0(&_S456, woL_4, wiL_3);

        float _S458 = max(_S457, 9.99999997475242708e-07f);
        thread float3 revWoL_0;

#line 1046
        Surface_0 _S459 = vcmMakeSurface_0(hi_2, wiWorld_1, &revWoL_0, kernelContext_44);

#line 1046
        thread Surface_0 _S460 = _S459;

#line 1046
        float _S461 = reflectivePdf_0(&_S460, revWoL_0, woL_4);

        float _S462 = max(_S461, 9.99999997475242708e-07f);

        if(isLightPath_0)
        {

#line 1050
            thread Surface_0 _S463 = _S459;

#line 1050
            float3 _S464 = evalReflective_0(&_S463, revWoL_0, woL_4, kernelContext_44);

#line 1050
            w_3 = _S464 / float3(_S458)  * float3((abs(side_0) / max(abs(dot(woW_1, _S452)), 9.9999997473787516e-05f))) ;

#line 1050
        }

#line 1050
        pdfFwd_1 = _S458;

#line 1050
        pdfRev_1 = _S462;

#line 1043
    }
    else
    {

#line 1060
        if(isLightPath_0)
        {

#line 1060
            w_3 = w_3 * float3(clamp(abs(dot(woW_1, _S451)) * abs(side_0) / max(abs(dot(woW_1, _S452)) * abs(dot(wiWorld_1, _S451)), 9.9999997473787516e-05f), 0.0f, 4.0f)) ;

#line 1060
        }

#line 1060
        pdfFwd_1 = 1.0f;

#line 1060
        pdfRev_1 = 1.0f;

#line 1043
    }

#line 1069
    (&res_0)->ok_0 = true;
    (&res_0)->wiWorld_0 = wiWorld_1;
    (&res_0)->weight_0 = w_3;
    (&res_0)->pdfFwd_0 = pdfFwd_1;
    (&res_0)->pdfRev_0 = pdfRev_1;
    (&res_0)->cosOut_1 = _S455;
    (&res_0)->isDelta_1 = isDelta_2;
    (&res_0)->refracted_0 = refracted_1;
    (&res_0)->lobeCls_0 = lobeCls_1;
    return res_0;
}


#line 1091
float3 vcmBeerLambertSigmaA_0(float3 volAbs_1, float volDensity_1)
{
    return - log(max(volAbs_1, float3(0.0020000000949949026f) )) * float3(volDensity_1) ;
}


#line 367
uint vcmOctEncode_0(float3 n_6)
{
    float _S465 = n_6.z;
    float2 p_6 = n_6.xy * float2((1.0f / max(abs(n_6.x) + abs(n_6.y) + abs(_S465), 9.99999993922529029e-09f))) ;

#line 370
    float2 p_7;
    if(_S465 < 0.0f)
    {

#line 371
        float _S466;

        if((p_6.x) >= 0.0f)
        {

#line 373
            _S466 = 1.0f;

#line 373
        }
        else
        {

#line 373
            _S466 = -1.0f;

#line 373
        }

#line 373
        float _S467;

#line 373
        if((p_6.y) >= 0.0f)
        {

#line 373
            _S467 = 1.0f;

#line 373
        }
        else
        {

#line 373
            _S467 = -1.0f;

#line 373
        }

#line 373
        p_7 = (float2(1.0f)  - abs(p_6.yx)) * float2(_S466, _S467);

#line 371
    }
    else
    {

#line 371
        p_7 = p_6;

#line 371
    }

#line 378
    return (uint(clamp(int(round(p_7.x * 32767.0f)), int(-32767), int(32767))) & 65535U) | ((uint(clamp(int(round(p_7.y * 32767.0f)), int(-32767), int(32767))) & 65535U) << 16U);
}


#line 395
uint vcmPackHalf2_0(float a_7, float b_3)
{
    return ((uint(as_type<ushort>((half)((a_7))))) & 65535U) | (((uint(as_type<ushort>((half)((b_3))))) & 65535U) << 16U);
}


#line 414
struct VcmLightVertex_0
{
    float3 pos_1;
    uint pathLen_1;
    uint flags_0;
    uint matIdx_2;
    float4 thr_1;
    float dVCM_1;
    float dVC_1;
    float dVM_1;
    float lambdaHero_0;
    float3 wo_3;
    float3 ns_3;
    float3 ng_5;
    float3 albedo_5;
    float rough_3;
    float metallic_5;
    float ior_6;
    float coat_2;
    float coatRough_1;
    uint guideKey_2;
};

void vcmStoreLightVertex_0(uint idx_1, const VcmLightVertex_0 thread* v_7, KernelContext_0 thread* kernelContext_45)
{
    uint o_4 = idx_1 * 20U;

#line 439
    float3 _S468 = v_7->pos_1;
    *(kernelContext_45->vcmLightVerts_0+o_4) = (as_type<uint>((v_7->pos_1.x)));
    *(kernelContext_45->vcmLightVerts_0+(o_4 + 1U)) = (as_type<uint>((_S468.y)));
    *(kernelContext_45->vcmLightVerts_0+(o_4 + 2U)) = (as_type<uint>((_S468.z)));
    *(kernelContext_45->vcmLightVerts_0+(o_4 + 3U)) = (((v_7->pathLen_1) & 255U) | (((v_7->flags_0) & 255U) << 8U)) | (((v_7->matIdx_2) & 65535U) << 16U);

#line 443
    float4 _S469 = v_7->thr_1;
    *(kernelContext_45->vcmLightVerts_0+(o_4 + 4U)) = (as_type<uint>((v_7->thr_1.x)));
    *(kernelContext_45->vcmLightVerts_0+(o_4 + 5U)) = (as_type<uint>((_S469.y)));
    *(kernelContext_45->vcmLightVerts_0+(o_4 + 6U)) = (as_type<uint>((_S469.z)));
    *(kernelContext_45->vcmLightVerts_0+(o_4 + 7U)) = (as_type<uint>((_S469.w)));
    *(kernelContext_45->vcmLightVerts_0+(o_4 + 8U)) = (as_type<uint>((v_7->dVCM_1)));
    *(kernelContext_45->vcmLightVerts_0+(o_4 + 9U)) = (as_type<uint>((v_7->dVC_1)));
    *(kernelContext_45->vcmLightVerts_0+(o_4 + 10U)) = (as_type<uint>((v_7->dVM_1)));
    *(kernelContext_45->vcmLightVerts_0+(o_4 + 11U)) = (as_type<uint>((v_7->lambdaHero_0)));
    *(kernelContext_45->vcmLightVerts_0+(o_4 + 12U)) = vcmOctEncode_0(v_7->wo_3);
    *(kernelContext_45->vcmLightVerts_0+(o_4 + 13U)) = vcmOctEncode_0(v_7->ns_3);
    *(kernelContext_45->vcmLightVerts_0+(o_4 + 14U)) = vcmOctEncode_0(v_7->ng_5);

#line 454
    float3 _S470 = v_7->albedo_5;
    *(kernelContext_45->vcmLightVerts_0+(o_4 + 15U)) = vcmPackHalf2_0(v_7->albedo_5.x, v_7->albedo_5.y);
    *(kernelContext_45->vcmLightVerts_0+(o_4 + 16U)) = vcmPackHalf2_0(_S470.z, v_7->rough_3);
    *(kernelContext_45->vcmLightVerts_0+(o_4 + 17U)) = vcmPackHalf2_0(v_7->metallic_5, v_7->ior_6);
    *(kernelContext_45->vcmLightVerts_0+(o_4 + 18U)) = vcmPackHalf2_0(v_7->coat_2, v_7->coatRough_1);
    *(kernelContext_45->vcmLightVerts_0+(o_4 + 19U)) = v_7->guideKey_2;
    return;
}


#line 36
int3 vcmCellCoord_0(float3 pos_2, float invCellSize_0)
{
    return int3(floor(pos_2 * float3(invCellSize_0) ));
}

uint vcmCellHash_0(int3 cell_0)
{

    return (((uint(cell_0.x) * 73856093U) ^ (uint(cell_0.y) * 19349663U)) ^ (uint(cell_0.z) * 83492791U)) & 262143U;
}


#line 11 "shaders/vcm_light_trace.slang"
[[kernel]] void vcm_light_trace(uint3 tid_0 [[thread_position_in_grid]], uint device* vcmParams_1 [[buffer(20)]], uint device* params_1 [[buffer(7)]], uint device* vcmLightPaths_1 [[buffer(22)]], float device* vcmLightWeights_1 [[buffer(25)]], uint device* lights_1 [[buffer(6)]], uint device* vcmGuideHist_1 [[buffer(28)]], float device* emitCdf_1 [[buffer(10)]], float device* emitters_1 [[buffer(9)]], float device* envMarginal_1 [[buffer(12)]], float device* envCond_1 [[buffer(13)]], float device* envPixels_1 [[buffer(11)]], metal::raytracing::acceleration_structure<metal::raytracing::instancing> scene_1 [[buffer(1)]], uint device* instances_1 [[buffer(4)]], float device* materials_1 [[buffer(5)]], uint device* indices_1 [[buffer(3)]], float device* uvs_1 [[buffer(14)]], uint device* texInfo_1 [[buffer(15)]], TexHeap_default_0 constant* texHeap_1 [[buffer(0)]], uint device* vcmCounters_1 [[buffer(24)]], uint device* vcmLightImage_1 [[buffer(23)]], float device* positions_1 [[buffer(2)]], float device* vnormals_1 [[buffer(16)]], uint device* vcmLightVerts_1 [[buffer(21)]], uint device* vcmGridCounts_1 [[buffer(26)]])
{

#line 11
    uint storedCount_0;

#line 11
    uint i_5;

#line 11
    thread KernelContext_0 kernelContext_46;

#line 11
    (&kernelContext_46)->vcmParams_0 = vcmParams_1;

#line 11
    (&kernelContext_46)->params_0 = params_1;

#line 11
    (&kernelContext_46)->vcmLightPaths_0 = vcmLightPaths_1;

#line 11
    (&kernelContext_46)->vcmLightWeights_0 = vcmLightWeights_1;

#line 11
    (&kernelContext_46)->lights_0 = lights_1;

#line 11
    (&kernelContext_46)->vcmGuideHist_0 = vcmGuideHist_1;

#line 11
    (&kernelContext_46)->emitCdf_0 = emitCdf_1;

#line 11
    (&kernelContext_46)->emitters_0 = emitters_1;

#line 11
    (&kernelContext_46)->envMarginal_0 = envMarginal_1;

#line 11
    (&kernelContext_46)->envCond_0 = envCond_1;

#line 11
    (&kernelContext_46)->envPixels_0 = envPixels_1;

#line 11
    (&kernelContext_46)->scene_0 = scene_1;

#line 11
    (&kernelContext_46)->instances_0 = instances_1;

#line 11
    (&kernelContext_46)->materials_0 = materials_1;

#line 11
    (&kernelContext_46)->indices_0 = indices_1;

#line 11
    (&kernelContext_46)->uvs_0 = uvs_1;

#line 11
    (&kernelContext_46)->texInfo_0 = texInfo_1;

#line 11
    (&kernelContext_46)->texHeap_0 = texHeap_1;

#line 11
    (&kernelContext_46)->vcmCounters_0 = vcmCounters_1;

#line 11
    (&kernelContext_46)->vcmLightImage_0 = vcmLightImage_1;

#line 11
    (&kernelContext_46)->positions_0 = positions_1;

#line 11
    (&kernelContext_46)->vnormals_0 = vnormals_1;

#line 11
    (&kernelContext_46)->vcmLightVerts_0 = vcmLightVerts_1;

#line 11
    (&kernelContext_46)->vcmGridCounts_0 = vcmGridCounts_1;

    uint pathId_0 = tid_0.x;

    if(pathId_0 >= vcmParams_1[int(0)])
    {

#line 16
        return;
    }
    uint maxLightVerts_0 = (&kernelContext_46)->vcmParams_0[int(1)];
    uint iteration_0 = (&kernelContext_46)->vcmParams_0[int(2)];
    uint maxDepth_0 = (&kernelContext_46)->params_0[int(7)];

#line 20
    float _S471 = vpf_0(11U, &kernelContext_46);

#line 20
    float _S472 = vpf_0(12U, &kernelContext_46);

#line 20
    float _S473 = vpf_0(18U, &kernelContext_46);

#line 20
    float _S474 = vpf_0(23U, &kernelContext_46);

#line 20
    float _S475 = vpf_0(25U, &kernelContext_46);

#line 20
    float _S476 = vpf_0(26U, &kernelContext_46);

#line 20
    bool _S477 = vcmVcEnabled_0(&kernelContext_46);

#line 20
    bool _S478 = vcmVmEnabled_0(&kernelContext_46);

#line 20
    bool _S479 = vcmLtEnabled_0(&kernelContext_46);

#line 31
    thread Rng_0 rng_6;
    (&rng_6)->state_0 = pcg_0(pathId_0 ^ (pcg_0((iteration_0 + 1U) * 2654435769U + 2779096485U + (&kernelContext_46)->params_0[int(43)] * 1759714724U)));


    uint _S480 = 2U * pathId_0;

#line 35
    *((&kernelContext_46)->vcmLightPaths_0+_S480) = 0U;
    uint _S481 = _S480 + 1U;

#line 36
    *((&kernelContext_46)->vcmLightPaths_0+_S481) = 0U;

    if(maxDepth_0 < 2U)
    {

#line 39
        return;
    }

#line 39
    VcmLightEmission_0 _S482 = vcmSampleLightEmission_0(&rng_6, &kernelContext_46);


    if(!_S482.valid_0)
    {

#line 43
        return;
    }


    thread float3 thr_2 = _S482.thr_0;
    thread VcmMisState_0 mis_1 = _S482.mis_0;

#line 57
    float3 _S483 = float3(0.0f) ;
    float3 _S484 = float3(1.0f) ;

#line 67
    thread array<VcmLightVertex_0, int(12)> localVerts_0;

#line 72
    uint _S485 = min(maxDepth_0 - 1U, 31U);

#line 72
    float3 org_4 = _S482.org_0;

#line 72
    float3 dir_12 = _S482.dir_5;

#line 72
    bool inVolume_0 = false;

#line 72
    float volDensity_2 = 0.0f;

#line 72
    float3 volSigmaA_0 = _S483;

#line 72
    float heroLam_0 = 0.0f;

#line 72
    float3 volTint_0 = _S484;

#line 72
    bool hasSpecularAncestor_0 = false;

#line 72
    uint bounce_0 = 0U;

#line 72
    float pathLen_2 = 0.0f;

#line 72
    uint storedCount_1 = 0U;
    for(;;)
    {

#line 73
        if(bounce_0 < _S485)
        {
        }
        else
        {

#line 73
            storedCount_0 = storedCount_1;

#line 73
            break;
        }
        uint s_10 = bounce_0 + 2U;

#line 75
        Hit_0 _S486 = traceClosest_0(org_4, dir_12, &kernelContext_46);

        if(!_S486.hit_0)
        {

#line 77
            storedCount_0 = storedCount_1;
            break;
        }

#line 78
        float3 volSigmaA_1;

#line 78
        float3 volTint_1;

#line 78
        bool _S487;

#line 78
        bool inVolume_1;

#line 78
        float volDensity_3;


        if((&kernelContext_46)->params_0[int(81)] != 0U)
        {

#line 81
            float _S488 = opacityAt_0(_S486.inst_0, _S486.prim_0, _S486.bary_0, &kernelContext_46);


            if(_S488 < 1.0f)
            {

#line 84
                float _S489 = Rng_next_0(&rng_6);

#line 84
                _S487 = _S489 >= _S488;

#line 84
            }
            else
            {

#line 84
                _S487 = false;

#line 84
            }

#line 84
            if(_S487)
            {

                float pathLen_3 = pathLen_2 + _S486.t_2;

#line 87
                org_4 = org_4 + dir_12 * float3((_S486.t_2 + 9.9999997473787516e-05f)) ;

#line 87
                inVolume_1 = inVolume_0;

#line 87
                volDensity_3 = volDensity_2;

#line 87
                volSigmaA_1 = volSigmaA_0;

#line 87
                volTint_1 = volTint_0;

#line 87
                pathLen_2 = pathLen_3;

#line 87
                storedCount_0 = storedCount_1;

#line 73
                uint _S490 = bounce_0 + 1U;

#line 73
                inVolume_0 = inVolume_1;

#line 73
                volDensity_2 = volDensity_3;

#line 73
                volSigmaA_0 = volSigmaA_1;

#line 73
                volTint_0 = volTint_1;

#line 73
                bounce_0 = _S490;

#line 73
                storedCount_1 = storedCount_0;

#line 73
                continue;
            }

#line 81
        }

#line 93
        if(bounce_0 == 0U)
        {

#line 93
            uint _S491 = recvMask_0(_S486.inst_0, &kernelContext_46);

#line 93
            _S487 = ((_S482.lightLinkMask_0) & _S491) == 0U;

#line 93
        }
        else
        {

#line 93
            _S487 = false;

#line 93
        }

#line 93
        if(_S487)
        {

#line 93
            storedCount_0 = storedCount_1;
            break;
        }
        float pathLen_4 = pathLen_2 + _S486.t_2;

#line 96
        bool _S492;



        if(inVolume_0)
        {

#line 100
            _S492 = volDensity_2 > 0.0f;

#line 100
        }
        else
        {

#line 100
            _S492 = false;

#line 100
        }

#line 100
        bool _S493;

#line 100
        bool _S494;

#line 100
        bool _S495;

#line 100
        float heroLam_1;

#line 100
        if(_S492)
        {
            float _S496 = min(_S486.t_2, 32.0f);
            float sigmaS_0 = clamp(volDensity_2 * 0.25f, 0.0f, 2.0f);
            float tauS_0 = sigmaS_0 * _S496;


            if(tauS_0 > 9.9999997473787516e-05f)
            {
                float pScatter_0 = 1.0f - exp(- tauS_0);
                float _S497 = min(pScatter_0, 0.75f);
                float _S498 = Rng_next_0(&rng_6);

#line 111
                if(_S498 < _S497)
                {
                    float _S499 = Rng_next_0(&rng_6);

#line 113
                    float tMed_0 = - log(max(1.0f - _S499 * pScatter_0, 9.99999997475242708e-07f)) / sigmaS_0;

#line 113
                    float3 _S500 = float3(tMed_0) ;
                    float3 pVol_0 = org_4 + dir_12 * _S500;
                    float3 trMed_0 = exp(- volSigmaA_0 * _S500);
                    float volWeight_0 = pScatter_0 / _S497;

                    bool _S501 = heroLam_0 > 0.0f;

#line 118
                    if(_S501)
                    {

#line 118
                        volSigmaA_1 = float3(thr_2.x * exp(- (- log(max(spectralUpsample_0(volTint_0, heroLam_0), 0.0020000000949949026f)) * volDensity_2) * tMed_0) * volWeight_0, 0.0f, 0.0f);

#line 118
                    }
                    else
                    {

#line 118
                        volSigmaA_1 = thr_2 * trMed_0 * volTint_0 * float3(volWeight_0) ;

#line 118
                    }

#line 129
                    if(_S478)
                    {

#line 129
                        _S493 = storedCount_1 < 12U;

#line 129
                    }
                    else
                    {

#line 129
                        _S493 = false;

#line 129
                    }

#line 129
                    if(_S493)
                    {
                        thread VcmLightVertex_0 lv_0;
                        (&lv_0)->pos_1 = pVol_0;
                        (&lv_0)->pathLen_1 = s_10;
                        if(hasSpecularAncestor_0)
                        {

#line 134
                            storedCount_0 = 1U;

#line 134
                        }
                        else
                        {

#line 134
                            storedCount_0 = 0U;

#line 134
                        }

#line 134
                        (&lv_0)->flags_0 = 2U | storedCount_0;
                        (&lv_0)->matIdx_2 = 0U;
                        (&lv_0)->thr_1 = float4(volSigmaA_1, 0.0f);
                        (&lv_0)->dVCM_1 = 0.0f;
                        (&lv_0)->dVC_1 = 0.0f;
                        (&lv_0)->dVM_1 = 0.0f;
                        (&lv_0)->lambdaHero_0 = heroLam_0;
                        float3 _S502 = - dir_12;

#line 141
                        (&lv_0)->wo_3 = _S502;
                        (&lv_0)->ns_3 = _S502;
                        (&lv_0)->ng_5 = _S502;
                        (&lv_0)->albedo_5 = volTint_0;
                        (&lv_0)->rough_3 = 1.0f;
                        (&lv_0)->metallic_5 = 0.0f;
                        (&lv_0)->ior_6 = 1.0f;
                        (&lv_0)->coat_2 = 0.0f;
                        (&lv_0)->coatRough_1 = 0.0f;
                        (&lv_0)->guideKey_2 = _S482.guideKey_0;
                        localVerts_0[storedCount_1] = lv_0;
                        uint _S503 = storedCount_1 + 1U;
                        uint _S504 = atomic_fetch_add_explicit(((atomic_uint device*)((&kernelContext_46)->vcmCounters_0+int(3))), 1U, memory_order_relaxed);

#line 153
                        storedCount_0 = _S503;

#line 129
                    }
                    else
                    {

#line 129
                        storedCount_0 = storedCount_1;

#line 129
                    }

#line 157
                    if(_S479)
                    {

#line 157
                        _S494 = s_10 <= maxDepth_0;

#line 157
                    }
                    else
                    {

#line 157
                        _S494 = false;

#line 157
                    }

#line 157
                    if(_S494)
                    {

#line 157
                        VcmCamProj_0 _S505 = vcmProjectVolumeToCamera_0(pVol_0, &rng_6, &kernelContext_46);


                        if(_S505.valid_1)
                        {

#line 160
                            bool _S506 = occluded_0(pVol_0, _S505.dirToCam_0, _S505.distToCam_0 * 0.99900001287460327f, &kernelContext_46);

#line 160
                            _S495 = !_S506;

#line 160
                        }
                        else
                        {

#line 160
                            _S495 = false;

#line 160
                        }

#line 160
                        if(_S495)
                        {
                            float phase_0 = vcmHgPhase_0(dot(dir_12, _S505.dirToCam_0), 0.44999998807907104f);
                            float3 attToCam_0 = exp(- (volSigmaA_0 + float3(sigmaS_0) ) * float3(min(_S505.distToCam_0, _S496)) );

                            if(_S501)
                            {

#line 165
                                volTint_1 = spectralCmfRgb_0(heroLam_0) * float3((volSigmaA_1.x * phase_0 * _S505.cameraPdfA_0)) ;

#line 165
                            }
                            else
                            {

#line 165
                                volTint_1 = volSigmaA_1 * attToCam_0 * float3((phase_0 * _S505.cameraPdfA_0)) ;

#line 165
                            }

#line 165
                            float3 _S507 = clampIndirect_0(1U, volTint_1, &kernelContext_46);

#line 165
                            vcmSplatPixel_0(_S505.pixel_0, _S507, &kernelContext_46);

#line 160
                        }

#line 157
                    }

#line 111
                }
                else
                {

#line 111
                    storedCount_0 = storedCount_1;

#line 111
                }

#line 107
            }
            else
            {

#line 107
                storedCount_0 = storedCount_1;

#line 107
            }

#line 175
            bool _S508 = heroLam_0 > 0.0f;

#line 175
            if(_S508)
            {

                thr_2.x = thr_2.x * exp(- (- log(max(spectralUpsample_0(volTint_0, heroLam_0), 0.0020000000949949026f)) * volDensity_2 + sigmaS_0) * _S496);

#line 175
            }
            else
            {

#line 182
                thr_2 = thr_2 * exp(- (volSigmaA_0 + float3(sigmaS_0) ) * float3(_S496) );

#line 175
            }

#line 184
            if(_S508)
            {

#line 184
                heroLam_1 = thr_2.x;

#line 184
            }
            else
            {

#line 184
                heroLam_1 = thr_2.x + thr_2.y + thr_2.z;

#line 184
            }

#line 184
            if(heroLam_1 <= 9.99999993922529029e-09f)
            {

#line 185
                break;
            }

#line 100
        }
        else
        {

#line 100
            storedCount_0 = storedCount_1;

#line 100
        }

#line 192
        uint miCheck_0 = (&kernelContext_46)->instances_0[_S486.inst_0 * 16U + 2U] * 56U;
        if(heroLam_0 == 0.0f)
        {

#line 193
            bool _S509 = vcmSpectralEnabled_0(&kernelContext_46);

#line 193
            _S493 = _S509;

#line 193
        }
        else
        {

#line 193
            _S493 = false;

#line 193
        }

#line 193
        if(_S493)
        {

#line 193
            _S494 = (&kernelContext_46)->materials_0[miCheck_0 + 21U] > 0.0f;

#line 193
        }
        else
        {

#line 193
            _S494 = false;

#line 193
        }

#line 193
        if(_S494)
        {

#line 193
            _S495 = (&kernelContext_46)->materials_0[miCheck_0 + 8U] > 0.0f;

#line 193
        }
        else
        {

#line 193
            _S495 = false;

#line 193
        }

#line 193
        if(_S495)
        {


            float heroLam_2 = sampleHeroWavelengths_0(fract(float(pcg_0((pathId_0 ^ ((&kernelContext_46)->params_0[int(43)] * 2654435769U)) ^ 1367130551U)) * 2.32830643653869629e-10f + float(iteration_0) * 0.6180340051651001f)).x;
            float _S510 = max(thr_2.x, max(thr_2.y, thr_2.z));
            if(_S510 > 9.999999960041972e-13f)
            {

#line 199
                heroLam_1 = spectralUpsample_0(thr_2 / float3(_S510) , heroLam_2) * _S510;

#line 199
            }
            else
            {

#line 199
                heroLam_1 = 0.0f;

#line 199
            }
            thr_2 = float3(heroLam_1, 0.0f, 0.0f);

#line 200
            heroLam_1 = heroLam_2;

#line 193
        }
        else
        {

#line 193
            heroLam_1 = heroLam_0;

#line 193
        }

#line 193
        thread Hit_0 _S511 = _S486;

#line 193
        VcmHitInfo_0 _S512 = vcmDecodeHit_0(&_S511, org_4, dir_12, pathLen_4, heroLam_1, &kernelContext_46);

#line 204
        float3 wo_4 = - dir_12;
        float _S513 = max(abs(dot(_S512.n_4, wo_4)), 9.9999997473787516e-05f);

#line 205
        bool _S514;



        if(bounce_0 > 0U)
        {

#line 209
            _S514 = true;

#line 209
        }
        else
        {

#line 209
            _S514 = _S482.isFinite_0;

#line 209
        }

#line 209
        if(_S514)
        {

#line 210
            (&mis_1)->dVCM_0 = (&mis_1)->dVCM_0 * vcmMis_0(_S486.t_2 * _S486.t_2);

#line 209
        }

        float invCosInMis_0 = 1.0f / vcmMis_0(_S513);
        (&mis_1)->dVCM_0 = (&mis_1)->dVCM_0 * invCosInMis_0;
        (&mis_1)->dVC_0 = (&mis_1)->dVC_0 * invCosInMis_0;
        (&mis_1)->dVM_0 = (&mis_1)->dVM_0 * invCosInMis_0;

#line 214
        thread VcmHitInfo_0 _S515 = _S512;

        thread float3 woL_5;

#line 216
        Surface_0 _S516 = vcmMakeSurface_0(&_S515, wo_4, &woL_5, &kernelContext_46);

#line 216
        thread Surface_0 _S517 = _S516;

#line 216
        bool _S518 = vcmIsPureSpecular_0(&_S517);

#line 216
        bool hasSpecularAncestor_1;

#line 216
        bool _S519;



        if(!_S518)
        {

            if(_S477)
            {

#line 223
                hasSpecularAncestor_1 = true;

#line 223
            }
            else
            {

#line 223
                hasSpecularAncestor_1 = _S478;

#line 223
            }

#line 223
            if(hasSpecularAncestor_1)
            {

#line 223
                _S519 = storedCount_0 < 12U;

#line 223
            }
            else
            {

#line 223
                _S519 = false;

#line 223
            }

#line 223
            uint _S520;

#line 223
            if(_S519)
            {
                thread VcmLightVertex_0 lv_1;
                (&lv_1)->pos_1 = _S512.p_4;
                (&lv_1)->pathLen_1 = s_10;
                if(hasSpecularAncestor_0)
                {

#line 228
                    i_5 = 1U;

#line 228
                }
                else
                {

#line 228
                    i_5 = 0U;

#line 228
                }
                if(_S512.outside_0)
                {

#line 229
                    _S520 = 4U;

#line 229
                }
                else
                {

#line 229
                    _S520 = 0U;

#line 229
                }

#line 228
                (&lv_1)->flags_0 = i_5 | _S520;

                (&lv_1)->matIdx_2 = _S512.matIdx_0;
                (&lv_1)->thr_1 = float4(thr_2, 0.0f);
                (&lv_1)->dVCM_1 = (&mis_1)->dVCM_0;
                (&lv_1)->dVC_1 = (&mis_1)->dVC_0;
                (&lv_1)->dVM_1 = (&mis_1)->dVM_0;
                (&lv_1)->lambdaHero_0 = heroLam_1;
                (&lv_1)->wo_3 = wo_4;
                (&lv_1)->ns_3 = _S512.n_4;
                (&lv_1)->ng_5 = _S512.ng_3;
                (&lv_1)->albedo_5 = _S512.albedo_0;
                (&lv_1)->rough_3 = _S512.rough_0;
                (&lv_1)->metallic_5 = _S512.metallic_0;
                (&lv_1)->ior_6 = _S512.ior_1;
                (&lv_1)->coat_2 = _S512.coat_0;
                (&lv_1)->coatRough_1 = _S512.coatRough_0;
                (&lv_1)->guideKey_2 = _S482.guideKey_0;
                localVerts_0[storedCount_0] = lv_1;

#line 246
                i_5 = storedCount_0 + 1U;

#line 223
            }
            else
            {

#line 223
                i_5 = storedCount_0;

#line 223
            }

#line 251
            if(_S479)
            {

#line 251
                inVolume_1 = s_10 <= maxDepth_0;

#line 251
            }
            else
            {

#line 251
                inVolume_1 = false;

#line 251
            }

#line 251
            if(inVolume_1)
            {

#line 251
                VcmCamProj_0 _S521 = vcmProjectToCamera_0(_S512.p_4, _S512.ng_3, &rng_6, &kernelContext_46);


                if(_S521.valid_1)
                {

                    if((dot(_S512.n_4, _S521.dirToCam_0)) > 9.9999997473787516e-06f)
                    {

#line 257
                        thread VcmHitInfo_0 _S522 = _S512;

                        thread float3 woCamL_0;

#line 259
                        Surface_0 _S523 = vcmMakeSurface_0(&_S522, _S521.dirToCam_0, &woCamL_0, &kernelContext_46);

                        float3 wiLightL_0 = float3(dot(wo_4, _S512.T_0), dot(wo_4, _S512.B_0), max(dot(wo_4, _S512.n_4), 9.9999997473787516e-06f));

#line 261
                        thread Surface_0 _S524 = _S523;

#line 261
                        float3 _S525 = evalReflective_0(&_S524, woCamL_0, wiLightL_0, &kernelContext_46);

                        if((_S525.x + _S525.y + _S525.z) > 0.0f)
                        {

#line 263
                            bool _S526 = occluded_0(_S512.p_4, _S521.dirToCam_0, _S521.distToCam_0 * 0.99900001287460327f, &kernelContext_46);

                            if(!_S526)
                            {

#line 265
                                thread Surface_0 _S527 = _S523;

#line 265
                                float _S528 = reflectivePdf_0(&_S527, woCamL_0, wiLightL_0);


                                if(hasSpecularAncestor_0)
                                {

#line 268
                                    volDensity_3 = _S475;

#line 268
                                }
                                else
                                {

#line 268
                                    volDensity_3 = _S471;

#line 268
                                }


                                float misWeight_0 = 1.0f / (1.0f + vcmMis_0(_S521.cameraPdfA_0 * _S474) * (volDensity_3 + (&mis_1)->dVCM_0 + (&mis_1)->dVC_0 * vcmMis_0(_S528)));
                                float _S529 = max(abs(dot(wo_4, _S512.ng_3)), 9.9999997473787516e-05f);

                                if(heroLam_1 > 0.0f)
                                {

#line 274
                                    volSigmaA_1 = spectralCmfRgb_0(heroLam_1) * float3((thr_2.x * spectralUpsample_0(_S525, heroLam_1) * (_S521.cameraPdfA_0 / _S529) * misWeight_0)) ;

#line 274
                                }
                                else
                                {

#line 274
                                    volSigmaA_1 = thr_2 * _S525 * float3((_S521.cameraPdfA_0 / _S529))  * float3(misWeight_0) ;

#line 274
                                }

#line 283
                                if(s_10 > 2U)
                                {

#line 283
                                    _S520 = 1U;

#line 283
                                }
                                else
                                {

#line 283
                                    _S520 = 0U;

#line 283
                                }

#line 283
                                float3 _S530 = clampIndirect_0(_S520, volSigmaA_1, &kernelContext_46);

#line 283
                                vcmSplatPixel_0(_S521.pixel_0, _S530, &kernelContext_46);

#line 283
                                vcmRecordGuideFeedback_0(_S482.guideKey_0, max(_S530, _S483) * float3(_S474) , &kernelContext_46);

#line 265
                            }

#line 263
                        }

#line 257
                    }

#line 254
                }

#line 251
            }

#line 220
        }
        else
        {

#line 220
            i_5 = storedCount_0;

#line 220
        }

#line 294
        uint _S531 = bounce_0 + 1U;

#line 294
        if(_S531 >= _S485)
        {

#line 294
            storedCount_0 = i_5;
            break;
        }

#line 295
        thread VcmHitInfo_0 _S532 = _S512;

#line 295
        VcmBsdfSample_0 _S533 = vcmSampleBsdf_0(&_S532, wo_4, true, &rng_6, &kernelContext_46);



        if(!_S533.ok_0)
        {

#line 299
            storedCount_0 = i_5;
            break;
        }
        bool _S534 = heroLam_1 > 0.0f;

#line 302
        if(_S534)
        {
            float _S535 = max(_S533.weight_0.x, max(_S533.weight_0.y, _S533.weight_0.z));
            if(_S535 > 9.999999960041972e-13f)
            {

#line 305
                volDensity_3 = spectralUpsample_0(_S533.weight_0 / float3(_S535) , heroLam_1) * _S535;

#line 305
            }
            else
            {

#line 305
                volDensity_3 = 0.0f;

#line 305
            }
            thr_2.x = thr_2.x * volDensity_3;
            if(isnan(thr_2.x))
            {

#line 307
                hasSpecularAncestor_1 = true;

#line 307
            }
            else
            {

#line 307
                hasSpecularAncestor_1 = isinf(thr_2.x);

#line 307
            }

#line 307
            if(hasSpecularAncestor_1)
            {

#line 307
                _S519 = true;

#line 307
            }
            else
            {

#line 307
                _S519 = (thr_2.x) <= 0.0f;

#line 307
            }

#line 307
            if(_S519)
            {

#line 307
                storedCount_0 = i_5;
                break;
            }

#line 302
        }
        else
        {

#line 312
            float3 _S536 = thr_2 * _S533.weight_0;

#line 312
            thr_2 = _S536;
            if(any(isnan(_S536)))
            {

#line 313
                hasSpecularAncestor_1 = true;

#line 313
            }
            else
            {

#line 313
                hasSpecularAncestor_1 = any(isinf(thr_2));

#line 313
            }

#line 313
            if(hasSpecularAncestor_1)
            {

#line 313
                _S519 = true;

#line 313
            }
            else
            {

#line 313
                _S519 = (thr_2.x + thr_2.y + thr_2.z) <= 0.0f;

#line 313
            }

#line 313
            if(_S519)
            {

#line 313
                storedCount_0 = i_5;
                break;
            }

#line 302
        }

#line 317
        if(_S533.isDelta_1)
        {


            (&mis_1)->dVCM_0 = 0.0f;
            float cMis_0 = vcmMis_0(_S533.cosOut_1);
            (&mis_1)->dVC_0 = (&mis_1)->dVC_0 * cMis_0;
            (&mis_1)->dVM_0 = (&mis_1)->dVM_0 * cMis_0;

#line 324
            hasSpecularAncestor_1 = true;

#line 317
        }
        else
        {

#line 329
            if(hasSpecularAncestor_0)
            {

#line 329
                volDensity_3 = _S475;

#line 329
            }
            else
            {

#line 329
                volDensity_3 = _S471;

#line 329
            }

#line 329
            float vcFactor_0;
            if(hasSpecularAncestor_0)
            {

#line 330
                vcFactor_0 = _S476;

#line 330
            }
            else
            {

#line 330
                vcFactor_0 = _S472;

#line 330
            }
            float invPdf_0 = 1.0f / max(_S533.pdfFwd_0, 9.99999997475242708e-07f);
            float factor_0 = vcmMis_0(_S533.cosOut_1 * invPdf_0);
            float revMis_0 = vcmMis_0(_S533.pdfRev_0);
            (&mis_1)->dVC_0 = factor_0 * ((&mis_1)->dVC_0 * revMis_0 + (&mis_1)->dVCM_0 + volDensity_3);
            (&mis_1)->dVM_0 = factor_0 * ((&mis_1)->dVM_0 * revMis_0 + (&mis_1)->dVCM_0 * vcFactor_0 + 1.0f);
            (&mis_1)->dVCM_0 = vcmMis_0(invPdf_0);

#line 336
            hasSpecularAncestor_1 = hasSpecularAncestor_0;

#line 317
        }

#line 342
        if(_S531 >= ((&kernelContext_46)->params_0)[int(82)])
        {
            float _S537 = max(_S533.weight_0.x, max(_S533.weight_0.y, _S533.weight_0.z));
            if(_S533.isDelta_1)
            {

#line 345
                _S519 = true;

#line 345
            }
            else
            {

#line 345
                _S519 = hasSpecularAncestor_1;

#line 345
            }
            if(_S519)
            {

#line 346
                volDensity_3 = clamp(_S537, 0.85000002384185791f, 0.98000001907348633f);

#line 346
            }
            else
            {

#line 346
                volDensity_3 = clamp(_S537, 0.11999999731779099f, 0.94999998807907104f);

#line 346
            }

            float _S538 = Rng_next_0(&rng_6);

#line 348
            if(_S538 > volDensity_3)
            {

#line 348
                storedCount_0 = i_5;
                break;
            }

#line 350
            if(_S534)
            {

#line 351
                thr_2.x = thr_2.x / volDensity_3;

#line 350
            }
            else
            {
                thr_2 = thr_2 / float3(volDensity_3) ;

#line 350
            }

#line 342
        }

#line 357
        if(_S533.refracted_0)
        {
            if(_S512.outside_0)
            {

#line 359
                _S519 = (_S512.volDensity_0) > 0.0f;

#line 359
            }
            else
            {

#line 359
                _S519 = false;

#line 359
            }

#line 359
            if(_S519)
            {



                float3 _S539 = vcmBeerLambertSigmaA_0(_S512.volAbs_0, _S512.volDensity_0);

#line 364
                inVolume_1 = true;

#line 364
                volDensity_3 = _S512.volDensity_0;

#line 364
                volSigmaA_1 = _S539;

#line 364
                volTint_1 = _S512.volAbs_0;

#line 359
            }
            else
            {

#line 366
                if(!_S512.outside_0)
                {

#line 366
                    inVolume_1 = false;

#line 366
                    volDensity_3 = 0.0f;

#line 366
                    volSigmaA_1 = _S483;

#line 366
                }
                else
                {

#line 366
                    inVolume_1 = inVolume_0;

#line 366
                    volDensity_3 = volDensity_2;

#line 366
                    volSigmaA_1 = volSigmaA_0;

#line 366
                }

#line 366
                volTint_1 = volTint_0;

#line 359
            }

#line 357
        }
        else
        {

#line 357
            inVolume_1 = inVolume_0;

#line 357
            volDensity_3 = volDensity_2;

#line 357
            volSigmaA_1 = volSigmaA_0;

#line 357
            volTint_1 = volTint_0;

#line 357
        }

#line 357
        float3 _S540;

#line 375
        if(_S533.refracted_0)
        {

#line 375
            _S540 = offsetRayT_0(_S512.hit_1, - _S512.ng_3, _S512.hitT_0);

#line 375
        }
        else
        {

#line 375
            _S540 = _S512.p_4;

#line 375
        }

#line 375
        org_4 = _S540;

#line 375
        dir_12 = _S533.wiWorld_0;

#line 375
        heroLam_0 = heroLam_1;

#line 375
        hasSpecularAncestor_0 = hasSpecularAncestor_1;

#line 375
        pathLen_2 = pathLen_4;

#line 375
        storedCount_0 = i_5;

#line 73
        uint _S490 = bounce_0 + 1U;

#line 73
        inVolume_0 = inVolume_1;

#line 73
        volDensity_2 = volDensity_3;

#line 73
        volSigmaA_0 = volSigmaA_1;

#line 73
        volTint_0 = volTint_1;

#line 73
        bounce_0 = _S490;

#line 73
        storedCount_1 = storedCount_0;

#line 73
    }

#line 379
    if(storedCount_0 > 0U)
    {

        uint baseIdx_0 = atomic_fetch_add_explicit(((atomic_uint device*)((&kernelContext_46)->vcmCounters_0+int(0))), storedCount_0, memory_order_relaxed);
        if((baseIdx_0 + storedCount_0) <= maxLightVerts_0)
        {

#line 383
            i_5 = 0U;


            for(;;)
            {

#line 386
                if(i_5 < storedCount_0)
                {
                }
                else
                {

#line 386
                    break;
                }
                uint _S541 = baseIdx_0 + i_5;

#line 388
                uint _S542 = i_5;

#line 388
                thread VcmLightVertex_0 _S543 = localVerts_0[_S542];

#line 388
                vcmStoreLightVertex_0(_S541, &_S543, &kernelContext_46);
                if(_S478)
                {

                    uint _S544 = atomic_fetch_add_explicit(((atomic_uint device*)((&kernelContext_46)->vcmGridCounts_0+vcmCellHash_0(vcmCellCoord_0((&localVerts_0[_S542])->pos_1, _S473)))), 1U, memory_order_relaxed);

#line 389
                }

#line 386
                i_5 = i_5 + 1U;

#line 386
            }

#line 395
            *((&kernelContext_46)->vcmLightPaths_0+_S480) = baseIdx_0;
            *((&kernelContext_46)->vcmLightPaths_0+_S481) = storedCount_0;

#line 383
        }
        else
        {

#line 400
            uint _S545 = atomic_fetch_add_explicit(((atomic_uint device*)((&kernelContext_46)->vcmCounters_0+int(2))), storedCount_0, memory_order_relaxed);

#line 383
        }

#line 379
    }

#line 403
    return;
}

