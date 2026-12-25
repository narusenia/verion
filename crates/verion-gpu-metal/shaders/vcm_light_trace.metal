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
    float device* positions_0;
    float device* vnormals_0;
    uint device* vcmLightImage_0;
    uint device* vcmCounters_0;
    uint device* vcmLightVerts_0;
    uint device* vcmGridCounts_0;
};


#line 323
float vpf_0(uint i_0, KernelContext_0 thread* kernelContext_0)
{

#line 323
    return (as_type<float>((kernelContext_0->vcmParams_0[i_0])));
}


#line 324
bool vcmVcEnabled_0(KernelContext_0 thread* kernelContext_1)
{

#line 324
    return (kernelContext_1->vcmParams_0[int(3)] & 1U) != 0U;
}


#line 325
bool vcmVmEnabled_0(KernelContext_0 thread* kernelContext_2)
{

#line 325
    return (kernelContext_2->vcmParams_0[int(3)] & 2U) != 0U;
}


#line 326
bool vcmLtEnabled_0(KernelContext_0 thread* kernelContext_3)
{

#line 326
    return (kernelContext_3->vcmParams_0[int(3)] & 4U) != 0U;
}


#line 86 "shaders/include/pt_core.slang"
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


#line 96
float Rng_next_0(Rng_0 thread* this_0)
{
    uint _S1 = pcg_0(this_0->state_0);

#line 98
    this_0->state_0 = _S1;
    return float(_S1 >> 8U) * 5.9604644775390625e-08f;
}


#line 448
uint sampleAlias_0(float device* table_0, uint base_0, uint n_0, float u_0)
{
    float x_1 = u_0 * float(n_0);
    uint _S2 = min(uint(x_1), n_0 - 1U);

    uint _S3 = base_0 + 2U * _S2;

#line 453
    uint _S4;

#line 453
    if((x_1 - float(_S2)) < table_0[_S3])
    {

#line 453
        _S4 = _S2;

#line 453
    }
    else
    {

#line 453
        _S4 = (as_type<uint>((table_0[_S3 + 1U])));

#line 453
    }

#line 453
    return _S4;
}


#line 272
void basis_0(float3 n_1, float3 thread* t_0, float3 thread* b_0)
{

#line 272
    float3 a_0;

    if((abs(n_1.x)) > 0.89999997615814209f)
    {

#line 274
        a_0 = float3(0.0f, 1.0f, 0.0f);

#line 274
    }
    else
    {

#line 274
        a_0 = float3(1.0f, 0.0f, 0.0f);

#line 274
    }
    float3 _S5 = normalize(cross(n_1, a_0));

#line 275
    *b_0 = _S5;
    *t_0 = cross(_S5, n_1);
    return;
}


#line 327 "shaders/include/vcm_core.slang"
bool vcmGuideEnabled_0(KernelContext_0 thread* kernelContext_4)
{

#line 327
    return (kernelContext_4->vcmParams_0[int(3)] & 8U) != 0U;
}


#line 87
float4 vcmLoadCaster_0(uint ci_0, KernelContext_0 thread* kernelContext_5)
{
    uint o_0 = kernelContext_5->vcmParams_0[int(19)] + ci_0 * 4U;
    return float4(kernelContext_5->vcmLightWeights_0[o_0], kernelContext_5->vcmLightWeights_0[o_0 + 1U], kernelContext_5->vcmLightWeights_0[o_0 + 2U], kernelContext_5->vcmLightWeights_0[o_0 + 3U]);
}


#line 1170
float2 vcmConcentricDisk_0(float u1_0, float u2_0)
{
    float r_0 = sqrt(u1_0);
    float phi_0 = 6.2831854820251465f * u2_0;
    return float2(r_0 * cos(phi_0), r_0 * sin(phi_0));
}


#line 292
float vcmDirLightPosPdf_0(float3 worldPos_0, float3 lightDir_0, KernelContext_0 thread* kernelContext_6)
{

#line 292
    float _S6 = vpf_0(4U, kernelContext_6);

#line 292
    float _S7 = vpf_0(5U, kernelContext_6);

#line 292
    float _S8 = vpf_0(6U, kernelContext_6);

    float3 sceneCenter_0 = float3(_S6, _S7, _S8);

#line 294
    float _S9 = vpf_0(7U, kernelContext_6);

    float fullDiskPdf_0 = 1.0f / (3.1415927410125732f * _S9 * _S9);

#line 296
    bool _S10 = vcmGuideEnabled_0(kernelContext_6);

#line 296
    uint casterCount_0;
    if(_S10)
    {

#line 297
        casterCount_0 = kernelContext_6->vcmParams_0[int(20)];

#line 297
    }
    else
    {

#line 297
        casterCount_0 = 0U;

#line 297
    }
    if(casterCount_0 == 0U)
    {

#line 299
        return fullDiskPdf_0;
    }
    float3 dScene_0 = worldPos_0 - sceneCenter_0;
    float3 perpScene_0 = dScene_0 - lightDir_0 * float3(dot(dScene_0, lightDir_0)) ;

#line 302
    float pdf_0;
    if((dot(perpScene_0, perpScene_0)) <= (_S9 * _S9))
    {

#line 303
        pdf_0 = 0.5f * fullDiskPdf_0;

#line 303
    }
    else
    {

#line 303
        pdf_0 = 0.0f;

#line 303
    }

#line 303
    uint ci_1 = 0U;

#line 303
    float casterPdfSum_0 = 0.0f;


    for(;;)
    {

#line 306
        if(ci_1 < casterCount_0)
        {
        }
        else
        {

#line 306
            break;
        }

#line 306
        float4 _S11 = vcmLoadCaster_0(ci_1, kernelContext_6);


        float3 dC_0 = worldPos_0 - _S11.xyz;
        float3 perpC_0 = dC_0 - lightDir_0 * float3(dot(dC_0, lightDir_0)) ;
        float _S12 = _S11.w;

#line 311
        if((dot(perpC_0, perpC_0)) <= (_S12 * _S12))
        {

#line 311
            casterPdfSum_0 = casterPdfSum_0 + 1.0f / (3.1415927410125732f * _S12 * _S12);

#line 311
        }

#line 306
        ci_1 = ci_1 + 1U;

#line 306
    }

#line 315
    return pdf_0 + 0.5f * (casterPdfSum_0 / float(casterCount_0));
}


#line 331
float vcmMis_0(float x_2)
{

#line 331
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


#line 213
float vcmSpotLightDirPdf_0(float3 lightPos_0, float3 spotAxis_0, float cosOuter_0, float3 dir_1, KernelContext_0 thread* kernelContext_7)
{

    if((dot(spotAxis_0, dir_1)) < cosOuter_0)
    {

#line 217
        return 0.0f;
    }

#line 218
    float unifPdf_0 = 1.0f / (6.2831854820251465f * max(1.0f - cosOuter_0, 9.9999997473787516e-06f));

#line 218
    bool _S13 = vcmGuideEnabled_0(kernelContext_7);

#line 218
    uint casterCount_1;
    if(_S13)
    {

#line 219
        casterCount_1 = kernelContext_7->vcmParams_0[int(20)];

#line 219
    }
    else
    {

#line 219
        casterCount_1 = 0U;

#line 219
    }
    if(casterCount_1 == 0U)
    {

#line 221
        return unifPdf_0;
    }

#line 221
    uint ci_2 = 0U;

#line 221
    float casterPdfSum_1 = 0.0f;


    for(;;)
    {

#line 224
        if(ci_2 < casterCount_1)
        {
        }
        else
        {

#line 224
            break;
        }

#line 224
        float4 _S14 = vcmLoadCaster_0(ci_2, kernelContext_7);


        float3 toC_0 = _S14.xyz - lightPos_0;
        float d2_0 = dot(toC_0, toC_0);
        float _S15 = _S14.w;

#line 229
        float r2_0 = _S15 * _S15;
        if(d2_0 <= (r2_0 * 1.0399999618530273f))
        {

#line 230
            casterPdfSum_1 = casterPdfSum_1 + unifPdf_0;

#line 230
        }
        else
        {

#line 237
            float cosMax_0 = sqrt(max(0.0f, 1.0f - r2_0 / d2_0));

#line 237
            float casterPdfSum_2;
            if((dot(dir_1, toC_0 / float3(sqrt(d2_0)) )) >= cosMax_0)
            {

#line 238
                casterPdfSum_2 = casterPdfSum_1 + 1.0f / (6.2831854820251465f * max(1.0f - cosMax_0, 9.99999997475242708e-07f));

#line 238
            }
            else
            {

#line 238
                casterPdfSum_2 = casterPdfSum_1;

#line 238
            }

#line 238
            casterPdfSum_1 = casterPdfSum_2;

#line 230
        }

#line 224
        ci_2 = ci_2 + 1U;

#line 224
    }

#line 242
    return 0.5f * unifPdf_0 + 0.5f * (casterPdfSum_1 / float(casterCount_1));
}

float3 vcmSpotLightSampleDir_0(float3 lightPos_1, float3 spotAxis_1, float cosOuter_1, Rng_0 thread* rng_0, float thread* pdfDir_0, KernelContext_0 thread* kernelContext_8)
{

#line 245
    bool _S16 = vcmGuideEnabled_0(kernelContext_8);

#line 245
    uint casterCount_2;

    if(_S16)
    {

#line 247
        casterCount_2 = kernelContext_8->vcmParams_0[int(20)];

#line 247
    }
    else
    {

#line 247
        casterCount_2 = 0U;

#line 247
    }

#line 247
    bool _S17;

    if(casterCount_2 == 0U)
    {

#line 249
        _S17 = true;

#line 249
    }
    else
    {

#line 249
        float _S18 = Rng_next_0(rng_0);

#line 249
        _S17 = _S18 < 0.5f;

#line 249
    }

#line 249
    float3 dir_2;

#line 249
    if(_S17)
    {
        float _S19 = Rng_next_0(rng_0);

#line 251
        float cosT_0 = mix(cosOuter_1, 1.0f, _S19);
        float sinT_0 = sqrt(max(0.0f, 1.0f - cosT_0 * cosT_0));
        float _S20 = Rng_next_0(rng_0);

#line 253
        float phi_3 = 6.2831854820251465f * _S20;
        thread float3 lt_0;

#line 254
        thread float3 lb_0;
        basis_0(spotAxis_1, &lt_0, &lb_0);

#line 255
        dir_2 = normalize(lt_0 * float3((cos(phi_3) * sinT_0))  + lb_0 * float3((sin(phi_3) * sinT_0))  + spotAxis_1 * float3(cosT_0) );

#line 249
    }
    else
    {

#line 260
        float _S21 = Rng_next_0(rng_0);

#line 260
        float4 _S22 = vcmLoadCaster_0(min(uint(_S21 * float(casterCount_2)), casterCount_2 - 1U), kernelContext_8);

        float3 toC_1 = _S22.xyz - lightPos_1;
        float d2_1 = dot(toC_1, toC_1);
        float _S23 = _S22.w;

#line 264
        float r2_1 = _S23 * _S23;
        if(d2_1 <= (r2_1 * 1.0399999618530273f))
        {
            float _S24 = Rng_next_0(rng_0);

#line 267
            float cosT_1 = mix(cosOuter_1, 1.0f, _S24);
            float sinT_1 = sqrt(max(0.0f, 1.0f - cosT_1 * cosT_1));
            float _S25 = Rng_next_0(rng_0);

#line 269
            float phi_4 = 6.2831854820251465f * _S25;
            thread float3 lt_1;

#line 270
            thread float3 lb_1;
            basis_0(spotAxis_1, &lt_1, &lb_1);

#line 271
            dir_2 = normalize(lt_1 * float3((cos(phi_4) * sinT_1))  + lb_1 * float3((sin(phi_4) * sinT_1))  + spotAxis_1 * float3(cosT_1) );

#line 265
        }
        else
        {

#line 277
            float3 axis_0 = toC_1 / float3(sqrt(d2_1)) ;
            float cosMax_1 = sqrt(max(0.0f, 1.0f - r2_1 / d2_1));
            float _S26 = Rng_next_0(rng_0);

#line 279
            float cosT_2 = mix(cosMax_1, 1.0f, _S26);
            float sinT_2 = sqrt(max(0.0f, 1.0f - cosT_2 * cosT_2));
            float _S27 = Rng_next_0(rng_0);

#line 281
            float phi_5 = 6.2831854820251465f * _S27;
            thread float3 lt_2;

#line 282
            thread float3 lb_2;
            basis_0(axis_0, &lt_2, &lb_2);

#line 283
            dir_2 = normalize(lt_2 * float3((cos(phi_5) * sinT_2))  + lb_2 * float3((sin(phi_5) * sinT_2))  + axis_0 * float3(cosT_2) );

#line 265
        }

#line 249
    }

#line 249
    float _S28 = vcmSpotLightDirPdf_0(lightPos_1, spotAxis_1, cosOuter_1, dir_2, kernelContext_8);

#line 287
    *pdfDir_0 = _S28;
    return dir_2;
}


#line 348 "shaders/include/pt_core.slang"
float iesFactor_0(uint po_0, float3 d_0, KernelContext_0 thread* kernelContext_9)
{
    float _S29 = dot(d_0, float3((as_type<float>((kernelContext_9->lights_0[po_0]))), (as_type<float>((kernelContext_9->lights_0[po_0 + 1U]))), (as_type<float>((kernelContext_9->lights_0[po_0 + 2U])))));
    float _S30 = dot(d_0, float3((as_type<float>((kernelContext_9->lights_0[po_0 + 3U]))), (as_type<float>((kernelContext_9->lights_0[po_0 + 4U]))), (as_type<float>((kernelContext_9->lights_0[po_0 + 5U])))));

    float th_0 = degrees_0(acos(clamp(- dot(d_0, float3((as_type<float>((kernelContext_9->lights_0[po_0 + 6U]))), (as_type<float>((kernelContext_9->lights_0[po_0 + 7U]))), (as_type<float>((kernelContext_9->lights_0[po_0 + 8U]))))), -1.0f, 1.0f)));

#line 353
    float ph_0;
    if((abs(_S29) + abs(_S30)) > 1.00000001168609742e-07f)
    {

#line 354
        ph_0 = degrees_0(atan2(_S30, _S29));

#line 354
    }
    else
    {

#line 354
        ph_0 = 0.0f;

#line 354
    }
    if(ph_0 < 0.0f)
    {

#line 355
        ph_0 = ph_0 + 360.0f;

#line 355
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


#line 94
float vcmPointLightDirPdf_0(uint li_0, float3 lightPos_2, float3 dir_3, KernelContext_0 thread* kernelContext_11)
{

#line 94
    bool _S35 = vcmGuideEnabled_0(kernelContext_11);

#line 94
    uint casterCount_3;

    if(_S35)
    {

#line 96
        casterCount_3 = kernelContext_11->vcmParams_0[int(20)];

#line 96
    }
    else
    {

#line 96
        casterCount_3 = 0U;

#line 96
    }
    uint slot_0 = li_0 & 15U;

#line 97
    uint _S36 = vcmGuideReadBase_0(kernelContext_11);

#line 97
    bool _S37 = vcmGuideEnabled_0(kernelContext_11);

#line 97
    bool _S38;

    if(_S37)
    {

#line 99
        _S38 = slot_0 < 14U;

#line 99
    }
    else
    {

#line 99
        _S38 = false;

#line 99
    }

#line 99
    uint histTotal_0;

#line 99
    if(_S38)
    {

#line 99
        histTotal_0 = *(kernelContext_11->vcmGuideHist_0+(_S36 + 4096U + slot_0));

#line 99
    }
    else
    {

#line 99
        histTotal_0 = 0U;

#line 99
    }
    bool hasCasters_0 = casterCount_3 > 0U;
    bool hasHist_0 = histTotal_0 >= 64U;
    if(!hasCasters_0)
    {

#line 102
        _S38 = !hasHist_0;

#line 102
    }
    else
    {

#line 102
        _S38 = false;

#line 102
    }

#line 102
    if(_S38)
    {

#line 103
        return 0.07957746833562851f;
    }

#line 103
    float wCaster_0;

    if(hasCasters_0)
    {

#line 105
        wCaster_0 = 0.5f;

#line 105
    }
    else
    {

#line 105
        wCaster_0 = 0.0f;

#line 105
    }

#line 105
    float wHist_0;
    if(hasHist_0)
    {

#line 106
        if(hasCasters_0)
        {

#line 106
            wHist_0 = 0.25f;

#line 106
        }
        else
        {

#line 106
            wHist_0 = 0.40000000596046448f;

#line 106
        }

#line 106
    }
    else
    {

#line 106
        wHist_0 = 0.0f;

#line 106
    }


    float pdf_1 = (1.0f - wCaster_0 - wHist_0) * 0.07957746833562851f;

#line 109
    float pdf_2;
    if(hasCasters_0)
    {

#line 110
        uint ci_3 = 0U;

#line 110
        pdf_2 = 0.0f;


        for(;;)
        {

#line 113
            if(ci_3 < casterCount_3)
            {
            }
            else
            {

#line 113
                break;
            }

#line 113
            float4 _S39 = vcmLoadCaster_0(ci_3, kernelContext_11);


            float3 toC_2 = _S39.xyz - lightPos_2;
            float d2_2 = dot(toC_2, toC_2);
            float _S40 = _S39.w;

#line 118
            float r2_2 = _S40 * _S40;
            if(d2_2 <= (r2_2 * 1.0399999618530273f))
            {

#line 119
                pdf_2 = pdf_2 + 0.07957746833562851f;

#line 119
            }
            else
            {

#line 126
                float cosMax_2 = sqrt(max(0.0f, 1.0f - r2_2 / d2_2));

#line 126
                float casterPdfSum_3;
                if((dot(dir_3, toC_2 / float3(sqrt(d2_2)) )) >= cosMax_2)
                {

#line 127
                    casterPdfSum_3 = pdf_2 + 1.0f / (6.2831854820251465f * max(1.0f - cosMax_2, 9.99999997475242708e-07f));

#line 127
                }
                else
                {

#line 127
                    casterPdfSum_3 = pdf_2;

#line 127
                }

#line 127
                pdf_2 = casterPdfSum_3;

#line 119
            }

#line 113
            ci_3 = ci_3 + 1U;

#line 113
        }

#line 113
        pdf_2 = pdf_1 + wCaster_0 * (pdf_2 / float(casterCount_3));

#line 110
    }
    else
    {

#line 110
        pdf_2 = pdf_1;

#line 110
    }

#line 133
    if(hasHist_0)
    {

#line 133
        pdf_2 = pdf_2 + wHist_0 * (float(*(kernelContext_11->vcmGuideHist_0+(_S36 + slot_0 * 256U + vcmDirToGuideBin_0(dir_3)))) / float(histTotal_0)) * 20.371831893920898f;

#line 133
    }

#line 139
    return pdf_2;
}

float3 vcmPointLightSampleDir_0(uint li_1, float3 lightPos_3, Rng_0 thread* rng_1, float thread* pdfDir_1, KernelContext_0 thread* kernelContext_12)
{

#line 142
    uint chosen_0;

#line 142
    bool _S41 = vcmGuideEnabled_0(kernelContext_12);

#line 142
    uint casterCount_4;

    if(_S41)
    {

#line 144
        casterCount_4 = kernelContext_12->vcmParams_0[int(20)];

#line 144
    }
    else
    {

#line 144
        casterCount_4 = 0U;

#line 144
    }
    uint slot_1 = li_1 & 15U;

#line 145
    uint _S42 = vcmGuideReadBase_0(kernelContext_12);

#line 145
    bool _S43 = vcmGuideEnabled_0(kernelContext_12);

#line 145
    bool _S44;

    if(_S43)
    {

#line 147
        _S44 = slot_1 < 14U;

#line 147
    }
    else
    {

#line 147
        _S44 = false;

#line 147
    }

#line 147
    uint histTotal_1;

#line 147
    if(_S44)
    {

#line 147
        histTotal_1 = *(kernelContext_12->vcmGuideHist_0+(_S42 + 4096U + slot_1));

#line 147
    }
    else
    {

#line 147
        histTotal_1 = 0U;

#line 147
    }
    bool hasCasters_1 = casterCount_4 > 0U;
    bool hasHist_1 = histTotal_1 >= 64U;

#line 149
    float wCaster_1;

    if(hasCasters_1)
    {

#line 151
        wCaster_1 = 0.5f;

#line 151
    }
    else
    {

#line 151
        wCaster_1 = 0.0f;

#line 151
    }

#line 151
    float wHist_1;
    if(hasHist_1)
    {

#line 152
        if(hasCasters_1)
        {

#line 152
            wHist_1 = 0.25f;

#line 152
        }
        else
        {

#line 152
            wHist_1 = 0.40000000596046448f;

#line 152
        }

#line 152
    }
    else
    {

#line 152
        wHist_1 = 0.0f;

#line 152
    }
    float wUnif_0 = 1.0f - wCaster_1 - wHist_1;


    float uMix_0 = Rng_next_0(rng_1);
    if(uMix_0 < wUnif_0)
    {

#line 157
        _S44 = true;

#line 157
    }
    else
    {

#line 157
        if(!hasCasters_1)
        {

#line 157
            _S44 = !hasHist_1;

#line 157
        }
        else
        {

#line 157
            _S44 = false;

#line 157
        }

#line 157
    }

#line 157
    float3 dir_4;

#line 157
    if(_S44)
    {
        float _S45 = Rng_next_0(rng_1);

#line 159
        float cosT_4 = 1.0f - 2.0f * _S45;
        float sinT_4 = sqrt(max(0.0f, 1.0f - cosT_4 * cosT_4));
        float _S46 = Rng_next_0(rng_1);

#line 161
        float phi_7 = 6.2831854820251465f * _S46;

#line 161
        dir_4 = float3(sinT_4 * cos(phi_7), cosT_4, sinT_4 * sin(phi_7));

#line 157
    }
    else
    {

#line 164
        if(uMix_0 < (wUnif_0 + wCaster_1))
        {
            float _S47 = Rng_next_0(rng_1);

#line 166
            float4 _S48 = vcmLoadCaster_0(min(uint(_S47 * float(casterCount_4)), casterCount_4 - 1U), kernelContext_12);

            float3 toC_3 = _S48.xyz - lightPos_3;
            float d2_3 = dot(toC_3, toC_3);
            float _S49 = _S48.w;

#line 170
            float r2_3 = _S49 * _S49;
            if(d2_3 <= (r2_3 * 1.0399999618530273f))
            {
                float _S50 = Rng_next_0(rng_1);

#line 173
                float cosT_5 = 1.0f - 2.0f * _S50;
                float sinT_5 = sqrt(max(0.0f, 1.0f - cosT_5 * cosT_5));
                float _S51 = Rng_next_0(rng_1);

#line 175
                float phi_8 = 6.2831854820251465f * _S51;

#line 175
                dir_4 = float3(sinT_5 * cos(phi_8), cosT_5, sinT_5 * sin(phi_8));

#line 171
            }
            else
            {

#line 181
                float3 axis_1 = toC_3 / float3(sqrt(d2_3)) ;
                float cosMax_3 = sqrt(max(0.0f, 1.0f - r2_3 / d2_3));
                float _S52 = Rng_next_0(rng_1);

#line 183
                float cosT_6 = mix(cosMax_3, 1.0f, _S52);
                float sinT_6 = sqrt(max(0.0f, 1.0f - cosT_6 * cosT_6));
                float _S53 = Rng_next_0(rng_1);

#line 185
                float phi_9 = 6.2831854820251465f * _S53;
                thread float3 lt_3;

#line 186
                thread float3 lb_3;
                basis_0(axis_1, &lt_3, &lb_3);

#line 187
                dir_4 = normalize(lt_3 * float3((cos(phi_9) * sinT_6))  + lb_3 * float3((sin(phi_9) * sinT_6))  + axis_1 * float3(cosT_6) );

#line 171
            }

#line 164
        }
        else
        {

#line 193
            float _S54 = Rng_next_0(rng_1);

#line 193
            uint _S55 = min(uint(_S54 * float(histTotal_1)), histTotal_1 - 1U);


            uint _S56 = _S42 + slot_1 * 256U;

#line 196
            uint bi_0 = 0U;

#line 196
            uint acc_0 = 0U;
            for(;;)
            {

#line 197
                if(bi_0 < 256U)
                {
                }
                else
                {

#line 197
                    chosen_0 = 0U;

#line 197
                    break;
                }
                uint acc_1 = acc_0 + *(kernelContext_12->vcmGuideHist_0+(_S56 + bi_0));
                if(acc_1 > _S55)
                {

#line 200
                    chosen_0 = bi_0;


                    break;
                }

#line 197
                bi_0 = bi_0 + 1U;

#line 197
                acc_0 = acc_1;

#line 197
            }

#line 206
            float _S57 = Rng_next_0(rng_1);

#line 206
            float _S58 = Rng_next_0(rng_1);

#line 206
            dir_4 = vcmSampleGuideBinDir_0(chosen_0, _S57, _S58);

#line 164
        }

#line 157
    }

#line 157
    float _S59 = vcmPointLightDirPdf_0(li_1, lightPos_3, dir_4, kernelContext_12);

#line 208
    *pdfDir_1 = _S59;
    return dir_4;
}


#line 218 "shaders/include/pt_core.slang"
float3 cosineLocal_0(float u1_2, float u2_2)
{
    float r_1 = sqrt(u1_2);
    float phi_10 = 6.2831854820251465f * u2_2;
    return float3(r_1 * cos(phi_10), r_1 * sin(phi_10), sqrt(max(0.0f, 1.0f - u1_2)));
}


#line 320
uint emitterLightGroup_0(float packed_0)
{

#line 320
    return uint(floor(max(packed_0, 0.0f) * 0.5f)) & 7U;
}


#line 321
float emitterSpreadCos_0(float packed_1)
{

#line 321
    return packed_1 - float(emitterLightGroup_0(packed_1) * 2U);
}

float areaSpreadFactor_0(float cosOut_0, float packed_2)
{
    float cosHalf_0 = emitterSpreadCos_0(packed_2);
    if(cosHalf_0 <= 0.0f)
    {

#line 328
        return 1.0f;
    }

#line 329
    if(cosOut_0 <= cosHalf_0)
    {

#line 330
        return 0.0f;
    }

    return saturate((cosOut_0 - cosHalf_0) / max(1.0f - cosHalf_0, 9.9999997473787516e-05f)) * (1.0f / max(1.0f - cosHalf_0 * cosHalf_0, 9.9999997473787516e-05f));
}


#line 127
float pf_0(uint i_1, KernelContext_0 thread* kernelContext_13)
{

#line 127
    return (as_type<float>((kernelContext_13->params_0[i_1])));
}


#line 390
float3 envTexel_0(uint i_2, uint j_0, KernelContext_0 thread* kernelContext_14)
{
    uint o_1 = 3U * (j_0 * kernelContext_14->params_0[int(24)] + i_2);
    return float3(kernelContext_14->envPixels_0[o_1], kernelContext_14->envPixels_0[o_1 + 1U], kernelContext_14->envPixels_0[o_1 + 2U]);
}


#line 303
float lum_0(float3 c_0)
{

#line 303
    return dot(c_0, float3(0.2125999927520752f, 0.71520000696182251f, 0.072200000286102295f));
}


#line 456
float3 envSample_0(float u1_3, float u2_3, float u3_0, float u4_0, float thread* pdf_3, float3 thread* le_0, KernelContext_0 thread* kernelContext_15)
{
    uint w_1 = kernelContext_15->params_0[int(24)];
    uint h_0 = kernelContext_15->params_0[int(25)];
    uint j_1 = sampleAlias_0(kernelContext_15->envMarginal_0, 0U, h_0, u1_3);
    uint i_3 = sampleAlias_0(kernelContext_15->envCond_0, j_1 * w_1 * 2U, w_1, u2_3);
    float phi_11 = ((float(i_3) + u3_0) / float(w_1) - 0.5f) * 2.0f * 3.1415927410125732f;
    float theta_0 = (float(j_1) + u4_0) / float(h_0) * 3.1415927410125732f;
    float st_0 = sin(theta_0);

#line 464
    float3 _S60 = envTexel_0(i_3, j_1, kernelContext_15);
    *le_0 = _S60;
    float _S61 = lum_0(_S60);

#line 466
    float _S62 = pf_0(26U, kernelContext_15);

#line 466
    *pdf_3 = _S61 * _S62;
    return float3(st_0 * sin(phi_11), cos(theta_0), - st_0 * cos(phi_11));
}


#line 403 "shaders/include/vcm_core.slang"
struct VcmMisState_0
{
    float dVCM_0;
    float dVC_0;
    float dVM_0;
};


#line 1156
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


#line 1202
VcmLightEmission_0 vcmSampleLightEmission_0(Rng_0 thread* rng_2, KernelContext_0 thread* kernelContext_16)
{
    float3 _S63 = float3(0.0f) ;

#line 1204
    VcmMisState_0 _S64 = { 0.0f, 0.0f, 0.0f };

#line 1204
    thread VcmLightEmission_0 em_0;

#line 1204
    (&em_0)->valid_0 = false;

#line 1204
    (&em_0)->org_0 = _S63;

#line 1204
    (&em_0)->dir_5 = _S63;

#line 1204
    (&em_0)->thr_0 = _S63;

#line 1204
    (&em_0)->mis_0 = _S64;

#line 1204
    (&em_0)->isFinite_0 = false;

#line 1204
    (&em_0)->isDelta_0 = false;

#line 1204
    (&em_0)->lightLinkMask_0 = 0U;

#line 1204
    (&em_0)->guideKey_0 = 0U;

#line 1204
    float _S65 = vpf_0(13U, kernelContext_16);

#line 1204
    float _S66 = vpf_0(14U, kernelContext_16);

#line 1204
    float _S67 = vpf_0(15U, kernelContext_16);

#line 1204
    float _S68 = vpf_0(12U, kernelContext_16);

#line 1209
    float _S69 = _S65 + _S66;

#line 1209
    if((_S69 + _S67) <= 0.0f)
    {

#line 1210
        return em_0;
    }
    float uCat_0 = Rng_next_0(rng_2);
    uint realLights_0 = kernelContext_16->vcmParams_0[int(16)];
    uint emitterCount_0 = kernelContext_16->params_0[int(23)];

#line 1214
    float _S70 = vpf_0(4U, kernelContext_16);

#line 1214
    float _S71 = vpf_0(5U, kernelContext_16);

#line 1214
    float _S72 = vpf_0(6U, kernelContext_16);
    float3 sceneCenter_1 = float3(_S70, _S71, _S72);

#line 1215
    float _S73 = vpf_0(7U, kernelContext_16);

#line 1215
    bool hasBg_0;


    if(realLights_0 > 0U)
    {

#line 1218
        hasBg_0 = uCat_0 < _S65;

#line 1218
    }
    else
    {

#line 1218
        hasBg_0 = false;

#line 1218
    }

#line 1218
    float3 orgPos_0;

#line 1218
    float att2_0;

#line 1218
    if(hasBg_0)
    {

        float _S74 = Rng_next_0(rng_2);

#line 1221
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

#line 1236
            thread float3 lb_4;
            basis_0(dir_6, &lt_4, &lb_4);

#line 1237
            bool _S75 = vcmGuideEnabled_0(kernelContext_16);

#line 1237
            uint casterCount_5;
            if(_S75)
            {

#line 1238
                casterCount_5 = kernelContext_16->vcmParams_0[int(20)];

#line 1238
            }
            else
            {

#line 1238
                casterCount_5 = 0U;

#line 1238
            }

            if(casterCount_5 > 0U)
            {

#line 1240
                float _S76 = Rng_next_0(rng_2);

#line 1240
                hasBg_0 = _S76 < 0.5f;

#line 1240
            }
            else
            {

#line 1240
                hasBg_0 = false;

#line 1240
            }

#line 1240
            if(hasBg_0)
            {
                float _S77 = Rng_next_0(rng_2);

#line 1242
                float4 _S78 = vcmLoadCaster_0(min(uint(_S77 * float(casterCount_5)), casterCount_5 - 1U), kernelContext_16);

                float _S79 = Rng_next_0(rng_2);

#line 1244
                float _S80 = Rng_next_0(rng_2);

#line 1244
                float _S81 = _S78.w;

#line 1244
                float2 disk_0 = vcmConcentricDisk_0(_S79, _S80) * float2(_S81) ;

                float3 _S82 = _S78.xyz;

#line 1246
                orgPos_0 = _S82 - dir_6 * float3((max(_S73, length(_S82 - sceneCenter_1) + _S81) + 0.10000000149011612f))  + lt_4 * float3(disk_0.x)  + lb_4 * float3(disk_0.y) ;

#line 1240
            }
            else
            {

#line 1251
                float _S83 = Rng_next_0(rng_2);

#line 1251
                float _S84 = Rng_next_0(rng_2);

#line 1251
                float2 disk_1 = vcmConcentricDisk_0(_S83, _S84) * float2(_S73) ;

#line 1251
                orgPos_0 = sceneCenter_1 - dir_6 * float3(_S73)  + lt_4 * float3(disk_1.x)  + lb_4 * float3(disk_1.y) ;

#line 1240
            }

#line 1240
            float _S85 = vcmDirLightPosPdf_0(orgPos_0, dir_6, kernelContext_16);

#line 1255
            float emissionPdfW_0 = lightPickProb_0 * _S85;



            (&em_0)->valid_0 = emissionPdfW_0 > 9.999999960041972e-13f;
            (&em_0)->org_0 = orgPos_0;
            (&em_0)->dir_5 = dir_6;
            float _S86 = max(emissionPdfW_0, 9.999999960041972e-13f);

#line 1262
            (&em_0)->thr_0 = col_0 / float3(_S86) ;
            (&em_0)->isFinite_0 = false;
            (&(&em_0)->mis_0)->dVCM_0 = vcmMis_0(1.0f / _S86);
            (&(&em_0)->mis_0)->dVC_0 = 0.0f;
            (&(&em_0)->mis_0)->dVM_0 = 0.0f;
            (&em_0)->guideKey_0 = ((li_2 & 15U) << 16U) | (vcmDirToGuideBin_0(dir_6));

#line 1231
        }
        else
        {

#line 1269
            if(kind_0 == 2U)
            {

                float3 axis_2 = normalize(float3((as_type<float>((kernelContext_16->lights_0[o_2 + 8U]))), (as_type<float>((kernelContext_16->lights_0[o_2 + 9U]))), (as_type<float>((kernelContext_16->lights_0[o_2 + 10U])))));
                float scale_0 = (as_type<float>((kernelContext_16->lights_0[o_2 + 11U])));
                float offset_0 = (as_type<float>((kernelContext_16->lights_0[o_2 + 12U])));

                thread float pdfDir_2;

#line 1276
                float3 _S87 = vcmSpotLightSampleDir_0(vec_0, axis_2, clamp(- offset_0 / max(scale_0, 9.9999997473787516e-06f), -1.0f, 0.99989998340606689f), rng_2, &pdfDir_2, kernelContext_16);


                float att_0 = saturate(dot(axis_2, _S87) * scale_0 + offset_0);
                float att2_1 = att_0 * att_0;
                uint _S88 = o_2 + 15U;

#line 1281
                if(kernelContext_16->lights_0[_S88] != 0U)
                {

#line 1281
                    float _S89 = iesFactor_0(kernelContext_16->lights_0[_S88] - 1U, _S87, kernelContext_16);

#line 1281
                    att2_0 = att2_1 * _S89;

#line 1281
                }
                else
                {

#line 1281
                    att2_0 = att2_1;

#line 1281
                }

                float emissionPdfW_1 = lightPickProb_0 * pdfDir_2;


                if(att2_0 > 0.0f)
                {

#line 1286
                    hasBg_0 = emissionPdfW_1 > 9.999999960041972e-13f;

#line 1286
                }
                else
                {

#line 1286
                    hasBg_0 = false;

#line 1286
                }

#line 1286
                (&em_0)->valid_0 = hasBg_0;
                (&em_0)->org_0 = vec_0;
                (&em_0)->dir_5 = _S87;
                float _S90 = max(emissionPdfW_1, 9.999999960041972e-13f);

#line 1289
                (&em_0)->thr_0 = col_0 * float3((att2_0 / _S90)) ;
                (&em_0)->isFinite_0 = true;
                (&(&em_0)->mis_0)->dVCM_0 = vcmMis_0(1.0f / _S90);
                (&(&em_0)->mis_0)->dVC_0 = 0.0f;
                (&(&em_0)->mis_0)->dVM_0 = 0.0f;
                (&em_0)->guideKey_0 = ((li_2 & 15U) << 16U) | (vcmDirToGuideBin_0(_S87));

#line 1269
            }
            else
            {

#line 1300
                thread float pdfDir_3;

#line 1300
                float3 _S91 = vcmPointLightSampleDir_0(li_2, vec_0, rng_2, &pdfDir_3, kernelContext_16);

                uint _S92 = o_2 + 15U;

#line 1302
                if(kernelContext_16->lights_0[_S92] != 0U)
                {

#line 1302
                    float _S93 = iesFactor_0(kernelContext_16->lights_0[_S92] - 1U, _S91, kernelContext_16);

#line 1302
                    att2_0 = _S93;

#line 1302
                }
                else
                {

#line 1302
                    att2_0 = 1.0f;

#line 1302
                }
                float emissionPdfW_2 = lightPickProb_0 * pdfDir_3;


                if(att2_0 > 0.0f)
                {

#line 1306
                    hasBg_0 = emissionPdfW_2 > 9.999999960041972e-13f;

#line 1306
                }
                else
                {

#line 1306
                    hasBg_0 = false;

#line 1306
                }

#line 1306
                (&em_0)->valid_0 = hasBg_0;
                (&em_0)->org_0 = vec_0;
                (&em_0)->dir_5 = _S91;
                float _S94 = max(emissionPdfW_2, 9.999999960041972e-13f);

#line 1309
                (&em_0)->thr_0 = col_0 * float3((att2_0 / _S94)) ;
                (&em_0)->isFinite_0 = true;
                (&(&em_0)->mis_0)->dVCM_0 = vcmMis_0(1.0f / _S94);
                (&(&em_0)->mis_0)->dVC_0 = 0.0f;
                (&(&em_0)->mis_0)->dVM_0 = 0.0f;
                (&em_0)->guideKey_0 = ((li_2 & 15U) << 16U) | (vcmDirToGuideBin_0(_S91));

#line 1269
            }

#line 1231
        }

#line 1218
    }
    else
    {

#line 1317
        bool _S95 = emitterCount_0 > 0U;

#line 1317
        if(_S95)
        {

#line 1317
            hasBg_0 = uCat_0 < _S69;

#line 1317
        }
        else
        {

#line 1317
            hasBg_0 = false;

#line 1317
        }

#line 1317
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

#line 1327
                hasBg_0 = true;

#line 1327
            }
            else
            {

#line 1327
                hasBg_0 = selPdf_0 <= 0.0f;

#line 1327
            }

#line 1327
            if(hasBg_0)
            {

#line 1328
                return em_0;
            }
            float _S97 = Rng_next_0(rng_2);

#line 1330
            float su_0 = sqrt(_S97);
            float ub_0 = Rng_next_0(rng_2);
            float3 pos_0 = a_1 * float3((1.0f - su_0))  + b_1 * float3((su_0 * (1.0f - ub_0)))  + c_1 * float3((su_0 * ub_0)) ;
            float3 nLight_0 = normalize(cross(b_1 - a_1, c_1 - a_1));

            float _S98 = Rng_next_0(rng_2);

#line 1335
            if(_S98 < 0.5f)
            {

#line 1335
                orgPos_0 = - nLight_0;

#line 1335
            }
            else
            {

#line 1335
                orgPos_0 = nLight_0;

#line 1335
            }

            thread float3 lt_5;

#line 1337
            thread float3 lb_5;
            basis_0(orgPos_0, &lt_5, &lb_5);
            float _S99 = Rng_next_0(rng_2);

#line 1339
            float _S100 = Rng_next_0(rng_2);

#line 1339
            float3 dLoc_0 = cosineLocal_0(_S99, _S100);
            float _S101 = dLoc_0.z;

#line 1340
            float3 dir_7 = normalize(float3(dLoc_0.x)  * lt_5 + float3(dLoc_0.y)  * lb_5 + float3(_S101)  * orgPos_0);
            float _S102 = max(_S101, 9.9999997473787516e-06f);
            float sp_0 = areaSpreadFactor_0(_S102, kernelContext_16->emitters_0[e_0 + 15U]);
            if(sp_0 <= 0.0f)
            {

#line 1344
                return em_0;
            }
            float3 le_1 = float3(kernelContext_16->emitters_0[e_0 + 9U], kernelContext_16->emitters_0[e_0 + 10U], kernelContext_16->emitters_0[e_0 + 11U]) * float3(sp_0) ;


            float emissionPdfW_3 = _S66 * selPdf_0 / area_0 * (0.5f * _S102 / 3.1415927410125732f);

#line 1349
            float _S103 = pf_0(20U, kernelContext_16);

#line 1349
            float _S104 = pf_0(21U, kernelContext_16);

#line 1349
            float _S105 = pf_0(22U, kernelContext_16);

            float3 sky_0 = float3(_S103, _S104, _S105);
            if(kernelContext_16->params_0[int(24)] > 0U)
            {

#line 1352
                hasBg_0 = true;

#line 1352
            }
            else
            {

#line 1352
                hasBg_0 = any(sky_0 > (float3(0.0f) ));

#line 1352
            }
            if(hasBg_0)
            {

#line 1353
                att2_0 = 0.5f;

#line 1353
            }
            else
            {

#line 1353
                att2_0 = 1.0f;

#line 1353
            }
            float directPdfA_0 = att2_0 * selPdf_0 / area_0;

            (&em_0)->valid_0 = emissionPdfW_3 > 9.999999960041972e-13f;
            (&em_0)->org_0 = pos_0 + orgPos_0 * float3(9.9999997473787516e-05f) ;
            (&em_0)->dir_5 = dir_7;
            float _S106 = max(emissionPdfW_3, 9.999999960041972e-13f);

#line 1359
            (&em_0)->thr_0 = le_1 * float3((_S102 / _S106)) ;
            (&em_0)->isFinite_0 = true;
            (&em_0)->isDelta_0 = false;
            (&em_0)->lightLinkMask_0 = (as_type<uint>((kernelContext_16->emitters_0[e_0 + 14U])));
            (&(&em_0)->mis_0)->dVCM_0 = vcmMis_0(directPdfA_0 / _S106);
            float _S107 = vcmMis_0(_S102 / _S106);

#line 1364
            (&(&em_0)->mis_0)->dVC_0 = _S107;
            (&(&em_0)->mis_0)->dVM_0 = _S107 * _S68;
            (&em_0)->guideKey_0 = 917504U;

#line 1317
        }
        else
        {

#line 1368
            if(_S67 > 0.0f)
            {

#line 1368
                float _S108 = pf_0(20U, kernelContext_16);

#line 1368
                float _S109 = pf_0(21U, kernelContext_16);

#line 1368
                float _S110 = pf_0(22U, kernelContext_16);


                float3 sky_1 = float3(_S108, _S109, _S110);



                thread float pdfDir_4;

#line 1375
                float3 le_2;
                if(kernelContext_16->params_0[int(24)] > 0U)
                {

                    float _S111 = Rng_next_0(rng_2);

#line 1379
                    float _S112 = Rng_next_0(rng_2);

#line 1379
                    float _S113 = Rng_next_0(rng_2);

#line 1379
                    float _S114 = Rng_next_0(rng_2);

#line 1378
                    thread float3 envLe_0;

#line 1378
                    float3 _S115 = envSample_0(_S111, _S112, _S113, _S114, &pdfDir_4, &envLe_0, kernelContext_16);

                    float3 _S116 = envLe_0 + sky_1;

#line 1380
                    orgPos_0 = _S115;

#line 1380
                    le_2 = _S116;

#line 1376
                }
                else
                {

#line 1384
                    float _S117 = Rng_next_0(rng_2);

#line 1384
                    float cosT_7 = 1.0f - 2.0f * _S117;
                    float sinT_7 = sqrt(max(0.0f, 1.0f - cosT_7 * cosT_7));
                    float _S118 = Rng_next_0(rng_2);

#line 1386
                    float phi_12 = 6.2831854820251465f * _S118;
                    float3 _S119 = float3(sinT_7 * cos(phi_12), cosT_7, sinT_7 * sin(phi_12));

                    pdfDir_4 = 0.07957746833562851f;

#line 1389
                    orgPos_0 = _S119;

#line 1389
                    le_2 = sky_1;

#line 1376
                }

#line 1391
                if(pdfDir_4 <= 9.999999960041972e-13f)
                {

#line 1392
                    return em_0;
                }
                float3 dir_8 = - orgPos_0;
                thread float3 lt_6;

#line 1395
                thread float3 lb_6;
                basis_0(dir_8, &lt_6, &lb_6);
                float _S120 = Rng_next_0(rng_2);

#line 1397
                float _S121 = Rng_next_0(rng_2);

#line 1397
                float2 disk_2 = vcmConcentricDisk_0(_S120, _S121) * float2(_S73) ;

                float emissionPdfW_4 = _S67 * pdfDir_4 * (1.0f / (3.1415927410125732f * _S73 * _S73));
                if(_S95)
                {

#line 1400
                    att2_0 = 0.5f;

#line 1400
                }
                else
                {

#line 1400
                    att2_0 = 1.0f;

#line 1400
                }
                float directPdfW_0 = att2_0 * pdfDir_4;

                (&em_0)->valid_0 = emissionPdfW_4 > 9.999999960041972e-13f;
                (&em_0)->org_0 = sceneCenter_1 - dir_8 * float3(_S73)  + lt_6 * float3(disk_2.x)  + lb_6 * float3(disk_2.y) ;
                (&em_0)->dir_5 = dir_8;
                float _S122 = max(emissionPdfW_4, 9.999999960041972e-13f);

#line 1406
                (&em_0)->thr_0 = le_2 / float3(_S122) ;
                (&em_0)->isFinite_0 = false;
                (&em_0)->isDelta_0 = false;
                (&em_0)->lightLinkMask_0 = 4294967295U;
                (&(&em_0)->mis_0)->dVCM_0 = vcmMis_0(directPdfW_0 / _S122);
                float _S123 = vcmMis_0(1.0f / _S122);

#line 1411
                (&(&em_0)->mis_0)->dVC_0 = _S123;
                (&(&em_0)->mis_0)->dVM_0 = _S123 * _S68;
                (&em_0)->guideKey_0 = 983040U;

#line 1368
            }

#line 1317
        }

#line 1218
    }

#line 1416
    return em_0;
}


#line 834 "shaders/include/pt_core.slang"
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


#line 964 "shaders/include/pt_core.slang"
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

#line 973
        bool _S124 = ((&q_0)->next());

#line 973
        if(_S124)
        {
        }
        else
        {

#line 973
            break;
        }

#line 973
    }
    thread Hit_0 h_1;
    uint _S125 = (_slang_committed_intersection_type_to_uint((&q_0)->get_committed_intersection_type()));

#line 975
    bool _S126 = _S125 == 1U;

#line 975
    (&h_1)->hit_0 = _S126;

#line 975
    uint _S127;
    if(_S126)
    {

#line 976
        uint _S128 = ((&q_0)->get_committed_instance_id());

#line 976
        _S127 = _S128;

#line 976
    }
    else
    {

#line 976
        _S127 = 0U;

#line 976
    }

#line 976
    (&h_1)->inst_0 = _S127;
    if((&h_1)->hit_0)
    {

#line 977
        uint _S129 = ((&q_0)->get_committed_primitive_id());

#line 977
        _S127 = _S129;

#line 977
    }
    else
    {

#line 977
        _S127 = 0U;

#line 977
    }

#line 977
    (&h_1)->prim_0 = _S127;

#line 977
    float _S130;
    if((&h_1)->hit_0)
    {

#line 978
        float _S131 = ((&q_0)->get_committed_distance());

#line 978
        _S130 = _S131;

#line 978
    }
    else
    {

#line 978
        _S130 = 0.0f;

#line 978
    }

#line 978
    (&h_1)->t_2 = _S130;

#line 978
    float2 _S132;
    if((&h_1)->hit_0)
    {

#line 979
        float2 _S133 = ((&q_0)->get_committed_triangle_barycentric_coord());

#line 979
        _S132 = _S133;

#line 979
    }
    else
    {

#line 979
        _S132 = float2(0.0f) ;

#line 979
    }

#line 979
    (&h_1)->bary_0 = _S132;
    (&h_1)->hasBary_0 = true;
    return h_1;
}


#line 989
Hit_0 traceClosest_0(float3 org_2, float3 dir_10, KernelContext_0 thread* kernelContext_18)
{

#line 989
    Hit_0 _S134 = traceClosestMasked_0(org_2, dir_10, 0.0f, 1.00000001504746622e+30f, 255U, kernelContext_18);

    return _S134;
}


#line 472
float3 sampleTexture_0(uint tex_0, float2 uv_0, float footprint_0, KernelContext_0 thread* kernelContext_19)
{
    uint ti_0 = tex_0 * 4U;



    float lod_0 = clamp(log2(max(footprint_0 * float(max(kernelContext_19->texInfo_0[ti_0 + 1U], kernelContext_19->texInfo_0[ti_0 + 2U])), 9.99999993922529029e-09f)), 0.0f, float(kernelContext_19->texInfo_0[ti_0 + 3U] - 1U));
    return (((&kernelContext_19->texHeap_0->textures_0)->data_0[tex_0]).sample((kernelContext_19->texHeap_0->linearSampler_0), (uv_0), level((lod_0)))).xyz;
}


#line 728
float opacityAt_0(uint instIdx_0, uint prim_1, float2 bary_1, KernelContext_0 thread* kernelContext_20)
{
    uint _S135 = instIdx_0 * 16U;

#line 730
    uint mi_0 = kernelContext_20->instances_0[_S135 + 2U] * 44U;
    float op_0 = kernelContext_20->materials_0[mi_0 + 22U];
    uint tex_1 = uint(kernelContext_20->materials_0[mi_0 + 23U]);

#line 732
    bool _S136;
    if(tex_1 > 0U)
    {

#line 733
        _S136 = op_0 > 0.0f;

#line 733
    }
    else
    {

#line 733
        _S136 = false;

#line 733
    }

#line 733
    float op_1;

#line 733
    if(_S136)
    {
        uint tri_0 = kernelContext_20->instances_0[_S135 + 1U] + 3U * prim_1;
        uint vo_0 = kernelContext_20->instances_0[_S135];
        float2 uv0_0 = float2(kernelContext_20->uvs_0[8U * (kernelContext_20->indices_0[tri_0] + vo_0)], kernelContext_20->uvs_0[8U * (kernelContext_20->indices_0[tri_0] + vo_0) + 1U]);
        uint _S137 = tri_0 + 1U;
        uint _S138 = tri_0 + 2U;

#line 739
        float3 _S139 = sampleTexture_0(tex_1 - 1U, uv0_0 + float2(bary_1.x)  * (float2(kernelContext_20->uvs_0[8U * (kernelContext_20->indices_0[_S137] + vo_0)], kernelContext_20->uvs_0[8U * (kernelContext_20->indices_0[_S137] + vo_0) + 1U]) - uv0_0) + float2(bary_1.y)  * (float2(kernelContext_20->uvs_0[8U * (kernelContext_20->indices_0[_S138] + vo_0)], kernelContext_20->uvs_0[8U * (kernelContext_20->indices_0[_S138] + vo_0) + 1U]) - uv0_0), 0.0f, kernelContext_20);

#line 739
        op_1 = op_0 * _S139.x;

#line 733
    }
    else
    {

#line 733
        op_1 = op_0;

#line 733
    }

#line 742
    return op_1;
}


#line 316
uint recvMask_0(uint inst_1, KernelContext_0 thread* kernelContext_21)
{

#line 316
    return kernelContext_21->lights_0[kernelContext_21->params_0[int(5)] * 20U + 5888U + 2U * inst_1];
}


#line 791
float3 spectralWeight_0(float u_1)
{
    float lam_0 = 660.0f - 220.0f * u_1;
    float dr_0 = (lam_0 - 615.0f) / 42.0f;
    float dv_0 = (lam_0 - 445.0f) / 16.0f;
    float dg_0 = (lam_0 - 540.0f) / 42.0f;
    float db_0 = (lam_0 - 465.0f) / 40.0f;



    return float3((exp(-0.5f * dr_0 * dr_0) + 0.059999998658895493f * exp(-0.5f * dv_0 * dv_0)) * 2.3958141803741455f, exp(-0.5f * dg_0 * dg_0) * 2.1124515533447266f, exp(-0.5f * db_0 * db_0) * 2.9892928600311279f);
}


#line 157
struct InstXform_0
{
    float4 r0_0;
    float4 r1_0;
    float4 r2_4;
};


#line 171
InstXform_0 loadInstXform_0(uint base_1, KernelContext_0 thread* kernelContext_22)
{
    thread InstXform_0 xf_0;
    (&xf_0)->r0_0 = float4((as_type<float>((kernelContext_22->instances_0[base_1]))), (as_type<float>((kernelContext_22->instances_0[base_1 + 1U]))), (as_type<float>((kernelContext_22->instances_0[base_1 + 2U]))), (as_type<float>((kernelContext_22->instances_0[base_1 + 3U]))));
    (&xf_0)->r1_0 = float4((as_type<float>((kernelContext_22->instances_0[base_1 + 4U]))), (as_type<float>((kernelContext_22->instances_0[base_1 + 5U]))), (as_type<float>((kernelContext_22->instances_0[base_1 + 6U]))), (as_type<float>((kernelContext_22->instances_0[base_1 + 7U]))));
    (&xf_0)->r2_4 = float4((as_type<float>((kernelContext_22->instances_0[base_1 + 8U]))), (as_type<float>((kernelContext_22->instances_0[base_1 + 9U]))), (as_type<float>((kernelContext_22->instances_0[base_1 + 10U]))), (as_type<float>((kernelContext_22->instances_0[base_1 + 11U]))));
    return xf_0;
}


#line 155
float3 vertexPos_0(uint v_1, KernelContext_0 thread* kernelContext_23)
{

#line 155
    uint _S140 = 3U * v_1;

#line 155
    return float3(kernelContext_23->positions_0[_S140], kernelContext_23->positions_0[_S140 + 1U], kernelContext_23->positions_0[_S140 + 2U]);
}


#line 180
float3 xformPoint_0(const InstXform_0 thread* xf_1, float3 p_0)
{
    return float3(dot(xf_1->r0_0.xyz, p_0) + xf_1->r0_0.w, dot(xf_1->r1_0.xyz, p_0) + xf_1->r1_0.w, dot(xf_1->r2_4.xyz, p_0) + xf_1->r2_4.w);
}


#line 49 "shaders/include/terminator.slang"
float3 offsetRayT_0(float3 p_1, float3 ng_0, float rayT_0)
{

    return p_1 + ng_0 * float3(max(max(max(abs(p_1.x), abs(p_1.y)), max(abs(p_1.z), rayT_0)) * 1.9999999494757503e-05f, 9.99999997475242708e-07f)) ;
}


#line 216 "shaders/include/pt_core.slang"
float3 vertexNormal_0(uint v_2, KernelContext_0 thread* kernelContext_24)
{

#line 216
    uint _S141 = 3U * v_2;

#line 216
    return float3(kernelContext_24->vnormals_0[_S141], kernelContext_24->vnormals_0[_S141 + 1U], kernelContext_24->vnormals_0[_S141 + 2U]);
}


#line 164
struct NormalXform_0
{
    float3 c0_0;
    float3 c1_0;
    float3 c2_0;
};


#line 188
NormalXform_0 makeNormalXform_0(const InstXform_0 thread* xf_2)
{
    float3 _S142 = xf_2->r1_0.xyz;

#line 190
    float3 _S143 = xf_2->r2_4.xyz;

#line 190
    float3 c0_1 = cross(_S142, _S143);
    float3 _S144 = xf_2->r0_0.xyz;

#line 191
    float s_1;

#line 191
    if((dot(_S144, c0_1)) < 0.0f)
    {

#line 191
        s_1 = -1.0f;

#line 191
    }
    else
    {

#line 191
        s_1 = 1.0f;

#line 191
    }
    thread NormalXform_0 nx_0;
    (&nx_0)->c0_0 = float3(s_1)  * c0_1;
    (&nx_0)->c1_0 = float3(s_1)  * cross(_S143, _S144);
    (&nx_0)->c2_0 = float3(s_1)  * cross(_S144, _S142);
    return nx_0;
}

float3 xformNormal_0(const NormalXform_0 thread* nx_1, float3 n_2)
{
    return float3(dot(nx_1->c0_0, n_2), dot(nx_1->c1_0, n_2), dot(nx_1->c2_0, n_2));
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
    float3 _S145 = n_3 * float3(rsqrt(l_0)) ;
    return float3(- min(dot(d_1, _S145), 0.0f))  * _S145;
}

float3 shadingPointOffset_0(float3 p_2, float3 p0_0, float3 p1_0, float3 p2_0, float3 n0_0, float3 n1_0, float3 n2_0, float b1_0, float b2_0, float3 ng_1)
{

#line 20
    float3 _S146 = float3((1.0f - b1_0 - b2_0)) ;

#line 20
    float3 _S147 = float3(b1_0) ;

#line 20
    float3 _S148 = float3(b2_0) ;

#line 20
    float s_2;



    if((dot(_S146 * n0_0 + _S147 * n1_0 + _S148 * n2_0, ng_1)) < 0.0f)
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
    return p_2 + _S146 * terminatorLift_0(p_2 - p0_0, float3(s_2)  * n0_0) + _S147 * terminatorLift_0(p_2 - p1_0, float3(s_2)  * n1_0) + _S148 * terminatorLift_0(p_2 - p2_0, float3(s_2)  * n2_0);
}


#line 806 "shaders/include/pt_core.slang"
float dispersiveIor_0(float ior_0, float dispersion_0, float u_2)
{
    float lam_1 = 660.0f - 220.0f * u_2;


    return max(ior_0 + (ior_0 - 1.0f) * 0.05000000074505806f * dispersion_0 * ((1.0f / (lam_1 * lam_1) - 3.35317099597887136e-06f) / 1.91029403140419163e-06f), 1.0f);
}


#line 496 "shaders/include/vcm_core.slang"
struct VcmHitInfo_0
{
    float3 hit_1;
    float3 p_3;
    float3 nOut_0;
    float3 ng_2;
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
    bool outside_0;
    uint instIdx_1;
    uint primIdx_0;
    uint matIdx_0;
    float hitT_0;
};



VcmHitInfo_0 vcmDecodeHit_0(const Hit_0 thread* hq_0, float3 org_3, float3 dir_11, float pathLen_0, float lambdaDisp_0, KernelContext_0 thread* kernelContext_25)
{
    float3 _S149 = float3(0.0f) ;

#line 530
    thread VcmHitInfo_0 hi_0;

#line 530
    (&hi_0)->hit_1 = _S149;

#line 530
    (&hi_0)->p_3 = _S149;

#line 530
    (&hi_0)->nOut_0 = _S149;

#line 530
    (&hi_0)->ng_2 = _S149;

#line 530
    (&hi_0)->n_4 = _S149;

#line 530
    (&hi_0)->T_0 = _S149;

#line 530
    (&hi_0)->B_0 = _S149;

#line 530
    (&hi_0)->albedo_0 = _S149;

#line 530
    (&hi_0)->le_3 = _S149;

#line 530
    (&hi_0)->metallic_0 = 0.0f;

#line 530
    (&hi_0)->rough_0 = 0.0f;

#line 530
    (&hi_0)->alpha_0 = 0.0f;

#line 530
    (&hi_0)->alphaX_0 = 0.0f;

#line 530
    (&hi_0)->alphaY_0 = 0.0f;

#line 530
    (&hi_0)->transmission_0 = 0.0f;

#line 530
    (&hi_0)->ior_1 = 0.0f;

#line 530
    (&hi_0)->dispersion_1 = 0.0f;

#line 530
    (&hi_0)->coat_0 = 0.0f;

#line 530
    (&hi_0)->coatRough_0 = 0.0f;

#line 530
    (&hi_0)->sheenColor_0 = _S149;

#line 530
    (&hi_0)->sheenRough_0 = 0.0f;

#line 530
    (&hi_0)->outside_0 = false;

#line 530
    (&hi_0)->instIdx_1 = 0U;

#line 530
    (&hi_0)->primIdx_0 = 0U;

#line 530
    (&hi_0)->matIdx_0 = 0U;

#line 530
    (&hi_0)->hitT_0 = 0.0f;
    (&hi_0)->instIdx_1 = hq_0->inst_0;
    (&hi_0)->primIdx_0 = hq_0->prim_0;

#line 532
    float _S150 = hq_0->t_2;
    (&hi_0)->hitT_0 = hq_0->t_2;

    uint inst_2 = hq_0->inst_0 * 16U;
    uint tri_1 = kernelContext_25->instances_0[inst_2 + 1U] + 3U * hq_0->prim_0;
    uint vo_1 = kernelContext_25->instances_0[inst_2];
    uint i0_0 = kernelContext_25->indices_0[tri_1] + vo_1;
    uint i1_0 = kernelContext_25->indices_0[tri_1 + 1U] + vo_1;
    uint i2_0 = kernelContext_25->indices_0[tri_1 + 2U] + vo_1;

#line 540
    InstXform_0 _S151 = loadInstXform_0(inst_2 + 4U, kernelContext_25);

#line 540
    float3 _S152 = vertexPos_0(i0_0, kernelContext_25);

#line 540
    thread InstXform_0 _S153 = _S151;

#line 540
    float3 _S154 = xformPoint_0(&_S153, _S152);

#line 540
    float3 _S155 = vertexPos_0(i1_0, kernelContext_25);

#line 540
    thread InstXform_0 _S156 = _S151;

#line 540
    float3 _S157 = xformPoint_0(&_S156, _S155);

#line 540
    float3 _S158 = vertexPos_0(i2_0, kernelContext_25);

#line 540
    thread InstXform_0 _S159 = _S151;

#line 540
    float3 _S160 = xformPoint_0(&_S159, _S158);

#line 545
    float3 e1_0 = _S157 - _S154;
    float3 e2_0 = _S160 - _S154;
    float3 _S161 = cross(e1_0, e2_0);

#line 547
    float3 nOut_1 = normalize(_S161);
    float3 wo_0 = - dir_11;
    bool outside_1 = (dot(nOut_1, wo_0)) > 0.0f;

#line 549
    float3 ng_3;
    if(outside_1)
    {

#line 550
        ng_3 = nOut_1;

#line 550
    }
    else
    {

#line 550
        ng_3 = - nOut_1;

#line 550
    }
    float3 hit_2 = org_3 + dir_11 * float3(_S150) ;
    float b1_1 = hq_0->bary_0.x;
    float b2_1 = hq_0->bary_0.y;
    float b0_0 = 1.0f - b1_1 - b2_1;

    float3 _S162 = offsetRayT_0(hit_2, ng_3, _S150);

#line 556
    float3 _S163 = vertexNormal_0(i0_0, kernelContext_25);

#line 556
    float3 _S164 = vertexNormal_0(i1_0, kernelContext_25);

#line 556
    float3 _S165 = vertexNormal_0(i2_0, kernelContext_25);

#line 556
    float3 _S166 = float3(b0_0) ;

#line 556
    float3 _S167 = float3(b1_1) ;

#line 556
    float3 _S168 = float3(b2_1) ;



    float3 nsObj_0 = _S166 * _S163 + _S167 * _S164 + _S168 * _S165;

#line 560
    float3 ns_0;

#line 560
    float3 p_4;

    if((dot(nsObj_0, nsObj_0)) > 9.999999960041972e-13f)
    {

#line 562
        thread InstXform_0 _S169 = _S151;

#line 562
        NormalXform_0 _S170 = makeNormalXform_0(&_S169);

#line 562
        thread NormalXform_0 _S171 = _S170;

#line 562
        float3 _S172 = xformNormal_0(&_S171, _S163);

#line 562
        thread NormalXform_0 _S173 = _S170;

#line 562
        float3 _S174 = xformNormal_0(&_S173, _S164);

#line 562
        thread NormalXform_0 _S175 = _S170;

#line 562
        float3 _S176 = xformNormal_0(&_S175, _S165);

#line 568
        float3 ns_1 = normalize(_S166 * _S172 + _S167 * _S174 + _S168 * _S176);
        if((dot(ns_1, nOut_1)) < 0.0f)
        {

#line 569
            ns_0 = - ns_1;

#line 569
        }
        else
        {

#line 569
            ns_0 = ns_1;

#line 569
        }

#line 569
        p_4 = offsetRayT_0(shadingPointOffset_0(hit_2, _S154, _S157, _S160, _S172, _S174, _S176, b1_1, b2_1, ng_3), ng_3, _S150);

#line 562
    }
    else
    {

#line 562
        ns_0 = nOut_1;

#line 562
        p_4 = _S162;

#line 562
    }

#line 562
    float3 n_5;

#line 573
    if(outside_1)
    {

#line 573
        n_5 = ns_0;

#line 573
    }
    else
    {

#line 573
        n_5 = - ns_0;

#line 573
    }

    uint matIdx_1 = kernelContext_25->instances_0[inst_2 + 2U];
    uint mi_1 = matIdx_1 * 44U;
    uint matFlags_0 = (as_type<uint>((kernelContext_25->materials_0[mi_1 + 35U])));
    float3 albedo_1 = float3(kernelContext_25->materials_0[mi_1], kernelContext_25->materials_0[mi_1 + 1U], kernelContext_25->materials_0[mi_1 + 2U]);

#line 578
    float3 albedo_2;
    if((matFlags_0 & 1U) != 0U)
    {
        uint _S177 = 8U * i0_0;
        uint _S178 = 8U * i1_0;
        uint _S179 = 8U * i2_0;

#line 583
        albedo_2 = albedo_1 * (_S166 * float3(kernelContext_25->uvs_0[_S177 + 4U], kernelContext_25->uvs_0[_S177 + 5U], kernelContext_25->uvs_0[_S177 + 6U]) + _S167 * float3(kernelContext_25->uvs_0[_S178 + 4U], kernelContext_25->uvs_0[_S178 + 5U], kernelContext_25->uvs_0[_S178 + 6U]) + _S168 * float3(kernelContext_25->uvs_0[_S179 + 4U], kernelContext_25->uvs_0[_S179 + 5U], kernelContext_25->uvs_0[_S179 + 6U]));

#line 579
    }
    else
    {

#line 579
        albedo_2 = albedo_1;

#line 579
    }

#line 587
    uint texBase_0 = uint(kernelContext_25->materials_0[mi_1 + 10U]);
    uint texMR_0 = uint(kernelContext_25->materials_0[mi_1 + 11U]);
    uint texEm_0 = uint(kernelContext_25->materials_0[mi_1 + 12U]);
    uint texNm_0 = uint(kernelContext_25->materials_0[mi_1 + 13U]);
    float aniso_0 = clamp(kernelContext_25->materials_0[mi_1 + 32U], 0.0f, 1.0f);
    float anisoRot_0 = kernelContext_25->materials_0[mi_1 + 33U];
    uint texAniso_0 = uint(kernelContext_25->materials_0[mi_1 + 34U]);
    uint texCoat_0 = uint(kernelContext_25->materials_0[mi_1 + 36U]);
    uint texCoatRough_0 = uint(kernelContext_25->materials_0[mi_1 + 37U]);
    uint texSheenCol_0 = uint(kernelContext_25->materials_0[mi_1 + 38U]);
    uint texSheenRough_0 = uint(kernelContext_25->materials_0[mi_1 + 39U]);
    uint texTrans_0 = uint(kernelContext_25->materials_0[mi_1 + 40U]);

    float2 _S180 = float2(1.0f) ;
    float3 _S181 = float3(1.0f) ;
    float3 _S182 = float3(1.0f, 0.5f, 1.0f);

#line 602
    bool hasUvTg_0;

#line 611
    if((texBase_0 + texMR_0 + texEm_0 + texNm_0 + texAniso_0 + texCoat_0 + texCoatRough_0 + texSheenCol_0 + texSheenRough_0 + texTrans_0) > 0U)
    {

#line 611
        hasUvTg_0 = true;

#line 611
    }
    else
    {

#line 611
        hasUvTg_0 = aniso_0 > 9.9999997473787516e-05f;

#line 611
    }

#line 611
    float3 texEmission_0;

#line 611
    float3 anisoTexVal_0;

#line 611
    float3 texSheenColMul_0;

#line 611
    float3 uvTg_0;

#line 611
    float2 texRM_0;

#line 611
    float texCoatMul_0;

#line 611
    float texCoatRoughMul_0;

#line 611
    float texSheenRoughMul_0;

#line 611
    float texTransMul_0;

#line 611
    if(hasUvTg_0)
    {
        uint _S183 = 8U * i0_0;

#line 613
        float2 uv0_1 = float2(kernelContext_25->uvs_0[_S183], kernelContext_25->uvs_0[_S183 + 1U]);
        uint _S184 = 8U * i1_0;
        uint _S185 = 8U * i2_0;
        float2 _S186 = float2(kernelContext_25->uvs_0[_S184], kernelContext_25->uvs_0[_S184 + 1U]) - uv0_1;

#line 616
        float2 _S187 = float2(b1_1) ;

#line 616
        float2 _S188 = float2(kernelContext_25->uvs_0[_S185], kernelContext_25->uvs_0[_S185 + 1U]) - uv0_1;

#line 616
        float2 _S189 = float2(b2_1) ;

#line 616
        float2 uv_1 = uv0_1 + _S187 * _S186 + _S189 * _S188;


        float _S190 = _S186.x;

#line 619
        float _S191 = _S188.y;

#line 619
        float _S192 = _S190 * _S191;

#line 619
        float _S193 = _S186.y;

#line 619
        float _S194 = _S188.x;

#line 619
        float uvPerWorld_0 = sqrt(abs(_S192 - _S193 * _S194) / max(length(_S161), 9.99999968265522539e-21f));

#line 619
        float _S195 = pf_0(27U, kernelContext_25);
        float footprint_1 = pathLen_0 * _S195 / max(abs(dot(nOut_1, dir_11)), 0.10000000149011612f) * uvPerWorld_0;
        if(texBase_0 > 0U)
        {

            if((matFlags_0 & 2U) != 0U)
            {
                float2 u10_0 = float2(kernelContext_25->uvs_0[_S183 + 2U], kernelContext_25->uvs_0[_S183 + 3U]);

#line 626
                texRM_0 = u10_0 + _S187 * (float2(kernelContext_25->uvs_0[_S184 + 2U], kernelContext_25->uvs_0[_S184 + 3U]) - u10_0) + _S189 * (float2(kernelContext_25->uvs_0[_S185 + 2U], kernelContext_25->uvs_0[_S185 + 3U]) - u10_0);

#line 624
            }
            else
            {

#line 624
                texRM_0 = uv_1;

#line 624
            }

#line 624
            float3 _S196 = sampleTexture_0(texBase_0 - 1U, texRM_0, footprint_1, kernelContext_25);

#line 624
            albedo_2 = albedo_2 * _S196;

#line 621
        }

#line 633
        if(texMR_0 > 0U)
        {

#line 633
            float3 _S197 = sampleTexture_0(texMR_0 - 1U, uv_1, footprint_1, kernelContext_25);

#line 633
            texRM_0 = _S197.yz;

#line 633
        }
        else
        {

#line 633
            texRM_0 = _S180;

#line 633
        }

        if(texEm_0 > 0U)
        {

#line 635
            float3 _S198 = sampleTexture_0(texEm_0 - 1U, uv_1, footprint_1, kernelContext_25);

#line 635
            texEmission_0 = _S198;

#line 635
        }
        else
        {

#line 635
            texEmission_0 = _S181;

#line 635
        }

        if(texAniso_0 > 0U)
        {

#line 637
            float3 _S199 = sampleTexture_0(texAniso_0 - 1U, uv_1, footprint_1, kernelContext_25);

#line 637
            anisoTexVal_0 = _S199;

#line 637
        }
        else
        {

#line 637
            anisoTexVal_0 = _S182;

#line 637
        }

        if(texCoat_0 > 0U)
        {

#line 639
            float3 _S200 = sampleTexture_0(texCoat_0 - 1U, uv_1, footprint_1, kernelContext_25);

#line 639
            texCoatMul_0 = _S200.x;

#line 639
        }
        else
        {

#line 639
            texCoatMul_0 = 1.0f;

#line 639
        }

        if(texCoatRough_0 > 0U)
        {

#line 641
            float3 _S201 = sampleTexture_0(texCoatRough_0 - 1U, uv_1, footprint_1, kernelContext_25);

#line 641
            texCoatRoughMul_0 = _S201.y;

#line 641
        }
        else
        {

#line 641
            texCoatRoughMul_0 = 1.0f;

#line 641
        }

        if(texSheenCol_0 > 0U)
        {

#line 643
            float3 _S202 = sampleTexture_0(texSheenCol_0 - 1U, uv_1, footprint_1, kernelContext_25);

#line 643
            texSheenColMul_0 = _S202;

#line 643
        }
        else
        {

#line 643
            texSheenColMul_0 = _S181;

#line 643
        }

        if(texSheenRough_0 > 0U)
        {

#line 645
            float3 _S203 = sampleTexture_0(texSheenRough_0 - 1U, uv_1, footprint_1, kernelContext_25);

#line 645
            texSheenRoughMul_0 = _S203.x;

#line 645
        }
        else
        {

#line 645
            texSheenRoughMul_0 = 1.0f;

#line 645
        }

        if(texTrans_0 > 0U)
        {

#line 647
            float3 _S204 = sampleTexture_0(texTrans_0 - 1U, uv_1, footprint_1, kernelContext_25);

#line 647
            texTransMul_0 = _S204.x;

#line 647
        }
        else
        {

#line 647
            texTransMul_0 = 1.0f;

#line 647
        }

        bool _S205 = texNm_0 > 0U;

#line 649
        if(_S205)
        {

#line 649
            hasUvTg_0 = true;

#line 649
        }
        else
        {

#line 649
            hasUvTg_0 = aniso_0 > 9.9999997473787516e-05f;

#line 649
        }

#line 649
        if(hasUvTg_0)
        {
            float det_0 = _S192 - _S194 * _S193;

#line 651
            float3 _S206 = float3(det_0) ;
            float3 dPdu_0 = (e1_0 * float3(_S191)  - e2_0 * float3(_S193) ) / _S206;
            float3 dPdv_0 = (e2_0 * float3(_S190)  - e1_0 * float3(_S194) ) / _S206;
            float3 tg_0 = dPdu_0 - ns_0 * float3(dot(ns_0, dPdu_0)) ;
            if((abs(det_0)) > 9.99999968265522539e-21f)
            {

#line 655
                hasUvTg_0 = (dot(tg_0, tg_0)) > 9.99999968265522539e-21f;

#line 655
            }
            else
            {

#line 655
                hasUvTg_0 = false;

#line 655
            }

#line 655
            if(hasUvTg_0)
            {
                float3 tg_1 = normalize(tg_0);


                if(_S205)
                {
                    float3 bt_0 = cross(ns_0, tg_1);
                    if((dot(bt_0, dPdv_0)) > 0.0f)
                    {

#line 663
                        n_5 = - bt_0;

#line 663
                    }
                    else
                    {

#line 663
                        n_5 = bt_0;

#line 663
                    }

#line 663
                    float3 _S207 = sampleTexture_0(texNm_0 - 1U, uv_1, footprint_1, kernelContext_25);

                    float3 nt_0 = _S207 * float3(2.0f)  - float3(1.0f) ;
                    uint _S208 = mi_1 + 14U;

#line 666
                    float3 ns_2 = normalize(float3((nt_0.x * kernelContext_25->materials_0[_S208]))  * tg_1 + float3((nt_0.y * kernelContext_25->materials_0[_S208]))  * n_5 + float3(nt_0.z)  * ns_0);
                    if(outside_1)
                    {

#line 667
                        ns_0 = ns_2;

#line 667
                    }
                    else
                    {

#line 667
                        ns_0 = - ns_2;

#line 667
                    }

#line 667
                    n_5 = ns_0;

#line 660
                }

#line 660
                hasUvTg_0 = true;

#line 660
                uvTg_0 = tg_1;

#line 655
            }
            else
            {

#line 655
                hasUvTg_0 = false;

#line 655
                uvTg_0 = _S149;

#line 655
            }

#line 649
        }
        else
        {

#line 649
            hasUvTg_0 = false;

#line 649
            uvTg_0 = _S149;

#line 649
        }

#line 611
    }
    else
    {

#line 611
        texRM_0 = _S180;

#line 611
        texTransMul_0 = 1.0f;

#line 611
        hasUvTg_0 = false;

#line 611
        uvTg_0 = _S149;

#line 611
        anisoTexVal_0 = _S182;

#line 611
        texEmission_0 = _S181;

#line 611
        texCoatMul_0 = 1.0f;

#line 611
        texCoatRoughMul_0 = 1.0f;

#line 611
        texSheenColMul_0 = _S181;

#line 611
        texSheenRoughMul_0 = 1.0f;

#line 611
    }

#line 673
    float woN_0 = dot(n_5, wo_0);
    if(woN_0 < 0.05000000074505806f)
    {

#line 674
        n_5 = normalize(n_5 + wo_0 * float3((0.05000000074505806f - woN_0)) );

#line 674
    }


    float metallic_1 = clamp(kernelContext_25->materials_0[mi_1 + 6U] * texRM_0.y, 0.0f, 1.0f);
    float rough_1 = clamp(kernelContext_25->materials_0[mi_1 + 7U] * texRM_0.x, 0.0f, 1.0f);
    float transmission_1 = clamp(kernelContext_25->materials_0[mi_1 + 8U] * texTransMul_0, 0.0f, 1.0f);
    float ior_2 = kernelContext_25->materials_0[mi_1 + 9U];
    float dispersion_2 = kernelContext_25->materials_0[mi_1 + 21U];

#line 681
    bool _S209;
    if(dispersion_2 > 0.0f)
    {

#line 682
        _S209 = transmission_1 > 0.0f;

#line 682
    }
    else
    {

#line 682
        _S209 = false;

#line 682
    }

#line 682
    if(_S209)
    {

#line 682
        _S209 = lambdaDisp_0 >= 0.0f;

#line 682
    }
    else
    {

#line 682
        _S209 = false;

#line 682
    }

#line 682
    float ior_3;

#line 682
    if(_S209)
    {

#line 682
        ior_3 = dispersiveIor_0(ior_2, dispersion_2, lambdaDisp_0);

#line 682
    }
    else
    {

#line 682
        ior_3 = ior_2;

#line 682
    }


    float _S210 = max(rough_1 * rough_1, 0.0010000000474974513f);
    thread float3 T_1;

#line 686
    thread float3 B_1;

#line 686
    float alphaX_1;


    if(aniso_0 > 9.9999997473787516e-05f)
    {
        if(hasUvTg_0)
        {
            float3 tg_2 = uvTg_0 - n_5 * float3(dot(n_5, uvTg_0)) ;
            if((dot(tg_2, tg_2)) > 9.999999960041972e-13f)
            {
                float3 _S211 = normalize(tg_2);

#line 696
                T_1 = _S211;
                B_1 = cross(n_5, _S211);

#line 694
            }
            else
            {

#line 701
                basis_0(n_5, &T_1, &B_1);

#line 694
            }

#line 691
        }
        else
        {

#line 706
            basis_0(n_5, &T_1, &B_1);

#line 691
        }

#line 708
        float cs_0 = cos(anisoRot_0);
        float sn_0 = sin(anisoRot_0);
        float2 _S212 = float2(cs_0, sn_0);

#line 710
        float2 dir2_0;
        if(texAniso_0 > 0U)
        {
            float2 mapDir_0 = anisoTexVal_0.xy * float2(2.0f)  - float2(1.0f) ;
            float mLen_0 = length(mapDir_0);
            if(mLen_0 > 9.9999997473787516e-05f)
            {
                float2 mapDir_1 = mapDir_0 / float2(mLen_0) ;
                float _S213 = mapDir_1.x;

#line 718
                float _S214 = mapDir_1.y;

#line 718
                dir2_0 = float2(cs_0 * _S213 - sn_0 * _S214, sn_0 * _S213 + cs_0 * _S214);

#line 715
            }
            else
            {

#line 715
                dir2_0 = _S212;

#line 715
            }

#line 715
            alphaX_1 = clamp(aniso_0 * anisoTexVal_0.z, 0.0f, 1.0f);

#line 711
        }
        else
        {

#line 711
            dir2_0 = _S212;

#line 711
            alphaX_1 = aniso_0;

#line 711
        }

#line 722
        float3 _S215 = normalize(float3(dir2_0.x)  * T_1 + float3(dir2_0.y)  * B_1);

#line 722
        T_1 = _S215;
        B_1 = cross(n_5, _S215);

#line 723
        alphaX_1 = max(mix(_S210, 1.0f, alphaX_1 * alphaX_1), 0.0010000000474974513f);

#line 689
    }
    else
    {

#line 729
        basis_0(n_5, &T_1, &B_1);

#line 729
        alphaX_1 = _S210;

#line 689
    }

#line 732
    (&hi_0)->hit_1 = hit_2;
    (&hi_0)->p_3 = p_4;
    (&hi_0)->nOut_0 = nOut_1;
    (&hi_0)->ng_2 = ng_3;
    (&hi_0)->n_4 = n_5;
    (&hi_0)->T_0 = T_1;
    (&hi_0)->B_0 = B_1;
    (&hi_0)->albedo_0 = albedo_2;
    (&hi_0)->le_3 = float3(kernelContext_25->materials_0[mi_1 + 3U], kernelContext_25->materials_0[mi_1 + 4U], kernelContext_25->materials_0[mi_1 + 5U]) * texEmission_0;
    (&hi_0)->metallic_0 = metallic_1;
    (&hi_0)->rough_0 = rough_1;
    (&hi_0)->alpha_0 = _S210;
    (&hi_0)->alphaX_0 = alphaX_1;
    (&hi_0)->alphaY_0 = _S210;
    (&hi_0)->transmission_0 = transmission_1;
    (&hi_0)->ior_1 = ior_3;
    (&hi_0)->dispersion_1 = dispersion_2;
    if(outside_1)
    {

#line 749
        texCoatMul_0 = clamp(kernelContext_25->materials_0[mi_1 + 15U] * texCoatMul_0, 0.0f, 1.0f);

#line 749
    }
    else
    {

#line 749
        texCoatMul_0 = 0.0f;

#line 749
    }

#line 749
    (&hi_0)->coat_0 = texCoatMul_0;
    (&hi_0)->coatRough_0 = clamp(kernelContext_25->materials_0[mi_1 + 16U] * texCoatRoughMul_0, 0.0f, 1.0f);
    if(outside_1)
    {

#line 751
        ng_3 = float3(kernelContext_25->materials_0[mi_1 + 18U], kernelContext_25->materials_0[mi_1 + 19U], kernelContext_25->materials_0[mi_1 + 20U]) * texSheenColMul_0;

#line 751
    }
    else
    {

#line 751
        ng_3 = _S149;

#line 751
    }

#line 751
    (&hi_0)->sheenColor_0 = ng_3;
    (&hi_0)->sheenRough_0 = max(kernelContext_25->materials_0[mi_1 + 17U] * texSheenRoughMul_0, 0.070000000298023224f);
    (&hi_0)->outside_0 = outside_1;
    (&hi_0)->matIdx_0 = matIdx_1;
    return hi_0;
}


#line 261 "shaders/include/pt_core.slang"
float fresnelDielectric_0(float cosi_0, float eta_0)
{
    float s2_0 = (1.0f - cosi_0 * cosi_0) / (eta_0 * eta_0);
    if(s2_0 >= 1.0f)
    {

#line 265
        return 1.0f;
    }

#line 266
    float cost_0 = sqrt(1.0f - s2_0);
    float _S216 = eta_0 * cost_0;

#line 267
    float rs_0 = (cosi_0 - _S216) / (cosi_0 + _S216);
    float _S217 = eta_0 * cosi_0;

#line 268
    float rp_0 = (_S217 - cost_0) / (_S217 + cost_0);
    return 0.5f * (rs_0 * rs_0 + rp_0 * rp_0);
}


#line 314
float albedoAt_0(uint i_4, KernelContext_0 thread* kernelContext_26)
{

#line 314
    return (as_type<float>((kernelContext_26->lights_0[kernelContext_26->params_0[int(5)] * 20U + i_4])));
}


#line 512
float ggxAlbedo_0(float cosO_0, float alpha_1, KernelContext_0 thread* kernelContext_27)
{
    float x_3 = saturate(cosO_0) * 31.0f;
    float y_0 = saturate(sqrt(alpha_1)) * 31.0f;
    uint _S218 = min(uint(x_3), 30U);
    uint _S219 = min(uint(y_0), 30U);
    float fx_0 = x_3 - float(_S218);
    float fy_0 = y_0 - float(_S219);
    uint _S220 = _S219 * 32U + _S218;

#line 520
    float _S221 = albedoAt_0(_S220, kernelContext_27);

#line 520
    float _S222 = albedoAt_0(_S220 + 1U, kernelContext_27);

#line 520
    float a_2 = mix(_S221, _S222, fx_0);
    uint _S223 = (_S219 + 1U) * 32U + _S218;

#line 521
    float _S224 = albedoAt_0(_S223, kernelContext_27);

#line 521
    float _S225 = albedoAt_0(_S223 + 1U, kernelContext_27);
    return mix(a_2, mix(_S224, _S225, fx_0), fy_0);
}


#line 539
float dielectricAlbedo_0(float cosO_1, float rough_2, float ior_4, bool outside_2, KernelContext_0 thread* kernelContext_28)
{
    float x_4 = saturate(cosO_1) * 15.0f;
    float y_1 = saturate(rough_2) * 15.0f;
    float z_0 = clamp((ior_4 - 1.0f) * 4.0f, 0.0f, 7.999000072479248f);
    uint _S226 = min(uint(x_4), 14U);
    uint _S227 = min(uint(y_1), 14U);
    uint z0_0 = uint(z_0);
    float _S228 = x_4 - float(_S226);
    float _S229 = y_1 - float(_S227);
    float fz_0 = z_0 - float(z0_0);

#line 549
    uint k_0;
    if(outside_2)
    {

#line 550
        k_0 = 0U;

#line 550
    }
    else
    {

#line 550
        k_0 = 9U;

#line 550
    }

#line 550
    uint _S230 = k_0 * 16U * 16U;
    thread array<float, int(2)> c_2;

#line 551
    k_0 = 0U;
    for(;;)
    {

#line 552
        if(k_0 < 2U)
        {
        }
        else
        {

#line 552
            break;
        }

        uint _S231 = 1280U + (_S230 + ((z0_0 + k_0) * 16U + _S227) * 16U + _S226);

#line 555
        float _S232 = albedoAt_0(_S231, kernelContext_28);

#line 555
        float _S233 = albedoAt_0(_S231 + 1U, kernelContext_28);

#line 555
        float a_3 = mix(_S232, _S233, _S228);
        uint _S234 = _S231 + 16U;

#line 556
        float _S235 = albedoAt_0(_S234, kernelContext_28);

#line 556
        float _S236 = albedoAt_0(_S234 + 1U, kernelContext_28);
        c_2[k_0] = mix(a_3, mix(_S235, _S236, _S228), _S229);

#line 552
        k_0 = k_0 + 1U;

#line 552
    }

#line 559
    return mix(c_2[int(0)], c_2[int(1)], fz_0);
}


float sheenAlbedo_0(float cosO_2, float r_2, KernelContext_0 thread* kernelContext_29)
{
    float x_5 = saturate(cosO_2) * 15.0f;
    float y_2 = saturate(r_2) * 15.0f;
    uint _S237 = min(uint(x_5), 14U);
    uint _S238 = min(uint(y_2), 14U);
    float fx_1 = x_5 - float(_S237);
    float fy_1 = y_2 - float(_S238);
    uint _S239 = 1024U + _S238 * 16U + _S237;

#line 571
    float _S240 = albedoAt_0(_S239, kernelContext_29);

#line 571
    float _S241 = albedoAt_0(_S239 + 1U, kernelContext_29);

#line 571
    float a_4 = mix(_S240, _S241, fx_1);
    uint _S242 = 1024U + (_S238 + 1U) * 16U + _S237;

#line 572
    float _S243 = albedoAt_0(_S242, kernelContext_29);

#line 572
    float _S244 = albedoAt_0(_S242 + 1U, kernelContext_29);
    return mix(a_4, mix(_S243, _S244, fx_1), fy_1);
}


#line 482
struct Surface_0
{
    float3 albedo_3;
    float metallic_2;
    float alpha_2;
    float alphaX_2;
    float alphaY_1;
    float transmission_2;
    float ior_5;
    float eta_1;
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
};


#line 759 "shaders/include/vcm_core.slang"
Surface_0 vcmMakeSurface_0(const VcmHitInfo_0 thread* hi_1, float3 woW_0, float3 thread* woL_0, KernelContext_0 thread* kernelContext_30)
{
    *woL_0 = float3(dot(woW_0, hi_1->T_0), dot(woW_0, hi_1->B_0), max(dot(woW_0, hi_1->n_4), 9.9999997473787516e-05f));
    thread Surface_0 s_3;
    (&s_3)->albedo_3 = hi_1->albedo_0;
    (&s_3)->metallic_2 = hi_1->metallic_0;
    (&s_3)->alpha_2 = hi_1->alpha_0;

#line 765
    float _S245 = hi_1->alphaX_0;
    (&s_3)->alphaX_2 = hi_1->alphaX_0;

#line 766
    float _S246 = hi_1->alphaY_0;
    (&s_3)->alphaY_1 = hi_1->alphaY_0;

#line 767
    float _S247 = hi_1->transmission_0;
    (&s_3)->transmission_2 = hi_1->transmission_0;

#line 768
    float _S248 = hi_1->ior_1;
    (&s_3)->ior_5 = hi_1->ior_1;

#line 769
    bool _S249 = hi_1->outside_0;

#line 769
    float _S250;
    if(hi_1->outside_0)
    {

#line 770
        _S250 = _S248;

#line 770
    }
    else
    {

#line 770
        _S250 = 1.0f / _S248;

#line 770
    }

#line 770
    (&s_3)->eta_1 = _S250;
    (&s_3)->fSel_0 = fresnelDielectric_0((*woL_0).z, _S248);
    float alphaEff_0 = sqrt(0.5f * (_S245 * _S245 + _S246 * _S246));

#line 772
    bool _S251;
    if(kernelContext_30->params_0[int(29)] != 0U)
    {

#line 773
        _S251 = _S247 < 1.0f;

#line 773
    }
    else
    {

#line 773
        _S251 = false;

#line 773
    }
    if(_S251)
    {

#line 774
        float _S252 = ggxAlbedo_0((*woL_0).z, alphaEff_0, kernelContext_30);

#line 774
        _S250 = (&s_3)->fSel_0 * _S252;

#line 774
    }
    else
    {

#line 774
        _S250 = (&s_3)->fSel_0;

#line 774
    }

#line 773
    (&s_3)->fSelEval_0 = _S250;


    (&s_3)->tComp_0 = 1.0f;
    if(kernelContext_30->params_0[int(29)] != 0U)
    {

#line 777
        _S251 = _S247 > 0.0f;

#line 777
    }
    else
    {

#line 777
        _S251 = false;

#line 777
    }

#line 777
    if(_S251)
    {

#line 777
        _S251 = (hi_1->rough_0) > 0.0f;

#line 777
    }
    else
    {

#line 777
        _S251 = false;

#line 777
    }

#line 777
    if(_S251)
    {

#line 777
        float _S253 = dielectricAlbedo_0((*woL_0).z, hi_1->rough_0, _S248, _S249, kernelContext_30);
        (&s_3)->tComp_0 = 1.0f / max(_S253, 0.10000000149011612f);

#line 777
    }

    (&s_3)->coat_1 = hi_1->coat_0;
    (&s_3)->coatAlpha_0 = max(hi_1->coatRough_0 * hi_1->coatRough_0, 0.0010000000474974513f);

    (&s_3)->coatP_0 = hi_1->coat_0 * fresnelDielectric_0((*woL_0).z, 1.5f);
    if(kernelContext_30->params_0[int(29)] != 0U)
    {

#line 783
        _S251 = ((&s_3)->coat_1) > 0.0f;

#line 783
    }
    else
    {

#line 783
        _S251 = false;

#line 783
    }
    if(_S251)
    {

#line 784
        float _S254 = ggxAlbedo_0((*woL_0).z, (&s_3)->coatAlpha_0, kernelContext_30);

#line 784
        _S250 = (&s_3)->coatP_0 * _S254;

#line 784
    }
    else
    {

#line 784
        _S250 = (&s_3)->coatP_0;

#line 784
    }

#line 783
    (&s_3)->coatAtten_0 = _S250;


    (&s_3)->sheenColor_1 = hi_1->sheenColor_0;
    float _S255 = max(hi_1->sheenColor_0.x, max(hi_1->sheenColor_0.y, hi_1->sheenColor_0.z));

#line 787
    float _S256 = hi_1->sheenRough_0;
    (&s_3)->sheenAlpha_0 = hi_1->sheenRough_0 * hi_1->sheenRough_0;
    if(_S255 > 0.0f)
    {

#line 789
        float _S257 = sheenAlbedo_0((*woL_0).z, _S256, kernelContext_30);

#line 789
        _S250 = _S255 * _S257;

#line 789
    }
    else
    {

#line 789
        _S250 = 0.0f;

#line 789
    }

#line 789
    (&s_3)->sheenP_0 = _S250;
    return s_3;
}


#line 834
bool vcmIsPureSpecular_0(const Surface_0 thread* s_4)
{
    bool sharpBase_0 = (max(s_4->alphaX_2, s_4->alphaY_1)) < 0.0099999997764825821f;

#line 836
    bool sharpCoat_0;
    if((s_4->coat_1) <= 0.0f)
    {

#line 837
        sharpCoat_0 = true;

#line 837
    }
    else
    {

#line 837
        sharpCoat_0 = (s_4->coatAlpha_0) < 0.0099999997764825821f;

#line 837
    }

#line 837
    bool noDiffuse_0;
    if((s_4->metallic_2) >= 0.99900001287460327f)
    {

#line 838
        noDiffuse_0 = true;

#line 838
    }
    else
    {

#line 838
        noDiffuse_0 = (s_4->transmission_2) >= 0.99900001287460327f;

#line 838
    }
    bool noSheen_0 = (s_4->sheenP_0) <= 9.9999997473787516e-05f;
    if(sharpBase_0)
    {
    }
    else
    {

#line 840
        sharpCoat_0 = false;

#line 840
    }

#line 840
    if(sharpCoat_0)
    {

#line 840
        sharpCoat_0 = noDiffuse_0;

#line 840
    }
    else
    {

#line 840
        sharpCoat_0 = false;

#line 840
    }

#line 840
    if(sharpCoat_0)
    {

#line 840
        sharpCoat_0 = noSheen_0;

#line 840
    }
    else
    {

#line 840
        sharpCoat_0 = false;

#line 840
    }

#line 840
    return sharpCoat_0;
}


#line 1008
float3 vcmWorldToCam_0(float3 p_5, KernelContext_0 thread* kernelContext_31)
{

#line 1008
    float _S258 = vpf_0(32U, kernelContext_31);


    float _S259 = p_5.x;

#line 1011
    float _S260 = _S258 * _S259;

#line 1011
    float _S261 = vpf_0(33U, kernelContext_31);

#line 1011
    float _S262 = p_5.y;

#line 1011
    float _S263 = _S260 + _S261 * _S262;

#line 1011
    float _S264 = vpf_0(34U, kernelContext_31);

#line 1011
    float _S265 = p_5.z;

#line 1011
    float _S266 = _S263 + _S264 * _S265;

#line 1011
    float _S267 = vpf_0(35U, kernelContext_31);

#line 1011
    float _S268 = _S266 + _S267;

#line 1011
    float _S269 = vpf_0(36U, kernelContext_31);
    float _S270 = _S269 * _S259;

#line 1012
    float _S271 = vpf_0(37U, kernelContext_31);

#line 1012
    float _S272 = _S270 + _S271 * _S262;

#line 1012
    float _S273 = vpf_0(38U, kernelContext_31);

#line 1012
    float _S274 = _S272 + _S273 * _S265;

#line 1012
    float _S275 = vpf_0(39U, kernelContext_31);

#line 1012
    float _S276 = _S274 + _S275;

#line 1012
    float _S277 = vpf_0(40U, kernelContext_31);
    float _S278 = _S277 * _S259;

#line 1013
    float _S279 = vpf_0(41U, kernelContext_31);

#line 1013
    float _S280 = _S278 + _S279 * _S262;

#line 1013
    float _S281 = vpf_0(42U, kernelContext_31);

#line 1013
    float _S282 = _S280 + _S281 * _S265;

#line 1013
    float _S283 = vpf_0(43U, kernelContext_31);

#line 1010
    return float3(_S268, _S276, _S282 + _S283);
}


#line 845 "shaders/include/pt_core.slang"
float2 sampleAperture_0(float2 q_1, float aperture_0, uint blades_0, float rot_0)
{
    if(blades_0 < 3U)
    {
        float r_3 = aperture_0 * sqrt(q_1.x);
        float a_5 = 6.2831854820251465f * q_1.y;
        return float2(r_3 * cos(a_5), r_3 * sin(a_5));
    }
    float fn_0 = float(blades_0);
    float _S284 = q_1.y * fn_0;

#line 854
    float _S285 = min(floor(_S284), fn_0 - 1.0f);

    float dTheta_0 = 6.2831854820251465f / fn_0;
    float a0_0 = _S285 * dTheta_0 + rot_0;
    float a1_0 = a0_0 + dTheta_0;


    return float2((aperture_0 * sqrt(q_1.x)))  * mix(float2(cos(a0_0), sin(a0_0)), float2(cos(a1_0), sin(a1_0)), float2((_S284 - _S285)) );
}


#line 995 "shaders/include/vcm_core.slang"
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


#line 1017
VcmCamProj_0 vcmProjectToCamera_0(float3 worldPos_1, float3 ng_4, Rng_0 thread* rng_3, KernelContext_0 thread* kernelContext_32)
{
    float3 _S286 = float3(0.0f) ;

#line 1019
    thread VcmCamProj_0 outP_0;

#line 1019
    (&outP_0)->valid_1 = false;

#line 1019
    (&outP_0)->px_0 = 0U;

#line 1019
    (&outP_0)->py_0 = 0U;

#line 1019
    (&outP_0)->pixel_0 = 0U;

#line 1019
    (&outP_0)->lensPos_0 = _S286;

#line 1019
    (&outP_0)->dirToCam_0 = _S286;

#line 1019
    (&outP_0)->distToCam_0 = 0.0f;

#line 1019
    (&outP_0)->cameraPdfW_0 = 0.0f;

#line 1019
    (&outP_0)->cameraPdfA_0 = 0.0f;
    uint w_2 = kernelContext_32->params_0[int(0)];
    uint h_2 = kernelContext_32->params_0[int(1)];

#line 1021
    uint fullW_0;
    if(kernelContext_32->params_0[int(108)] > 0U)
    {

#line 1022
        fullW_0 = kernelContext_32->params_0[int(108)];

#line 1022
    }
    else
    {

#line 1022
        fullW_0 = w_2;

#line 1022
    }

#line 1022
    uint fullH_0;
    if(kernelContext_32->params_0[int(109)] > 0U)
    {

#line 1023
        fullH_0 = kernelContext_32->params_0[int(109)];

#line 1023
    }
    else
    {

#line 1023
        fullH_0 = h_2;

#line 1023
    }

#line 1023
    float _S287 = pf_0(2U, kernelContext_32);

#line 1023
    float _S288 = pf_0(105U, kernelContext_32);

#line 1023
    float pixelAspect_0;

    if(_S288 > 0.0f)
    {

#line 1025
        float _S289 = pf_0(105U, kernelContext_32);

#line 1025
        pixelAspect_0 = _S289;

#line 1025
    }
    else
    {

#line 1025
        pixelAspect_0 = 1.0f;

#line 1025
    }
    float _S290 = float(fullW_0);

#line 1026
    float _S291 = float(fullH_0);

#line 1026
    float aspect_0 = _S290 / _S291 * pixelAspect_0;
    bool isOrtho_0 = (kernelContext_32->params_0[int(100)] & 1U) != 0U;

#line 1027
    float _S292 = pf_0(8U, kernelContext_32);

#line 1027
    float _S293 = pf_0(12U, kernelContext_32);

#line 1027
    float _S294 = pf_0(16U, kernelContext_32);

    float3 cx_0 = float3(_S292, _S293, _S294);

#line 1029
    float _S295 = pf_0(9U, kernelContext_32);

#line 1029
    float _S296 = pf_0(13U, kernelContext_32);

#line 1029
    float _S297 = pf_0(17U, kernelContext_32);
    float3 cy_0 = float3(_S295, _S296, _S297);

#line 1030
    float _S298 = pf_0(10U, kernelContext_32);

#line 1030
    float _S299 = pf_0(14U, kernelContext_32);

#line 1030
    float _S300 = pf_0(18U, kernelContext_32);
    float3 cz_0 = float3(_S298, _S299, _S300);

#line 1031
    float _S301 = pf_0(11U, kernelContext_32);

#line 1031
    float _S302 = pf_0(15U, kernelContext_32);

#line 1031
    float _S303 = pf_0(19U, kernelContext_32);
    float3 cp_0 = float3(_S301, _S302, _S303);

#line 1032
    float3 _S304 = vcmWorldToCam_0(worldPos_1, kernelContext_32);


    float _S305 = _S304.z;

#line 1035
    if(_S305 >= -9.9999997473787516e-06f)
    {

#line 1036
        return outP_0;
    }

#line 1036
    float _S306 = pf_0(101U, kernelContext_32);

#line 1036
    float _S307 = pf_0(102U, kernelContext_32);



    float camZ_0 = - _S305;

#line 1040
    bool _S308;
    if(_S306 > 0.0f)
    {

#line 1041
        _S308 = camZ_0 < _S306;

#line 1041
    }
    else
    {

#line 1041
        _S308 = false;

#line 1041
    }

#line 1041
    if(_S308)
    {

#line 1041
        _S308 = true;

#line 1041
    }
    else
    {

#line 1041
        if(_S307 > 0.0f)
        {

#line 1041
            _S308 = camZ_0 > _S307;

#line 1041
        }
        else
        {

#line 1041
            _S308 = false;

#line 1041
        }

#line 1041
    }

#line 1041
    if(_S308)
    {

#line 1042
        return outP_0;
    }

#line 1042
    float _S309 = pf_0(3U, kernelContext_32);

#line 1042
    float _S310 = pf_0(4U, kernelContext_32);



    float2 _S311 = float2(0.0f) ;
    bool _S312 = _S309 > 0.0f;

#line 1047
    float2 lp_0;

#line 1047
    if(_S312)
    {

#line 1048
        float _S313 = Rng_next_0(rng_3);

#line 1048
        float _S314 = Rng_next_0(rng_3);

#line 1048
        float2 _S315 = float2(_S313, _S314);

#line 1048
        uint _S316 = kernelContext_32->params_0[int(103)];

#line 1048
        float _S317 = pf_0(104U, kernelContext_32);

#line 1048
        lp_0 = sampleAperture_0(_S315, _S309, _S316, _S317);

#line 1047
    }
    else
    {

#line 1047
        lp_0 = _S311;

#line 1047
    }

#line 1047
    float _S318 = vpf_0(21U, kernelContext_32);

#line 1047
    float u_3;

#line 1047
    float v_3;

#line 1047
    float cosAtCam_0;

#line 1047
    float distToCam_1;

#line 1047
    float3 dirToCam_1;

#line 1047
    float3 lensWorld_0;

#line 1057
    if(isOrtho_0)
    {
        if(_S312)
        {



            float _S319 = lp_0.x;

#line 1064
            float _S320 = 1.0f - camZ_0 / max(_S310, 9.9999997473787516e-05f);

#line 1064
            float u_4 = _S304.x - _S319 * _S320;
            float _S321 = lp_0.y;

#line 1065
            float v_4 = _S304.y - _S321 * _S320;
            float3 lensWorld_1 = cp_0 + cx_0 * float3((u_4 + _S319))  + cy_0 * float3((v_4 + _S321)) ;
            float3 toL_0 = lensWorld_1 - worldPos_1;
            float distToCam_2 = length(toL_0);
            if(distToCam_2 < 9.9999997473787516e-06f)
            {

#line 1070
                return outP_0;
            }

#line 1071
            float3 dirToCam_2 = toL_0 / float3(distToCam_2) ;
            float _S322 = max(dot(- dirToCam_2, - cz_0), 9.9999997473787516e-05f);

#line 1072
            u_3 = u_4;

#line 1072
            v_3 = v_4;

#line 1072
            dirToCam_1 = dirToCam_2;

#line 1072
            cosAtCam_0 = _S322;

#line 1072
            distToCam_1 = distToCam_2;

#line 1072
            lensWorld_0 = lensWorld_1;

#line 1059
        }
        else
        {

#line 1076
            float u_5 = _S304.x;
            float v_5 = _S304.y;
            float3 _S323 = cp_0 + cx_0 * float3(u_5)  + cy_0 * float3(v_5) ;

            float3 _S324 = normalize(cz_0);

#line 1080
            u_3 = u_5;

#line 1080
            v_3 = v_5;

#line 1080
            dirToCam_1 = _S324;

#line 1080
            cosAtCam_0 = 1.0f;

#line 1080
            distToCam_1 = camZ_0;

#line 1080
            lensWorld_0 = _S323;

#line 1059
        }

#line 1057
    }
    else
    {

#line 1086
        float _S325 = lp_0.x;

#line 1086
        float _S326 = lp_0.y;

#line 1086
        float3 lensWorld_2 = cp_0 + cx_0 * float3(_S325)  + cy_0 * float3(_S326) ;
        float3 _S327 = float3(_S325, _S326, 0.0f);

#line 1087
        float3 dCam_0 = _S304 - _S327;
        float _S328 = dCam_0.z;

#line 1088
        if(_S328 >= -9.9999997473787516e-06f)
        {

#line 1089
            return outP_0;
        }

#line 1090
        if(_S312)
        {

            float3 pFocus_0 = _S327 + dCam_0 * float3((- _S310 / _S328)) ;
            float _S329 = max(_S310, 9.9999997473787516e-05f);
            float _S330 = pFocus_0.y / _S329;

#line 1095
            u_3 = pFocus_0.x / _S329;

#line 1095
            v_3 = _S330;

#line 1090
        }
        else
        {

#line 1099
            float _S331 = - _S328;
            float _S332 = dCam_0.y / _S331;

#line 1100
            u_3 = dCam_0.x / _S331;

#line 1100
            v_3 = _S332;

#line 1090
        }

#line 1102
        float3 toL_1 = lensWorld_2 - worldPos_1;
        float distToCam_3 = length(toL_1);
        if(distToCam_3 < 9.9999997473787516e-06f)
        {

#line 1105
            return outP_0;
        }

#line 1106
        float3 dirToCam_3 = toL_1 / float3(distToCam_3) ;
        float cosAtCam_1 = dot(- dirToCam_3, - cz_0);
        if(cosAtCam_1 <= 9.9999997473787516e-05f)
        {

#line 1109
            return outP_0;
        }

#line 1109
        dirToCam_1 = dirToCam_3;

#line 1109
        cosAtCam_0 = cosAtCam_1;

#line 1109
        distToCam_1 = distToCam_3;

#line 1109
        lensWorld_0 = lensWorld_2;

#line 1057
    }

#line 1112
    float _S333 = u_3 / max(aspect_0 * _S287, 9.99999997475242708e-07f);

#line 1112
    float _S334 = pf_0(39U, kernelContext_32);

#line 1112
    float ndcX_0 = _S333 - _S334;
    float _S335 = v_3 / max(_S287, 9.99999997475242708e-07f);

#line 1113
    float _S336 = pf_0(40U, kernelContext_32);


    float rx_0 = 0.5f * (ndcX_0 + 1.0f) * _S290 - float(kernelContext_32->params_0[int(106)]);
    float ry_0 = 0.5f * (1.0f - (_S335 - _S336)) * _S291 - float(kernelContext_32->params_0[int(107)]);
    if(rx_0 < 0.0f)
    {

#line 1118
        _S308 = true;

#line 1118
    }
    else
    {

#line 1118
        _S308 = ry_0 < 0.0f;

#line 1118
    }

#line 1118
    if(_S308)
    {

#line 1118
        _S308 = true;

#line 1118
    }
    else
    {

#line 1118
        _S308 = rx_0 >= float(w_2);

#line 1118
    }

#line 1118
    if(_S308)
    {

#line 1118
        _S308 = true;

#line 1118
    }
    else
    {

#line 1118
        _S308 = ry_0 >= float(h_2);

#line 1118
    }

#line 1118
    if(_S308)
    {

#line 1119
        return outP_0;
    }
    uint _S337 = min(uint(rx_0), w_2 - 1U);
    uint _S338 = min(uint(ry_0), h_2 - 1U);
    float cosGeoCam_0 = dot(ng_4, dirToCam_1);
    if(cosGeoCam_0 <= 9.9999997473787516e-06f)
    {

#line 1125
        return outP_0;
    }

#line 1125
    float cameraPdfW_1;

    if(isOrtho_0)
    {

#line 1127
        cameraPdfW_1 = 1.0f / max(_S318, 9.999999960041972e-13f);

#line 1127
    }
    else
    {

#line 1127
        cameraPdfW_1 = 1.0f / max(_S318 * cosAtCam_0 * cosAtCam_0 * cosAtCam_0, 9.999999960041972e-13f);

#line 1127
    }

#line 1127
    float cameraPdfA_1;
    if(isOrtho_0)
    {

#line 1128
        cameraPdfA_1 = cameraPdfW_1 * cosGeoCam_0;

#line 1128
    }
    else
    {

#line 1128
        cameraPdfA_1 = cameraPdfW_1 * cosGeoCam_0 / max(distToCam_1 * distToCam_1, 1.00000001335143196e-10f);

#line 1128
    }

    (&outP_0)->valid_1 = true;
    (&outP_0)->px_0 = _S337;
    (&outP_0)->py_0 = _S338;
    (&outP_0)->pixel_0 = _S338 * w_2 + _S337;
    (&outP_0)->lensPos_0 = lensWorld_0;
    (&outP_0)->dirToCam_0 = dirToCam_1;
    (&outP_0)->distToCam_0 = distToCam_1;
    (&outP_0)->cameraPdfW_0 = cameraPdfW_1;
    (&outP_0)->cameraPdfA_0 = cameraPdfA_1;
    return outP_0;
}


#line 245 "shaders/include/pt_core.slang"
float DAniso_0(float3 h_3, float ax_0, float ay_0)
{
    float hx_0 = h_3.x / ax_0;
    float hy_0 = h_3.y / ay_0;
    float _S339 = h_3.z;

#line 249
    float d_2 = hx_0 * hx_0 + hy_0 * hy_0 + _S339 * _S339;
    return 1.0f / (3.1415927410125732f * ax_0 * ay_0 * d_2 * d_2);
}


#line 232
float G1Aniso_0(float3 v_6, float ax_1, float ay_1)
{
    float _S340 = max(abs(v_6.z), 9.9999997473787516e-06f);
    float _S341 = v_6.x;

#line 235
    float _S342 = v_6.y;

#line 235
    return 2.0f * _S340 / (_S340 + sqrt(ax_1 * ax_1 * _S341 * _S341 + ay_1 * ay_1 * _S342 * _S342 + _S340 * _S340));
}


#line 253
float3 schlick_0(float3 f0_0, float c_3)
{
    float m_0 = 1.0f - saturate(c_3);
    float m2_0 = m_0 * m_0;
    return f0_0 + (float3(1.0f)  - f0_0) * float3((m2_0 * m2_0 * m_0)) ;
}


#line 529
float3 multiscatterFactor_0(const Surface_0 thread* s_5, float cosO_3, KernelContext_0 thread* kernelContext_33)
{
    if(kernelContext_33->params_0[int(29)] == 0U)
    {

#line 532
        return float3(1.0f) ;
    }

#line 532
    float3 _S343 = s_5->albedo_3;

#line 532
    float _S344 = ggxAlbedo_0(cosO_3, sqrt(0.5f * (s_5->alphaX_2 * s_5->alphaX_2 + s_5->alphaY_1 * s_5->alphaY_1)), kernelContext_33);

    return float3(1.0f)  + _S343 * float3((1.0f / max(_S344, 0.05000000074505806f) - 1.0f)) ;
}


#line 578
float sheenCore_0(float woz_0, float wiz_0, float hz_0, float alpha_3)
{



    return (2.0f + 1.0f / alpha_3) * pow(sqrt(max(1.0f - hz_0 * hz_0, 0.0f)), 1.0f / alpha_3) / 6.2831854820251465f * (1.0f / (4.0f * (wiz_0 + woz_0 - wiz_0 * woz_0))) * wiz_0;
}


#line 238
float D_0(float hz_1, float alpha_4)
{
    float a2_0 = alpha_4 * alpha_4;
    float d_3 = hz_1 * hz_1 * (a2_0 - 1.0f) + 1.0f;
    return a2_0 / (3.1415927410125732f * d_3 * d_3);
}


#line 225
float G1_0(float cosT_8, float alpha_5)
{
    float c2_1 = cosT_8 * cosT_8;

    return 2.0f / (1.0f + sqrt(1.0f + alpha_5 * alpha_5 * ((1.0f - c2_1) / max(c2_1, 9.99999993922529029e-09f))));
}


#line 504
struct Lobes_0
{
    float3 diffuse_0;
    float3 specular_0;
};


#line 588
Lobes_0 evalLobes_0(const Surface_0 thread* s_6, float3 woL_1, float3 wiL_0, KernelContext_0 thread* kernelContext_34)
{
    float3 hh_0 = normalize(woL_1 + wiL_0);
    float _S345 = max(dot(woL_1, hh_0), 0.0f);

    float _S346 = woL_1.z;

#line 593
    float _S347 = 4.0f * _S346;

#line 593
    float core_0 = DAniso_0(hh_0, s_6->alphaX_2, s_6->alphaY_1) * G1Aniso_0(woL_1, s_6->alphaX_2, s_6->alphaY_1) * G1Aniso_0(wiL_0, s_6->alphaX_2, s_6->alphaY_1) / _S347;

#line 593
    float _S348 = s_6->transmission_2;

    thread Lobes_0 l_1;

#line 595
    float _S349 = s_6->metallic_2;

#line 595
    float3 _S350 = s_6->albedo_3;
    float3 _S351 = float3(s_6->metallic_2)  * schlick_0(s_6->albedo_3, _S345);

#line 596
    float3 _S352 = multiscatterFactor_0(s_6, _S346, kernelContext_34);
    float _S353 = 1.0f - _S349;

#line 597
    float _S354 = 1.0f - _S348;

#line 596
    (&l_1)->specular_0 = _S351 * _S352 * float3(core_0)  + float3((_S353 * (_S348 * fresnelDielectric_0(_S345, s_6->eta_1) * s_6->tComp_0 + _S354 * fresnelDielectric_0(_S345, s_6->ior_5)) * core_0)) ;

    float _S355 = wiL_0.z;

#line 598
    (&l_1)->diffuse_0 = float3((_S353 * _S354 * (1.0f - s_6->fSelEval_0)))  * _S350 * float3((_S355 / 3.1415927410125732f)) ;

#line 598
    float _S356 = s_6->sheenP_0;

    if((s_6->sheenP_0) > 0.0f)
    {

#line 600
        float3 _S357 = float3((1.0f - _S356)) ;

        (&l_1)->specular_0 = _S357 * (&l_1)->specular_0 + s_6->sheenColor_1 * float3(sheenCore_0(_S346, _S355, hh_0.z, s_6->sheenAlpha_0)) ;
        (&l_1)->diffuse_0 = (&l_1)->diffuse_0 * _S357;

#line 600
    }

#line 600
    float _S358 = s_6->coat_1;

#line 605
    if((s_6->coat_1) > 0.0f)
    {

#line 605
        float3 _S359 = float3((1.0f - s_6->coatAtten_0)) ;



        (&l_1)->specular_0 = _S359 * (&l_1)->specular_0 + float3((_S358 * fresnelDielectric_0(_S345, 1.5f) * (D_0(hh_0.z, s_6->coatAlpha_0) * G1_0(_S346, s_6->coatAlpha_0) * G1_0(_S355, s_6->coatAlpha_0) / _S347))) ;
        (&l_1)->diffuse_0 = (&l_1)->diffuse_0 * _S359;

#line 605
    }

#line 612
    return l_1;
}


#line 645
float3 evalReflective_0(const Surface_0 thread* s_7, float3 woL_2, float3 wiL_1, KernelContext_0 thread* kernelContext_35)
{

#line 645
    Lobes_0 _S360 = evalLobes_0(s_7, woL_2, wiL_1, kernelContext_35);


    return _S360.specular_0 + _S360.diffuse_0;
}


#line 747
bool occluded_0(float3 o_3, float3 d_4, float tmax_0, KernelContext_0 thread* kernelContext_36)
{
    bool _S361 = kernelContext_36->params_0[int(81)] == 0U;

#line 749
    uint layer_0 = 0U;

#line 749
    float3 _S362 = o_3;

#line 749
    float _S363 = tmax_0;
    for(;;)
    {

#line 750
        if(layer_0 < 8U)
        {
        }
        else
        {

#line 750
            break;
        }
        thread RayDesc_0 ray_1;
        (&ray_1)->Origin_0 = _S362;
        (&ray_1)->Direction_0 = d_4;
        (&ray_1)->TMin_0 = 0.0f;
        (&ray_1)->TMax_0 = _S363;
        thread raytracing::intersection_query<raytracing::triangle_data, raytracing::instancing> q_2;
        (&q_2)->reset({ (ray_1.Origin_0), (ray_1.Direction_0), (ray_1.TMin_0), (ray_1.TMax_0) }, (kernelContext_36->scene_0), (16U), _slang_ray_flags_to_intersection_params((5U)));
        for(;;)
        {

#line 759
            bool _S364 = ((&q_2)->next());

#line 759
            if(_S364)
            {
            }
            else
            {

#line 759
                break;
            }

#line 759
        }
        uint _S365 = (_slang_committed_intersection_type_to_uint((&q_2)->get_committed_intersection_type()));

#line 760
        if(_S365 != 1U)
        {

#line 761
            return false;
        }

#line 762
        if(_S361)
        {

#line 763
            return true;
        }

#line 764
        uint _S366 = ((&q_2)->get_committed_instance_id());

#line 764
        uint _S367 = ((&q_2)->get_committed_primitive_id());

#line 764
        float2 _S368 = ((&q_2)->get_committed_triangle_barycentric_coord());

#line 764
        float _S369 = opacityAt_0(_S366, _S367, _S368, kernelContext_36);
        if(_S369 >= 1.0f)
        {

#line 766
            return true;
        }
        uint h_4 = (((((((as_type<uint>((_S362.x))) * 73856093U) ^ ((as_type<uint>((_S362.y))) * 19349663U)) ^ ((as_type<uint>((_S362.z))) * 83492791U)) ^ ((as_type<uint>((d_4.x))) * 2654435761U)) ^ ((as_type<uint>((d_4.y))) * 40503U)) ^ ((as_type<uint>((d_4.z))) * 2246822519U)) ^ (layer_0 * 3266489917U);

        uint h_5 = (h_4 ^ (h_4 >> 16U)) * 2146121005U;

        uint h_6 = (h_5 ^ (h_5 >> 15U)) * 2221713035U;

        if((float((h_6 ^ (h_6 >> 16U)) >> 8U) * 5.9604644775390625e-08f) < _S369)
        {

#line 775
            return true;
        }

#line 776
        float _S370 = ((&q_2)->get_committed_distance());

#line 776
        float adv_0 = _S370 + 9.9999997473787516e-05f;
        float3 _S371 = _S362 + d_4 * float3(adv_0) ;
        float _S372 = _S363 - adv_0;
        if(_S372 <= 0.0f)
        {

#line 780
            return false;
        }

#line 750
        layer_0 = layer_0 + 1U;

#line 750
        _S362 = _S371;

#line 750
        _S363 = _S372;

#line 750
    }

#line 782
    return true;
}


#line 707
float reflectivePdf_0(const Surface_0 thread* s_8, float3 woL_3, float3 wiL_2)
{
    float3 hh_1 = normalize(woL_3 + wiL_2);

    float _S373 = woL_3.z;

#line 711
    float _S374 = 4.0f * _S373;

    float _S375 = 1.0f - s_8->metallic_2;

#line 713
    float _S376 = 1.0f - s_8->transmission_2;
    float _S377 = wiL_2.z;
    float q_3 = (s_8->metallic_2 + _S375 * (s_8->transmission_2 * fresnelDielectric_0(max(dot(woL_3, hh_1), 0.0f), s_8->eta_1) + _S376 * s_8->fSel_0)) * (G1Aniso_0(woL_3, s_8->alphaX_2, s_8->alphaY_1) * DAniso_0(hh_1, s_8->alphaX_2, s_8->alphaY_1) / _S374) + _S375 * _S376 * (1.0f - s_8->fSel_0) * _S377 / 3.1415927410125732f;

#line 715
    float _S378 = s_8->sheenP_0;

#line 715
    float q_4;
    if((s_8->sheenP_0) > 0.0f)
    {

#line 716
        q_4 = (1.0f - _S378) * q_3 + _S378 * _S377 / 3.1415927410125732f;

#line 716
    }
    else
    {

#line 716
        q_4 = q_3;

#line 716
    }

    if((s_8->coat_1) > 0.0f)
    {

#line 718
        q_4 = (1.0f - s_8->coatP_0) * q_4 + s_8->coatP_0 * (G1_0(_S373, s_8->coatAlpha_0) * D_0(hh_1.z, s_8->coatAlpha_0) / _S374);

#line 718
    }

#line 723
    return q_4;
}


#line 129
float3 clampIndirect_0(uint depth_0, float3 c_4, KernelContext_0 thread* kernelContext_37)
{
    float limit_0 = (as_type<float>((kernelContext_37->params_0[int(83)])));

#line 131
    bool _S379;
    if(depth_0 > 0U)
    {

#line 132
        _S379 = limit_0 > 0.0f;

#line 132
    }
    else
    {

#line 132
        _S379 = false;

#line 132
    }

#line 132
    float3 _S380;

#line 132
    if(_S379)
    {
        float _S381 = max(c_4.x, max(c_4.y, c_4.z));
        if(_S381 > limit_0)
        {

#line 135
            _S380 = c_4 * float3((limit_0 / _S381)) ;

#line 135
        }
        else
        {

#line 135
            _S380 = c_4;

#line 135
        }

#line 132
    }
    else
    {

#line 132
        _S380 = c_4;

#line 132
    }

#line 138
    return _S380;
}


#line 334 "shaders/include/vcm_core.slang"
void vcmAtomicAddFloat_0(uint idx_0, float val_0, KernelContext_0 thread* kernelContext_38)
{

#line 334
    bool _S382;

    if(val_0 == 0.0f)
    {

#line 336
        _S382 = true;

#line 336
    }
    else
    {

#line 336
        _S382 = isnan(val_0);

#line 336
    }

#line 336
    if(_S382)
    {

#line 336
        _S382 = true;

#line 336
    }
    else
    {

#line 336
        _S382 = isinf(val_0);

#line 336
    }

#line 336
    if(_S382)
    {

#line 337
        return;
    }

#line 337
    uint expected_0 = *(kernelContext_38->vcmLightImage_0+idx_0);

#line 337
    uint iter_0 = 0U;

    for(;;)
    {

#line 339
        if(iter_0 < 64U)
        {
        }
        else
        {

#line 339
            break;
        }


        uint original_0;
        {
        uint _metal_cas_comparand = expected_0;
        atomic_compare_exchange_weak_explicit(((atomic_uint device*)(kernelContext_38->vcmLightImage_0+idx_0)), &_metal_cas_comparand, (as_type<uint>(((as_type<float>((expected_0))) + val_0))), memory_order_relaxed, memory_order_relaxed);
        original_0 = _metal_cas_comparand;
        }

#line 344
        if(original_0 == expected_0)
        {

#line 345
            return;
        }

#line 339
        uint _S383 = iter_0 + 1U;

#line 339
        expected_0 = original_0;

#line 339
        iter_0 = _S383;

#line 339
    }

#line 348
    return;
}


#line 350
void vcmSplatPixel_0(uint pixel_1, float3 rad_0, KernelContext_0 thread* kernelContext_39)
{

#line 350
    bool _S384;

    if(any(isnan(rad_0)))
    {

#line 352
        _S384 = true;

#line 352
    }
    else
    {

#line 352
        _S384 = any(isinf(rad_0));

#line 352
    }

#line 352
    if(_S384)
    {

#line 353
        return;
    }

#line 354
    float3 _S385 = max(rad_0, float3(0.0f) );
    float _S386 = _S385.x;

#line 355
    float _S387 = _S385.y;

#line 355
    float _S388 = _S385.z;

#line 355
    if((_S386 + _S387 + _S388) <= 0.0f)
    {

#line 356
        return;
    }

#line 357
    uint base_2 = 3U * pixel_1;

#line 357
    vcmAtomicAddFloat_0(base_2, _S386, kernelContext_39);

#line 357
    vcmAtomicAddFloat_0(base_2 + 1U, _S387, kernelContext_39);

#line 357
    vcmAtomicAddFloat_0(base_2 + 2U, _S388, kernelContext_39);



    return;
}


#line 49
uint vcmGuideWriteBase_0(KernelContext_0 thread* kernelContext_40)
{

#line 49
    return ((kernelContext_40->vcmParams_0[int(2)] + 1U) & 1U) * 4112U;
}


#line 71
void vcmRecordGuideFeedback_0(uint guideKey_1, float3 contrib_0, KernelContext_0 thread* kernelContext_41)
{

#line 71
    bool _S389 = vcmGuideEnabled_0(kernelContext_41);

    if(!_S389)
    {

#line 74
        return;
    }

#line 75
    uint slot_2 = guideKey_1 >> 16U;
    if(slot_2 >= 14U)
    {

#line 77
        return;
    }

#line 78
    float l_2 = lum_0(contrib_0);

#line 78
    bool _S390;
    if(l_2 <= 9.99999997475242708e-07f)
    {

#line 79
        _S390 = true;

#line 79
    }
    else
    {

#line 79
        _S390 = isnan(l_2);

#line 79
    }

#line 79
    if(_S390)
    {

#line 79
        _S390 = true;

#line 79
    }
    else
    {

#line 79
        _S390 = isinf(l_2);

#line 79
    }

#line 79
    if(_S390)
    {

#line 80
        return;
    }

#line 81
    uint bin_1 = guideKey_1 & 255U;
    uint score_0 = clamp(uint(l_2 * 32.0f) + 1U, 1U, 512U);

#line 82
    uint _S391 = vcmGuideWriteBase_0(kernelContext_41);
    uint _S392 = atomic_fetch_add_explicit(((atomic_uint device*)(kernelContext_41->vcmGuideHist_0+(_S391 + slot_2 * 256U + bin_1))), score_0, memory_order_relaxed);
    return;
}


#line 280 "shaders/include/pt_core.slang"
float3 sampleVndfAniso_0(float3 wo_1, float ax_2, float ay_2, float u1_4, float u2_4)
{
    float3 vh_0 = normalize(float3(ax_2 * wo_1.x, ay_2 * wo_1.y, wo_1.z));
    float _S393 = vh_0.x;

#line 283
    float _S394 = vh_0.y;

#line 283
    float lensq_0 = _S393 * _S393 + _S394 * _S394;

#line 283
    float3 t1_0;
    if(lensq_0 > 0.0f)
    {

#line 284
        t1_0 = float3(- _S394, _S393, 0.0f) * float3(rsqrt(lensq_0)) ;

#line 284
    }
    else
    {

#line 284
        t1_0 = float3(1.0f, 0.0f, 0.0f);

#line 284
    }

    float r_4 = sqrt(u1_4);
    float phi_13 = 6.2831854820251465f * u2_4;
    float a_6 = r_4 * cos(phi_13);

    float s_9 = 0.5f * (1.0f + vh_0.z);
    float _S395 = 1.0f - a_6 * a_6;

#line 291
    float b_2 = (1.0f - s_9) * sqrt(_S395) + s_9 * (r_4 * sin(phi_13));
    float3 nh_0 = float3(a_6)  * t1_0 + float3(b_2)  * cross(vh_0, t1_0) + float3(sqrt(max(0.0f, _S395 - b_2 * b_2)))  * vh_0;
    return normalize(float3(ax_2 * nh_0.x, ay_2 * nh_0.y, max(0.0f, nh_0.z)));
}

float3 sampleVndf_0(float3 wo_2, float alpha_6, float u1_5, float u2_5)
{
    return sampleVndfAniso_0(wo_2, alpha_6, alpha_6, u1_5, u2_5);
}


#line 845 "shaders/include/vcm_core.slang"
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

VcmBsdfSample_0 vcmSampleBsdf_0(const VcmHitInfo_0 thread* hi_2, float3 woW_1, bool isLightPath_0, Rng_0 thread* rng_4, KernelContext_0 thread* kernelContext_42)
{
    float3 _S396 = float3(0.0f) ;

#line 860
    thread VcmBsdfSample_0 res_0;

#line 860
    (&res_0)->ok_0 = false;

#line 860
    (&res_0)->wiWorld_0 = _S396;

#line 860
    (&res_0)->weight_0 = _S396;

#line 860
    (&res_0)->pdfFwd_0 = 0.0f;

#line 860
    (&res_0)->pdfRev_0 = 0.0f;

#line 860
    (&res_0)->cosOut_1 = 0.0f;

#line 860
    (&res_0)->isDelta_1 = false;

#line 860
    (&res_0)->refracted_0 = false;

#line 860
    (&res_0)->lobeCls_0 = 0U;
    thread float3 woL_4;

#line 861
    Surface_0 _S397 = vcmMakeSurface_0(hi_2, woW_1, &woL_4, kernelContext_42);

    float coatF_0 = fresnelDielectric_0(woL_4.z, 1.5f);
    float coatBaseScale_0 = (1.0f - _S397.coatAtten_0) / max(1.0f - _S397.coatP_0, 9.9999997473787516e-05f);
    float diffMsScale_0 = (1.0f - _S397.fSelEval_0) / max(1.0f - _S397.fSel_0, 9.9999997473787516e-05f);

#line 865
    float uc_0;

    if((_S397.coat_1) > 0.0f)
    {

#line 867
        float _S398 = Rng_next_0(rng_4);

#line 867
        uc_0 = _S398;

#line 867
    }
    else
    {

#line 867
        uc_0 = 1.0f;

#line 867
    }

#line 867
    float us_0;
    if((_S397.sheenP_0) > 0.0f)
    {

#line 868
        float _S399 = Rng_next_0(rng_4);

#line 868
        us_0 = _S399;

#line 868
    }
    else
    {

#line 868
        us_0 = 1.0f;

#line 868
    }
    float lobe_0 = Rng_next_0(rng_4);
    float u1_6 = Rng_next_0(rng_4);
    float u2_6 = Rng_next_0(rng_4);
    float u3_1 = Rng_next_0(rng_4);

#line 872
    float pdfFwd_1;

#line 872
    bool ok_1;

#line 872
    bool refracted_1;

#line 872
    float3 wiL_3;

#line 872
    float3 w_3;

#line 872
    uint lobeCls_1;

#line 880
    if(uc_0 < (_S397.coatP_0))
    {
        float3 h_7 = sampleVndf_0(woL_4, _S397.coatAlpha_0, u1_6, u2_6);
        float woh_0 = dot(woL_4, h_7);
        float3 wiL_4 = float3((2.0f * woh_0))  * h_7 - woL_4;
        float _S400 = wiL_4.z;
        float3 _S401 = float3((fresnelDielectric_0(woh_0, 1.5f) / max(coatF_0, 9.9999997473787516e-06f) * G1_0(max(_S400, 0.0f), _S397.coatAlpha_0))) ;

#line 886
        ok_1 = _S400 > 0.0f;

#line 886
        wiL_3 = wiL_4;

#line 886
        refracted_1 = false;

#line 886
        lobeCls_1 = 1U;

#line 886
        w_3 = _S401;

#line 880
    }
    else
    {

#line 888
        if(us_0 < (_S397.sheenP_0))
        {
            float3 wiL_5 = cosineLocal_0(u1_6, u2_6);

            float _S402 = wiL_5.z;

#line 892
            float3 _S403 = _S397.sheenColor_1 * float3(sheenCore_0(woL_4.z, _S402, normalize(woL_4 + wiL_5).z, _S397.sheenAlpha_0))  * float3(3.1415927410125732f)  / float3(max(_S402 * _S397.sheenP_0, 9.99999997475242708e-07f))  * float3(coatBaseScale_0) ;

#line 892
            ok_1 = true;

#line 892
            wiL_3 = wiL_5;

#line 892
            refracted_1 = false;

#line 892
            lobeCls_1 = 1U;

#line 892
            w_3 = _S403;

#line 888
        }
        else
        {



            if(lobe_0 < (_S397.metallic_2))
            {
                float3 h_8 = sampleVndfAniso_0(woL_4, _S397.alphaX_2, _S397.alphaY_1, u1_6, u2_6);
                float woh_1 = dot(woL_4, h_8);
                float3 wiL_6 = float3((2.0f * woh_1))  * h_8 - woL_4;
                bool _S404 = (wiL_6.z) > 0.0f;
                float3 _S405 = schlick_0(_S397.albedo_3, woh_1);

#line 900
                float _S406 = woL_4.z;

#line 900
                thread Surface_0 _S407 = _S397;

#line 900
                float3 _S408 = multiscatterFactor_0(&_S407, _S406, kernelContext_42);

#line 900
                float3 _S409 = _S405 * _S408 * float3(G1Aniso_0(wiL_6, _S397.alphaX_2, _S397.alphaY_1))  * float3(coatBaseScale_0) ;

#line 900
                ok_1 = _S404;

#line 900
                wiL_3 = wiL_6;

#line 900
                refracted_1 = false;

#line 900
                lobeCls_1 = 1U;

#line 900
                w_3 = _S409;

#line 894
            }
            else
            {

#line 902
                if(lobe_0 < (_S397.metallic_2 + (1.0f - _S397.metallic_2) * _S397.transmission_2))
                {
                    float3 h_9 = sampleVndfAniso_0(woL_4, _S397.alphaX_2, _S397.alphaY_1, u1_6, u2_6);
                    float woh_2 = dot(woL_4, h_9);
                    if(u3_1 < (fresnelDielectric_0(woh_2, _S397.eta_1)))
                    {
                        float3 wiL_7 = float3((2.0f * woh_2))  * h_9 - woL_4;

                        float3 _S410 = float3((G1Aniso_0(wiL_7, _S397.alphaX_2, _S397.alphaY_1) * _S397.tComp_0 * coatBaseScale_0)) ;

#line 910
                        ok_1 = (wiL_7.z) > 0.0f;

#line 910
                        wiL_3 = wiL_7;

#line 910
                        refracted_1 = false;

#line 910
                        lobeCls_1 = 1U;

#line 910
                        w_3 = _S410;

#line 906
                    }
                    else
                    {

#line 914
                        float r_5 = 1.0f / _S397.eta_1;
                        float _S411 = r_5 * r_5;

#line 915
                        float k_1 = 1.0f - _S411 * (1.0f - woh_2 * woh_2);
                        float3 wiL_8 = - woL_4 * float3(r_5)  + float3((r_5 * woh_2 - sqrt(max(k_1, 0.0f))))  * h_9;
                        if((wiL_8.z) < 0.0f)
                        {

#line 917
                            ok_1 = k_1 > 0.0f;

#line 917
                        }
                        else
                        {

#line 917
                            ok_1 = false;

#line 917
                        }

#line 922
                        if(isLightPath_0)
                        {

#line 922
                            pdfFwd_1 = 1.0f;

#line 922
                        }
                        else
                        {

#line 922
                            pdfFwd_1 = _S411;

#line 922
                        }
                        float3 _S412 = _S397.albedo_3 * float3(G1Aniso_0(wiL_8, _S397.alphaX_2, _S397.alphaY_1))  * float3(pdfFwd_1)  * float3(_S397.tComp_0)  * float3(coatBaseScale_0) ;

#line 923
                        wiL_3 = wiL_8;

#line 923
                        refracted_1 = true;

#line 923
                        lobeCls_1 = 2U;

#line 923
                        w_3 = _S412;

#line 906
                    }

#line 902
                }
                else
                {

#line 926
                    if(u3_1 < (_S397.fSel_0))
                    {
                        float3 h_10 = sampleVndfAniso_0(woL_4, _S397.alphaX_2, _S397.alphaY_1, u1_6, u2_6);
                        float woh_3 = dot(woL_4, h_10);
                        float3 wiL_9 = float3((2.0f * woh_3))  * h_10 - woL_4;

                        float3 _S413 = float3((fresnelDielectric_0(woh_3, _S397.ior_5) / max(_S397.fSel_0, 9.9999997473787516e-06f) * G1Aniso_0(wiL_9, _S397.alphaX_2, _S397.alphaY_1) * coatBaseScale_0)) ;

#line 932
                        ok_1 = (wiL_9.z) > 0.0f;

#line 932
                        wiL_3 = wiL_9;

#line 932
                        lobeCls_1 = 1U;

#line 932
                        w_3 = _S413;

#line 926
                    }
                    else
                    {

#line 936
                        float3 _S414 = cosineLocal_0(u1_6, u2_6);
                        float3 _S415 = _S397.albedo_3 * float3((diffMsScale_0 * coatBaseScale_0)) ;

#line 937
                        ok_1 = true;

#line 937
                        wiL_3 = _S414;

#line 937
                        lobeCls_1 = 0U;

#line 937
                        w_3 = _S415;

#line 926
                    }

#line 926
                    refracted_1 = false;

#line 902
                }

#line 894
            }

#line 888
        }

#line 880
    }

#line 941
    if(!ok_1)
    {

#line 942
        return res_0;
    }
    float _S416 = wiL_3.z;

#line 944
    float3 _S417 = hi_2->n_4;

#line 944
    float3 wiWorld_1 = normalize(float3(wiL_3.x)  * hi_2->T_0 + float3(wiL_3.y)  * hi_2->B_0 + float3(_S416)  * hi_2->n_4);

#line 944
    float3 _S418 = hi_2->ng_2;
    float side_0 = dot(wiWorld_1, hi_2->ng_2);
    if(refracted_1)
    {

#line 946
        ok_1 = side_0 >= 0.0f;

#line 946
    }
    else
    {

#line 946
        ok_1 = side_0 <= 0.0f;

#line 946
    }

#line 946
    if(ok_1)
    {

#line 947
        return res_0;
    }

#line 947
    thread Surface_0 _S419 = _S397;

#line 947
    bool _S420 = vcmIsPureSpecular_0(&_S419);

#line 947
    bool isDelta_2;


    if(refracted_1)
    {

#line 950
        isDelta_2 = true;

#line 950
    }
    else
    {

#line 950
        isDelta_2 = _S420;

#line 950
    }
    float _S421 = max(abs(_S416), 9.9999997473787516e-05f);

#line 951
    float pdfRev_1;



    if(!isDelta_2)
    {

#line 955
        thread Surface_0 _S422 = _S397;

#line 955
        float _S423 = reflectivePdf_0(&_S422, woL_4, wiL_3);

        float _S424 = max(_S423, 9.99999997475242708e-07f);
        thread float3 revWoL_0;

#line 958
        Surface_0 _S425 = vcmMakeSurface_0(hi_2, wiWorld_1, &revWoL_0, kernelContext_42);

#line 958
        thread Surface_0 _S426 = _S425;

#line 958
        float _S427 = reflectivePdf_0(&_S426, revWoL_0, woL_4);

        float _S428 = max(_S427, 9.99999997475242708e-07f);

        if(isLightPath_0)
        {

#line 962
            thread Surface_0 _S429 = _S425;

#line 962
            float3 _S430 = evalReflective_0(&_S429, revWoL_0, woL_4, kernelContext_42);

#line 962
            w_3 = _S430 / float3(_S424)  * float3((abs(side_0) / max(abs(dot(woW_1, _S418)), 9.9999997473787516e-05f))) ;

#line 962
        }

#line 962
        pdfFwd_1 = _S424;

#line 962
        pdfRev_1 = _S428;

#line 955
    }
    else
    {

#line 972
        if(isLightPath_0)
        {

#line 972
            w_3 = w_3 * float3(clamp(abs(dot(woW_1, _S417)) * abs(side_0) / max(abs(dot(woW_1, _S418)) * abs(dot(wiWorld_1, _S417)), 9.9999997473787516e-05f), 0.0f, 4.0f)) ;

#line 972
        }

#line 972
        pdfFwd_1 = 1.0f;

#line 972
        pdfRev_1 = 1.0f;

#line 955
    }

#line 981
    (&res_0)->ok_0 = true;
    (&res_0)->wiWorld_0 = wiWorld_1;
    (&res_0)->weight_0 = w_3;
    (&res_0)->pdfFwd_0 = pdfFwd_1;
    (&res_0)->pdfRev_0 = pdfRev_1;
    (&res_0)->cosOut_1 = _S421;
    (&res_0)->isDelta_1 = isDelta_2;
    (&res_0)->refracted_0 = refracted_1;
    (&res_0)->lobeCls_0 = lobeCls_1;
    return res_0;
}


#line 364
uint vcmOctEncode_0(float3 n_6)
{
    float _S431 = n_6.z;
    float2 p_6 = n_6.xy * float2((1.0f / max(abs(n_6.x) + abs(n_6.y) + abs(_S431), 9.99999993922529029e-09f))) ;

#line 367
    float2 p_7;
    if(_S431 < 0.0f)
    {

#line 368
        float _S432;

        if((p_6.x) >= 0.0f)
        {

#line 370
            _S432 = 1.0f;

#line 370
        }
        else
        {

#line 370
            _S432 = -1.0f;

#line 370
        }

#line 370
        float _S433;

#line 370
        if((p_6.y) >= 0.0f)
        {

#line 370
            _S433 = 1.0f;

#line 370
        }
        else
        {

#line 370
            _S433 = -1.0f;

#line 370
        }

#line 370
        p_7 = (float2(1.0f)  - abs(p_6.yx)) * float2(_S432, _S433);

#line 368
    }
    else
    {

#line 368
        p_7 = p_6;

#line 368
    }

#line 375
    return (uint(clamp(int(round(p_7.x * 32767.0f)), int(-32767), int(32767))) & 65535U) | ((uint(clamp(int(round(p_7.y * 32767.0f)), int(-32767), int(32767))) & 65535U) << 16U);
}


#line 392
uint vcmPackHalf2_0(float a_7, float b_3)
{
    return ((uint(as_type<ushort>((half)((a_7))))) & 65535U) | (((uint(as_type<ushort>((half)((b_3))))) & 65535U) << 16U);
}


#line 411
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
    float3 albedo_4;
    float rough_3;
    float metallic_3;
    float ior_6;
    float coat_2;
    float coatRough_1;
    uint guideKey_2;
};

void vcmStoreLightVertex_0(uint idx_1, const VcmLightVertex_0 thread* v_7, KernelContext_0 thread* kernelContext_43)
{
    uint o_4 = idx_1 * 20U;

#line 436
    float3 _S434 = v_7->pos_1;
    *(kernelContext_43->vcmLightVerts_0+o_4) = (as_type<uint>((v_7->pos_1.x)));
    *(kernelContext_43->vcmLightVerts_0+(o_4 + 1U)) = (as_type<uint>((_S434.y)));
    *(kernelContext_43->vcmLightVerts_0+(o_4 + 2U)) = (as_type<uint>((_S434.z)));
    *(kernelContext_43->vcmLightVerts_0+(o_4 + 3U)) = (((v_7->pathLen_1) & 255U) | (((v_7->flags_0) & 255U) << 8U)) | (((v_7->matIdx_2) & 65535U) << 16U);

#line 440
    float4 _S435 = v_7->thr_1;
    *(kernelContext_43->vcmLightVerts_0+(o_4 + 4U)) = (as_type<uint>((v_7->thr_1.x)));
    *(kernelContext_43->vcmLightVerts_0+(o_4 + 5U)) = (as_type<uint>((_S435.y)));
    *(kernelContext_43->vcmLightVerts_0+(o_4 + 6U)) = (as_type<uint>((_S435.z)));
    *(kernelContext_43->vcmLightVerts_0+(o_4 + 7U)) = (as_type<uint>((_S435.w)));
    *(kernelContext_43->vcmLightVerts_0+(o_4 + 8U)) = (as_type<uint>((v_7->dVCM_1)));
    *(kernelContext_43->vcmLightVerts_0+(o_4 + 9U)) = (as_type<uint>((v_7->dVC_1)));
    *(kernelContext_43->vcmLightVerts_0+(o_4 + 10U)) = (as_type<uint>((v_7->dVM_1)));
    *(kernelContext_43->vcmLightVerts_0+(o_4 + 11U)) = (as_type<uint>((v_7->lambdaHero_0)));
    *(kernelContext_43->vcmLightVerts_0+(o_4 + 12U)) = vcmOctEncode_0(v_7->wo_3);
    *(kernelContext_43->vcmLightVerts_0+(o_4 + 13U)) = vcmOctEncode_0(v_7->ns_3);
    *(kernelContext_43->vcmLightVerts_0+(o_4 + 14U)) = vcmOctEncode_0(v_7->ng_5);

#line 451
    float3 _S436 = v_7->albedo_4;
    *(kernelContext_43->vcmLightVerts_0+(o_4 + 15U)) = vcmPackHalf2_0(v_7->albedo_4.x, v_7->albedo_4.y);
    *(kernelContext_43->vcmLightVerts_0+(o_4 + 16U)) = vcmPackHalf2_0(_S436.z, v_7->rough_3);
    *(kernelContext_43->vcmLightVerts_0+(o_4 + 17U)) = vcmPackHalf2_0(v_7->metallic_3, v_7->ior_6);
    *(kernelContext_43->vcmLightVerts_0+(o_4 + 18U)) = vcmPackHalf2_0(v_7->coat_2, v_7->coatRough_1);
    *(kernelContext_43->vcmLightVerts_0+(o_4 + 19U)) = v_7->guideKey_2;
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
[[kernel]] void vcm_light_trace(uint3 tid_0 [[thread_position_in_grid]], uint device* vcmParams_1 [[buffer(20)]], uint device* params_1 [[buffer(7)]], uint device* vcmLightPaths_1 [[buffer(22)]], float device* vcmLightWeights_1 [[buffer(25)]], uint device* lights_1 [[buffer(6)]], uint device* vcmGuideHist_1 [[buffer(28)]], float device* emitCdf_1 [[buffer(10)]], float device* emitters_1 [[buffer(9)]], float device* envMarginal_1 [[buffer(12)]], float device* envCond_1 [[buffer(13)]], float device* envPixels_1 [[buffer(11)]], metal::raytracing::acceleration_structure<metal::raytracing::instancing> scene_1 [[buffer(1)]], uint device* instances_1 [[buffer(4)]], float device* materials_1 [[buffer(5)]], uint device* indices_1 [[buffer(3)]], float device* uvs_1 [[buffer(14)]], uint device* texInfo_1 [[buffer(15)]], TexHeap_default_0 constant* texHeap_1 [[buffer(0)]], float device* positions_1 [[buffer(2)]], float device* vnormals_1 [[buffer(16)]], uint device* vcmLightImage_1 [[buffer(23)]], uint device* vcmCounters_1 [[buffer(24)]], uint device* vcmLightVerts_1 [[buffer(21)]], uint device* vcmGridCounts_1 [[buffer(26)]])
{

#line 11
    uint storedCount_0;

#line 11
    uint i_5;

#line 11
    thread KernelContext_0 kernelContext_44;

#line 11
    (&kernelContext_44)->vcmParams_0 = vcmParams_1;

#line 11
    (&kernelContext_44)->params_0 = params_1;

#line 11
    (&kernelContext_44)->vcmLightPaths_0 = vcmLightPaths_1;

#line 11
    (&kernelContext_44)->vcmLightWeights_0 = vcmLightWeights_1;

#line 11
    (&kernelContext_44)->lights_0 = lights_1;

#line 11
    (&kernelContext_44)->vcmGuideHist_0 = vcmGuideHist_1;

#line 11
    (&kernelContext_44)->emitCdf_0 = emitCdf_1;

#line 11
    (&kernelContext_44)->emitters_0 = emitters_1;

#line 11
    (&kernelContext_44)->envMarginal_0 = envMarginal_1;

#line 11
    (&kernelContext_44)->envCond_0 = envCond_1;

#line 11
    (&kernelContext_44)->envPixels_0 = envPixels_1;

#line 11
    (&kernelContext_44)->scene_0 = scene_1;

#line 11
    (&kernelContext_44)->instances_0 = instances_1;

#line 11
    (&kernelContext_44)->materials_0 = materials_1;

#line 11
    (&kernelContext_44)->indices_0 = indices_1;

#line 11
    (&kernelContext_44)->uvs_0 = uvs_1;

#line 11
    (&kernelContext_44)->texInfo_0 = texInfo_1;

#line 11
    (&kernelContext_44)->texHeap_0 = texHeap_1;

#line 11
    (&kernelContext_44)->positions_0 = positions_1;

#line 11
    (&kernelContext_44)->vnormals_0 = vnormals_1;

#line 11
    (&kernelContext_44)->vcmLightImage_0 = vcmLightImage_1;

#line 11
    (&kernelContext_44)->vcmCounters_0 = vcmCounters_1;

#line 11
    (&kernelContext_44)->vcmLightVerts_0 = vcmLightVerts_1;

#line 11
    (&kernelContext_44)->vcmGridCounts_0 = vcmGridCounts_1;

    uint pathId_0 = tid_0.x;

    if(pathId_0 >= vcmParams_1[int(0)])
    {

#line 16
        return;
    }
    uint maxLightVerts_0 = (&kernelContext_44)->vcmParams_0[int(1)];
    uint iteration_0 = (&kernelContext_44)->vcmParams_0[int(2)];
    uint maxDepth_0 = (&kernelContext_44)->params_0[int(7)];

#line 20
    float _S437 = vpf_0(11U, &kernelContext_44);

#line 20
    float _S438 = vpf_0(12U, &kernelContext_44);

#line 20
    float _S439 = vpf_0(18U, &kernelContext_44);

#line 20
    float _S440 = vpf_0(23U, &kernelContext_44);

#line 20
    float _S441 = vpf_0(25U, &kernelContext_44);

#line 20
    float _S442 = vpf_0(26U, &kernelContext_44);

#line 20
    bool _S443 = vcmVcEnabled_0(&kernelContext_44);

#line 20
    bool _S444 = vcmVmEnabled_0(&kernelContext_44);

#line 20
    bool _S445 = vcmLtEnabled_0(&kernelContext_44);

#line 31
    thread Rng_0 rng_5;
    (&rng_5)->state_0 = pcg_0(pathId_0 ^ (pcg_0((iteration_0 + 1U) * 2654435769U + 2779096485U + (&kernelContext_44)->params_0[int(43)] * 1759714724U)));


    uint _S446 = 2U * pathId_0;

#line 35
    *((&kernelContext_44)->vcmLightPaths_0+_S446) = 0U;
    uint _S447 = _S446 + 1U;

#line 36
    *((&kernelContext_44)->vcmLightPaths_0+_S447) = 0U;

    if(maxDepth_0 < 2U)
    {

#line 39
        return;
    }

#line 39
    VcmLightEmission_0 _S448 = vcmSampleLightEmission_0(&rng_5, &kernelContext_44);


    if(!_S448.valid_0)
    {

#line 43
        return;
    }



    thread VcmMisState_0 mis_1 = _S448.mis_0;

#line 63
    thread array<VcmLightVertex_0, int(12)> localVerts_0;

#line 68
    uint _S449 = min(maxDepth_0 - 1U, 31U);

#line 68
    float3 org_4 = _S448.org_0;

#line 68
    float3 dir_12 = _S448.dir_5;

#line 68
    float lambdaDisp_1 = -1.0f;

#line 68
    bool hasSpecularAncestor_0 = false;

#line 68
    uint bounce_0 = 0U;

#line 68
    float pathLen_2 = 0.0f;

#line 68
    float3 thr_2 = _S448.thr_0;

#line 68
    uint storedCount_1 = 0U;
    for(;;)
    {

#line 69
        if(bounce_0 < _S449)
        {
        }
        else
        {

#line 69
            storedCount_0 = storedCount_1;

#line 69
            break;
        }
        uint s_10 = bounce_0 + 2U;

#line 71
        Hit_0 _S450 = traceClosest_0(org_4, dir_12, &kernelContext_44);

        if(!_S450.hit_0)
        {

#line 73
            storedCount_0 = storedCount_1;
            break;
        }

#line 74
        bool _S451;


        if((&kernelContext_44)->params_0[int(81)] != 0U)
        {

#line 77
            float _S452 = opacityAt_0(_S450.inst_0, _S450.prim_0, _S450.bary_0, &kernelContext_44);


            if(_S452 < 1.0f)
            {

#line 80
                float _S453 = Rng_next_0(&rng_5);

#line 80
                _S451 = _S453 >= _S452;

#line 80
            }
            else
            {

#line 80
                _S451 = false;

#line 80
            }

#line 80
            if(_S451)
            {

                float pathLen_3 = pathLen_2 + _S450.t_2;

#line 83
                org_4 = org_4 + dir_12 * float3((_S450.t_2 + 9.9999997473787516e-05f)) ;

#line 83
                pathLen_2 = pathLen_3;

#line 83
                storedCount_0 = storedCount_1;
                bounce_0 = bounce_0 + 1U;

#line 84
                storedCount_1 = storedCount_0;

#line 69
                continue;
            }

#line 77
        }

#line 89
        if(bounce_0 == 0U)
        {

#line 89
            uint _S454 = recvMask_0(_S450.inst_0, &kernelContext_44);

#line 89
            _S451 = ((_S448.lightLinkMask_0) & _S454) == 0U;

#line 89
        }
        else
        {

#line 89
            _S451 = false;

#line 89
        }

#line 89
        if(_S451)
        {

#line 89
            storedCount_0 = storedCount_1;
            break;
        }
        float pathLen_4 = pathLen_2 + _S450.t_2;



        uint miCheck_0 = (&kernelContext_44)->instances_0[_S450.inst_0 * 16U + 2U] * 44U;

#line 96
        bool _S455;
        if(lambdaDisp_1 < 0.0f)
        {

#line 97
            _S455 = (&kernelContext_44)->materials_0[miCheck_0 + 21U] > 0.0f;

#line 97
        }
        else
        {

#line 97
            _S455 = false;

#line 97
        }

#line 97
        bool _S456;

#line 97
        if(_S455)
        {

#line 97
            _S456 = (&kernelContext_44)->materials_0[miCheck_0 + 8U] > 0.0f;

#line 97
        }
        else
        {

#line 97
            _S456 = false;

#line 97
        }

#line 97
        float3 thr_3;

#line 97
        float lambdaDisp_2;

#line 97
        if(_S456)
        {
            float lambdaDisp_3 = Rng_next_0(&rng_5);
            float3 thr_4 = thr_2 * spectralWeight_0(lambdaDisp_3);

#line 100
            lambdaDisp_2 = lambdaDisp_3;

#line 100
            thr_3 = thr_4;

#line 97
        }
        else
        {

#line 97
            lambdaDisp_2 = lambdaDisp_1;

#line 97
            thr_3 = thr_2;

#line 97
        }

#line 97
        thread Hit_0 _S457 = _S450;

#line 97
        VcmHitInfo_0 _S458 = vcmDecodeHit_0(&_S457, org_4, dir_12, pathLen_4, lambdaDisp_2, &kernelContext_44);

#line 104
        float3 wo_4 = - dir_12;
        float _S459 = max(abs(dot(_S458.n_4, wo_4)), 9.9999997473787516e-05f);

#line 105
        bool _S460;



        if(bounce_0 > 0U)
        {

#line 109
            _S460 = true;

#line 109
        }
        else
        {

#line 109
            _S460 = _S448.isFinite_0;

#line 109
        }

#line 109
        if(_S460)
        {

#line 110
            (&mis_1)->dVCM_0 = (&mis_1)->dVCM_0 * vcmMis_0(_S450.t_2 * _S450.t_2);

#line 109
        }

        float invCosInMis_0 = 1.0f / vcmMis_0(_S459);
        (&mis_1)->dVCM_0 = (&mis_1)->dVCM_0 * invCosInMis_0;
        (&mis_1)->dVC_0 = (&mis_1)->dVC_0 * invCosInMis_0;
        (&mis_1)->dVM_0 = (&mis_1)->dVM_0 * invCosInMis_0;

#line 114
        thread VcmHitInfo_0 _S461 = _S458;

        thread float3 woL_5;

#line 116
        Surface_0 _S462 = vcmMakeSurface_0(&_S461, wo_4, &woL_5, &kernelContext_44);

#line 116
        thread Surface_0 _S463 = _S462;

#line 116
        bool _S464 = vcmIsPureSpecular_0(&_S463);

#line 116
        float vmFactor_0;

#line 116
        bool _S465;

#line 116
        bool _S466;

#line 116
        bool hasSpecularAncestor_1;



        if(!_S464)
        {

            if(_S443)
            {

#line 123
                _S465 = true;

#line 123
            }
            else
            {

#line 123
                _S465 = _S444;

#line 123
            }

#line 123
            if(_S465)
            {

#line 123
                _S466 = storedCount_1 < 12U;

#line 123
            }
            else
            {

#line 123
                _S466 = false;

#line 123
            }

#line 123
            if(_S466)
            {
                thread VcmLightVertex_0 lv_0;
                (&lv_0)->pos_1 = _S458.p_3;
                (&lv_0)->pathLen_1 = s_10;
                if(hasSpecularAncestor_0)
                {

#line 128
                    storedCount_0 = 1U;

#line 128
                }
                else
                {

#line 128
                    storedCount_0 = 0U;

#line 128
                }
                if(_S458.outside_0)
                {

#line 129
                    i_5 = 4U;

#line 129
                }
                else
                {

#line 129
                    i_5 = 0U;

#line 129
                }

#line 128
                (&lv_0)->flags_0 = storedCount_0 | i_5;

                (&lv_0)->matIdx_2 = _S458.matIdx_0;
                (&lv_0)->thr_1 = float4(thr_3, 0.0f);
                (&lv_0)->dVCM_1 = (&mis_1)->dVCM_0;
                (&lv_0)->dVC_1 = (&mis_1)->dVC_0;
                (&lv_0)->dVM_1 = (&mis_1)->dVM_0;
                (&lv_0)->lambdaHero_0 = 0.0f;
                (&lv_0)->wo_3 = wo_4;
                (&lv_0)->ns_3 = _S458.n_4;
                (&lv_0)->ng_5 = _S458.ng_2;
                (&lv_0)->albedo_4 = _S458.albedo_0;
                (&lv_0)->rough_3 = _S458.rough_0;
                (&lv_0)->metallic_3 = _S458.metallic_0;
                (&lv_0)->ior_6 = _S458.ior_1;
                (&lv_0)->coat_2 = _S458.coat_0;
                (&lv_0)->coatRough_1 = _S458.coatRough_0;
                (&lv_0)->guideKey_2 = _S448.guideKey_0;
                localVerts_0[storedCount_1] = lv_0;

#line 146
                storedCount_0 = storedCount_1 + 1U;

#line 123
            }
            else
            {

#line 123
                storedCount_0 = storedCount_1;

#line 123
            }

#line 151
            if(_S445)
            {

#line 151
                hasSpecularAncestor_1 = s_10 <= maxDepth_0;

#line 151
            }
            else
            {

#line 151
                hasSpecularAncestor_1 = false;

#line 151
            }

#line 151
            if(hasSpecularAncestor_1)
            {

#line 151
                VcmCamProj_0 _S467 = vcmProjectToCamera_0(_S458.p_3, _S458.ng_2, &rng_5, &kernelContext_44);


                if(_S467.valid_1)
                {

                    if((dot(_S458.n_4, _S467.dirToCam_0)) > 9.9999997473787516e-06f)
                    {

#line 157
                        thread VcmHitInfo_0 _S468 = _S458;

                        thread float3 woCamL_0;

#line 159
                        Surface_0 _S469 = vcmMakeSurface_0(&_S468, _S467.dirToCam_0, &woCamL_0, &kernelContext_44);

                        float3 wiLightL_0 = float3(dot(wo_4, _S458.T_0), dot(wo_4, _S458.B_0), max(dot(wo_4, _S458.n_4), 9.9999997473787516e-06f));

#line 161
                        thread Surface_0 _S470 = _S469;

#line 161
                        float3 _S471 = evalReflective_0(&_S470, woCamL_0, wiLightL_0, &kernelContext_44);

                        if((_S471.x + _S471.y + _S471.z) > 0.0f)
                        {

#line 163
                            bool _S472 = occluded_0(_S458.p_3, _S467.dirToCam_0, _S467.distToCam_0 * 0.99900001287460327f, &kernelContext_44);

                            if(!_S472)
                            {

#line 165
                                thread Surface_0 _S473 = _S469;

#line 165
                                float _S474 = reflectivePdf_0(&_S473, woCamL_0, wiLightL_0);


                                if(hasSpecularAncestor_0)
                                {

#line 168
                                    vmFactor_0 = _S441;

#line 168
                                }
                                else
                                {

#line 168
                                    vmFactor_0 = _S437;

#line 168
                                }

#line 173
                                float3 contrib_1 = thr_3 * _S471 * float3((_S467.cameraPdfA_0 / max(abs(dot(wo_4, _S458.ng_2)), 9.9999997473787516e-05f)))  * float3((1.0f / (1.0f + vcmMis_0(_S467.cameraPdfA_0 * _S440) * (vmFactor_0 + (&mis_1)->dVCM_0 + (&mis_1)->dVC_0 * vcmMis_0(_S474))))) ;
                                if(s_10 > 2U)
                                {

#line 174
                                    i_5 = 1U;

#line 174
                                }
                                else
                                {

#line 174
                                    i_5 = 0U;

#line 174
                                }

#line 174
                                float3 _S475 = clampIndirect_0(i_5, contrib_1, &kernelContext_44);

#line 174
                                vcmSplatPixel_0(_S467.pixel_0, _S475, &kernelContext_44);

#line 174
                                vcmRecordGuideFeedback_0(_S448.guideKey_0, _S475 * float3(_S440) , &kernelContext_44);

#line 165
                            }

#line 163
                        }

#line 157
                    }

#line 154
                }

#line 151
            }

#line 120
        }
        else
        {

#line 120
            storedCount_0 = storedCount_1;

#line 120
        }

#line 185
        uint _S476 = bounce_0 + 1U;

#line 185
        if(_S476 >= _S449)
        {

#line 186
            break;
        }

#line 186
        thread VcmHitInfo_0 _S477 = _S458;

#line 186
        VcmBsdfSample_0 _S478 = vcmSampleBsdf_0(&_S477, wo_4, true, &rng_5, &kernelContext_44);



        if(!_S478.ok_0)
        {

#line 191
            break;
        }
        float3 thr_5 = thr_3 * _S478.weight_0;
        if(any(isnan(thr_5)))
        {

#line 194
            _S465 = true;

#line 194
        }
        else
        {

#line 194
            _S465 = any(isinf(thr_5));

#line 194
        }

#line 194
        if(_S465)
        {

#line 194
            _S466 = true;

#line 194
        }
        else
        {

#line 194
            _S466 = (thr_5.x + thr_5.y + thr_5.z) <= 0.0f;

#line 194
        }

#line 194
        if(_S466)
        {

#line 195
            break;
        }
        if(_S478.isDelta_1)
        {


            (&mis_1)->dVCM_0 = 0.0f;
            float cMis_0 = vcmMis_0(_S478.cosOut_1);
            (&mis_1)->dVC_0 = (&mis_1)->dVC_0 * cMis_0;
            (&mis_1)->dVM_0 = (&mis_1)->dVM_0 * cMis_0;

#line 204
            hasSpecularAncestor_1 = true;

#line 197
        }
        else
        {

#line 209
            if(hasSpecularAncestor_0)
            {

#line 209
                vmFactor_0 = _S441;

#line 209
            }
            else
            {

#line 209
                vmFactor_0 = _S437;

#line 209
            }

#line 209
            float vcFactor_0;
            if(hasSpecularAncestor_0)
            {

#line 210
                vcFactor_0 = _S442;

#line 210
            }
            else
            {

#line 210
                vcFactor_0 = _S438;

#line 210
            }
            float invPdf_0 = 1.0f / max(_S478.pdfFwd_0, 9.99999997475242708e-07f);
            float factor_0 = vcmMis_0(_S478.cosOut_1 * invPdf_0);
            float revMis_0 = vcmMis_0(_S478.pdfRev_0);
            (&mis_1)->dVC_0 = factor_0 * ((&mis_1)->dVC_0 * revMis_0 + (&mis_1)->dVCM_0 + vmFactor_0);
            (&mis_1)->dVM_0 = factor_0 * ((&mis_1)->dVM_0 * revMis_0 + (&mis_1)->dVCM_0 * vcFactor_0 + 1.0f);
            (&mis_1)->dVCM_0 = vcmMis_0(invPdf_0);

#line 216
            hasSpecularAncestor_1 = hasSpecularAncestor_0;

#line 197
        }

#line 197
        float3 thr_6;

#line 221
        if(_S476 >= ((&kernelContext_44)->params_0)[int(82)])
        {
            float pr_0 = clamp(max(_S478.weight_0.x, max(_S478.weight_0.y, _S478.weight_0.z)), 0.10000000149011612f, 0.94999998807907104f);
            float _S479 = Rng_next_0(&rng_5);

#line 224
            if(_S479 > pr_0)
            {

#line 225
                break;
            }

#line 225
            thr_6 = thr_5 / float3(pr_0) ;

#line 221
        }
        else
        {

#line 221
            thr_6 = thr_5;

#line 221
        }

#line 221
        float3 _S480;

#line 230
        if(_S478.refracted_0)
        {

#line 230
            _S480 = offsetRayT_0(_S458.hit_1, - _S458.ng_2, _S458.hitT_0);

#line 230
        }
        else
        {

#line 230
            _S480 = _S458.p_3;

#line 230
        }

#line 230
        org_4 = _S480;

#line 230
        dir_12 = _S478.wiWorld_0;

#line 230
        lambdaDisp_1 = lambdaDisp_2;

#line 230
        hasSpecularAncestor_0 = hasSpecularAncestor_1;

#line 230
        pathLen_2 = pathLen_4;

#line 230
        thr_2 = thr_6;

#line 69
        bounce_0 = bounce_0 + 1U;

#line 69
        storedCount_1 = storedCount_0;

#line 69
    }

#line 234
    if(storedCount_0 > 0U)
    {

        uint baseIdx_0 = atomic_fetch_add_explicit(((atomic_uint device*)((&kernelContext_44)->vcmCounters_0+int(0))), storedCount_0, memory_order_relaxed);
        if((baseIdx_0 + storedCount_0) <= maxLightVerts_0)
        {

#line 238
            i_5 = 0U;


            for(;;)
            {

#line 241
                if(i_5 < storedCount_0)
                {
                }
                else
                {

#line 241
                    break;
                }
                uint _S481 = baseIdx_0 + i_5;

#line 243
                uint _S482 = i_5;

#line 243
                thread VcmLightVertex_0 _S483 = localVerts_0[_S482];

#line 243
                vcmStoreLightVertex_0(_S481, &_S483, &kernelContext_44);
                if(_S444)
                {

                    uint _S484 = atomic_fetch_add_explicit(((atomic_uint device*)((&kernelContext_44)->vcmGridCounts_0+vcmCellHash_0(vcmCellCoord_0((&localVerts_0[_S482])->pos_1, _S439)))), 1U, memory_order_relaxed);

#line 244
                }

#line 241
                i_5 = i_5 + 1U;

#line 241
            }

#line 250
            *((&kernelContext_44)->vcmLightPaths_0+_S446) = baseIdx_0;
            *((&kernelContext_44)->vcmLightPaths_0+_S447) = storedCount_0;

#line 238
        }
        else
        {

#line 255
            uint _S485 = atomic_fetch_add_explicit(((atomic_uint device*)((&kernelContext_44)->vcmCounters_0+int(2))), storedCount_0, memory_order_relaxed);

#line 238
        }

#line 234
    }

#line 258
    return;
}

