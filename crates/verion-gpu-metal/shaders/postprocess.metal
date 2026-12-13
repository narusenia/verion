#include <metal_stdlib>
#include <metal_math>
#include <metal_texture>
using namespace metal;

#line 125 "shaders/postprocess.slang"
constant array<int2, int(8)> PROBES_0 = { { int2(int(-8), int(0)), int2(int(8), int(0)), int2(int(0), int(-8)), int2(int(0), int(8)), int2(int(-16), int(-8)), int2(int(16), int(8)), int2(int(-8), int(16)), int2(int(8), int(-16)) } };

#line 39
float cocPixels_0(float depth_0, float focus_0, float cocScale_0)
{

#line 39
    float d_0;


    if(depth_0 > 9.9999997473787516e-06f)
    {

#line 42
        d_0 = depth_0;

#line 42
    }
    else
    {

#line 42
        d_0 = 1.0e+06f;

#line 42
    }
    return clamp(cocScale_0 * abs(d_0 - focus_0) / max(d_0 * focus_0, 9.9999997473787516e-06f), 0.0f, 32.0f);
}


#line 658
struct KernelContext_0
{
    uint device* stylizeParams_0;
    float device* albedoDepth_0;
    float device* inColor_0;
    float device* motionBuf_0;
    uint device* materialIds_0;
    uint device* stylizeHeaders_0;
    float device* uvSdf_0;
    uint device* stylizeTexInfo_0;
    float device* stylizeTexels_0;
    uint device* objectIds_0;
    float device* normals_0;
    float device* coverage_0;
    float device* outBeauty_0;
};


#line 276
float3 loadColor_0(uint w_0, uint h_0, int x_0, int y_0, KernelContext_0 thread* kernelContext_0)
{


    uint j_0 = 3U * (uint(clamp(y_0, int(0), int(h_0) - int(1))) * w_0 + uint(clamp(x_0, int(0), int(w_0) - int(1))));
    return float3(kernelContext_0->inColor_0[j_0], kernelContext_0->inColor_0[j_0 + 1U], kernelContext_0->inColor_0[j_0 + 2U]);
}


#line 22
float lum_0(float3 c_0)
{

#line 22
    return dot(c_0, float3(0.2125999927520752f, 0.71520000696182251f, 0.072200000286102295f));
}


#line 269
float lumaFxaa_0(float3 c_1)
{
    float _S1 = max(lum_0(c_1), 0.0f);

    return sqrt(_S1 / (1.0f + _S1));
}


#line 238
float3 sampleColor_0(uint w_1, uint h_1, float x_1, float y_1, KernelContext_0 thread* kernelContext_1)
{
    uint _S2 = w_1 - 1U;

#line 240
    float cx_0 = clamp(x_1, 0.0f, float(_S2));
    uint _S3 = h_1 - 1U;

#line 241
    float cy_0 = clamp(y_1, 0.0f, float(_S3));
    uint x0_0 = uint(floor(cx_0));
    uint y0_0 = uint(floor(cy_0));
    uint _S4 = min(x0_0 + 1U, _S2);



    uint _S5 = y0_0 * w_1;

#line 248
    uint i00_0 = 3U * (_S5 + x0_0);
    uint i10_0 = 3U * (_S5 + _S4);
    uint _S6 = min(y0_0 + 1U, _S3) * w_1;

#line 250
    uint i01_0 = 3U * (_S6 + x0_0);
    uint i11_0 = 3U * (_S6 + _S4);

#line 256
    float3 _S7 = float3((cx_0 - float(x0_0))) ;

#line 256
    return mix(mix(float3(kernelContext_1->inColor_0[i00_0], kernelContext_1->inColor_0[i00_0 + 1U], kernelContext_1->inColor_0[i00_0 + 2U]), float3(kernelContext_1->inColor_0[i10_0], kernelContext_1->inColor_0[i10_0 + 1U], kernelContext_1->inColor_0[i10_0 + 2U]), _S7), mix(float3(kernelContext_1->inColor_0[i01_0], kernelContext_1->inColor_0[i01_0 + 1U], kernelContext_1->inColor_0[i01_0 + 2U]), float3(kernelContext_1->inColor_0[i11_0], kernelContext_1->inColor_0[i11_0 + 1U], kernelContext_1->inColor_0[i11_0 + 2U]), _S7), float3((cy_0 - float(y0_0))) );
}


#line 285
float3 evalFxaa_0(uint w_2, uint h_2, uint2 tid_0, KernelContext_0 thread* kernelContext_2)
{

#line 285
    float stepMul_0;

    uint _S8 = tid_0.x;

#line 287
    int x_2 = int(_S8);
    uint _S9 = tid_0.y;

#line 288
    int y_2 = int(_S9);

#line 288
    float3 _S10 = loadColor_0(w_2, h_2, x_2, y_2, kernelContext_2);

    float lM_0 = lumaFxaa_0(_S10);
    int _S11 = y_2 - int(1);

#line 291
    float3 _S12 = loadColor_0(w_2, h_2, x_2, _S11, kernelContext_2);

#line 291
    float lN_0 = lumaFxaa_0(_S12);
    int _S13 = y_2 + int(1);

#line 292
    float3 _S14 = loadColor_0(w_2, h_2, x_2, _S13, kernelContext_2);

#line 292
    float lS_0 = lumaFxaa_0(_S14);
    int _S15 = x_2 - int(1);

#line 293
    float3 _S16 = loadColor_0(w_2, h_2, _S15, y_2, kernelContext_2);

#line 293
    float lW_0 = lumaFxaa_0(_S16);
    int _S17 = x_2 + int(1);

#line 294
    float3 _S18 = loadColor_0(w_2, h_2, _S17, y_2, kernelContext_2);

#line 294
    float lE_0 = lumaFxaa_0(_S18);


    float _S19 = max(lM_0, max(max(lN_0, lS_0), max(lW_0, lE_0)));
    float lRange_0 = _S19 - min(lM_0, min(min(lN_0, lS_0), min(lW_0, lE_0)));
    if(lRange_0 < (max(0.031199999153614044f, _S19 * 0.125f)))
    {

#line 300
        return _S10;
    }

#line 300
    float3 _S20 = loadColor_0(w_2, h_2, _S15, _S11, kernelContext_2);

    float lNW_0 = lumaFxaa_0(_S20);

#line 302
    float3 _S21 = loadColor_0(w_2, h_2, _S17, _S11, kernelContext_2);
    float lNE_0 = lumaFxaa_0(_S21);

#line 303
    float3 _S22 = loadColor_0(w_2, h_2, _S15, _S13, kernelContext_2);
    float lSW_0 = lumaFxaa_0(_S22);

#line 304
    float3 _S23 = loadColor_0(w_2, h_2, _S17, _S13, kernelContext_2);
    float lSE_0 = lumaFxaa_0(_S23);

    float lNS_0 = lN_0 + lS_0;
    float lWE_0 = lW_0 + lE_0;
    float subpixRcpRange_0 = 1.0f / lRange_0;
    float subpixNSWE_0 = lNS_0 + lWE_0;
    float _S24 = -2.0f * lM_0;

    float lNESE_0 = lNE_0 + lSE_0;



    float lNWSW_0 = lNW_0 + lSW_0;

#line 326
    bool horzSpan_0 = (abs(-2.0f * lW_0 + lNWSW_0) + (abs(_S24 + lNS_0) * 2.0f + abs(-2.0f * lE_0 + lNESE_0))) >= (abs(-2.0f * lS_0 + (lSW_0 + lSE_0)) + (abs(_S24 + lWE_0) * 2.0f + abs(-2.0f * lN_0 + (lNW_0 + lNE_0))));

#line 326
    float l1_0;
    if(horzSpan_0)
    {

#line 327
        l1_0 = lN_0;

#line 327
    }
    else
    {

#line 327
        l1_0 = lW_0;

#line 327
    }

#line 327
    float l2_0;
    if(horzSpan_0)
    {

#line 328
        l2_0 = lS_0;

#line 328
    }
    else
    {

#line 328
        l2_0 = lE_0;

#line 328
    }
    float grad1_0 = abs(l1_0 - lM_0);
    float grad2_0 = abs(l2_0 - lM_0);
    bool is1Steepest_0 = grad1_0 >= grad2_0;
    float gradScaled_0 = 0.25f * max(grad1_0, grad2_0);

#line 332
    float stepDir_0;

    if(is1Steepest_0)
    {

#line 334
        stepDir_0 = -1.0f;

#line 334
    }
    else
    {

#line 334
        stepDir_0 = 1.0f;

#line 334
    }
    if(is1Steepest_0)
    {
    }
    else
    {

#line 335
        l1_0 = l2_0;

#line 335
    }

#line 335
    float lLocalAvg_0 = 0.5f * (l1_0 + lM_0);

    float _S25 = float(_S8);

#line 337
    float _S26 = float(_S9);

#line 337
    float2 pos_0 = float2(_S25, _S26);

#line 337
    float2 off_0;
    if(horzSpan_0)
    {

#line 338
        off_0 = float2(1.0f, 0.0f);

#line 338
    }
    else
    {

#line 338
        off_0 = float2(0.0f, 1.0f);

#line 338
    }

#line 338
    float2 pos1_0;
    if(horzSpan_0)
    {

#line 339
        pos1_0 = float2(0.0f, stepDir_0 * 0.5f);

#line 339
    }
    else
    {

#line 339
        pos1_0 = float2(stepDir_0 * 0.5f, 0.0f);

#line 339
    }

#line 339
    float2 curPos_0 = pos_0 + pos1_0;

    float2 pos1_1 = curPos_0 - off_0;
    float2 pos2_0 = curPos_0 + off_0;

#line 342
    float3 _S27 = sampleColor_0(w_2, h_2, pos1_1.x, pos1_1.y, kernelContext_2);
    float lEnd1_0 = lumaFxaa_0(_S27) - lLocalAvg_0;

#line 343
    float3 _S28 = sampleColor_0(w_2, h_2, pos2_0.x, pos2_0.y, kernelContext_2);
    float lEnd2_0 = lumaFxaa_0(_S28) - lLocalAvg_0;

    bool _S29 = (abs(lEnd2_0)) >= gradScaled_0;

#line 346
    bool reached1_0 = (abs(lEnd1_0)) >= gradScaled_0;

#line 346
    bool reached2_0 = _S29;

#line 346
    float lEnd1_1 = lEnd1_0;

#line 346
    float lEnd2_1 = lEnd2_0;

#line 346
    int i_0 = int(0);

#line 346
    pos1_0 = pos1_1;

#line 346
    float2 pos2_1 = pos2_0;
    for(;;)
    {

#line 347
        bool _S30;

#line 347
        if(i_0 < int(6))
        {

#line 347
            if(reached1_0)
            {

#line 347
                _S30 = reached2_0;

#line 347
            }
            else
            {

#line 347
                _S30 = false;

#line 347
            }

#line 347
            _S30 = !_S30;

#line 347
        }
        else
        {

#line 347
            _S30 = false;

#line 347
        }

#line 347
        if(_S30)
        {
        }
        else
        {

#line 347
            break;
        }
        if(i_0 < int(3))
        {

#line 349
            stepMul_0 = 1.0f;

#line 349
        }
        else
        {

#line 349
            stepMul_0 = 2.0f;

#line 349
        }
        if(!reached1_0)
        {
            float2 pos1_2 = pos1_0 - off_0 * float2(stepMul_0) ;

#line 352
            float3 _S31 = sampleColor_0(w_2, h_2, pos1_2.x, pos1_2.y, kernelContext_2);
            float lEnd1_2 = lumaFxaa_0(_S31) - lLocalAvg_0;

#line 353
            reached1_0 = (abs(lEnd1_2)) >= gradScaled_0;

#line 353
            lEnd1_1 = lEnd1_2;

#line 353
            pos1_0 = pos1_2;

#line 350
        }

#line 356
        if(!reached2_0)
        {
            float2 pos2_2 = pos2_1 + off_0 * float2(stepMul_0) ;

#line 358
            float3 _S32 = sampleColor_0(w_2, h_2, pos2_2.x, pos2_2.y, kernelContext_2);
            float lEnd2_2 = lumaFxaa_0(_S32) - lLocalAvg_0;

#line 359
            reached2_0 = (abs(lEnd2_2)) >= gradScaled_0;

#line 359
            lEnd2_1 = lEnd2_2;

#line 359
            pos2_1 = pos2_2;

#line 356
        }

#line 347
        i_0 = i_0 + int(1);

#line 347
    }

#line 364
    if(horzSpan_0)
    {

#line 364
        stepMul_0 = _S25 - pos1_0.x;

#line 364
    }
    else
    {

#line 364
        stepMul_0 = _S26 - pos1_0.y;

#line 364
    }

#line 364
    float dist2_0;
    if(horzSpan_0)
    {

#line 365
        dist2_0 = pos2_1.x - _S25;

#line 365
    }
    else
    {

#line 365
        dist2_0 = pos2_1.y - _S26;

#line 365
    }



    float pixelOff_0 = - min(stepMul_0, dist2_0) / max(stepMul_0 + dist2_0, 9.9999997473787516e-06f) + 0.5f;
    bool lMSmaller_0 = lM_0 < lLocalAvg_0;
    if(stepMul_0 < dist2_0)
    {

#line 371
        l1_0 = lEnd1_1;

#line 371
    }
    else
    {

#line 371
        l1_0 = lEnd2_1;

#line 371
    }

#line 371
    float edgeOff_0;
    if((l1_0 < 0.0f) != lMSmaller_0)
    {

#line 372
        edgeOff_0 = pixelOff_0;

#line 372
    }
    else
    {

#line 372
        edgeOff_0 = 0.0f;

#line 372
    }


    float subpixB_0 = clamp(abs((subpixNSWE_0 * 2.0f + lNWSW_0 + lNESE_0) * 0.083333335816860199f - lM_0) * subpixRcpRange_0, 0.0f, 1.0f);
    float subpixC_0 = (-2.0f * subpixB_0 + 3.0f) * subpixB_0 * subpixB_0;


    float _S33 = max(edgeOff_0, subpixC_0 * subpixC_0 * 0.64999997615814209f);
    if(horzSpan_0)
    {

#line 380
        off_0 = float2(0.0f, stepDir_0 * _S33);

#line 380
    }
    else
    {

#line 380
        off_0 = float2(stepDir_0 * _S33, 0.0f);

#line 380
    }

#line 380
    float2 finalPos_0 = pos_0 + off_0;

#line 380
    float3 _S34 = sampleColor_0(w_2, h_2, finalPos_0.x, finalPos_0.y, kernelContext_2);
    return _S34;
}


#line 25
float ign_0(uint2 p_0, uint seed_0)
{

    return fract(52.982917785644531f * fract(dot(float2(p_0) + float2(float(seed_0 & 63U) * 5.5882377624511719f, float((seed_0 >> 6U) & 63U) * 5.5882377624511719f), float2(0.067110560834407806f, 0.0058371499180793762f))));
}


#line 207
float smoothstepRust_0(float e0_0, float e1_0, float x_3)
{
    float t_0 = clamp((x_3 - e0_0) / (e1_0 - e0_0), 0.0f, 1.0f);
    return t_0 * t_0 * (3.0f - 2.0f * t_0);
}


#line 49
float3 evalBokehDof_0(uint w_3, uint h_3, uint2 tid_1, uint pixel_0, float focus_1, float cocScale_1, bool fxaaOn_0, KernelContext_0 thread* kernelContext_3)
{
    float myDepth_0 = kernelContext_3->albedoDepth_0[4U * pixel_0 + 3U];

#line 51
    float _S35;
    if(myDepth_0 > 9.9999997473787516e-06f)
    {

#line 52
        _S35 = myDepth_0;

#line 52
    }
    else
    {

#line 52
        _S35 = 1.0e+06f;

#line 52
    }
    float c0_0 = cocPixels_0(myDepth_0, focus_1, cocScale_1);

    float _S36 = max(c0_0, min(cocScale_1 * 0.11999999731779099f, 18.0f));

#line 55
    bool _S37;
    if(fxaaOn_0)
    {

#line 56
        _S37 = c0_0 < 0.64999997615814209f;

#line 56
    }
    else
    {

#line 56
        _S37 = false;

#line 56
    }

#line 56
    float3 centerCol_0;
    if(_S37)
    {

#line 57
        float3 _S38 = evalFxaa_0(w_3, h_3, tid_1, kernelContext_3);

#line 57
        centerCol_0 = _S38;

#line 57
    }
    else
    {

#line 58
        uint _S39 = 3U * pixel_0;

#line 58
        centerCol_0 = float3(kernelContext_3->inColor_0[_S39], kernelContext_3->inColor_0[_S39 + 1U], kernelContext_3->inColor_0[_S39 + 2U]);

#line 57
    }

    if(_S36 < 0.34999999403953552f)
    {

#line 60
        return centerCol_0;
    }

#line 60
    uint taps_0;

    if(_S36 <= 4.0f)
    {

#line 62
        taps_0 = 24U;

#line 62
    }
    else
    {

#line 62
        if(_S36 <= 10.0f)
        {

#line 62
            taps_0 = 48U;

#line 62
        }
        else
        {

#line 62
            taps_0 = 64U;

#line 62
        }

#line 62
    }
    float _S40 = 1.0f / float(taps_0);

    float _S41 = ign_0(tid_1 + uint2(17U, 31U), 0U);
    float _S42 = ign_0(tid_1, 0U) * 6.2831854820251465f;


    float centerW_0 = 1.0f / max(1.0f, c0_0 * 0.34999999403953552f);
    float3 _S43 = centerCol_0 * float3(centerW_0) ;

    float _S44 = float(tid_1.x);

#line 72
    float _S45 = float(tid_1.y);

#line 72
    uint s_0 = 0U;

#line 72
    float3 sum_0 = _S43;

#line 72
    float wSum_0 = centerW_0;

    for(;;)
    {

#line 74
        if(s_0 < taps_0)
        {
        }
        else
        {

#line 74
            break;
        }
        float _S46 = float(s_0);

        float dist_0 = sqrt((_S46 + 0.25f + 0.5f * fract(_S41 + _S46 * 0.6180340051651001f)) * _S40) * _S36;
        float ang_0 = _S42 + _S46 * 2.3999631404876709f;
        float sx_0 = clamp(_S44 + cos(ang_0) * dist_0, 0.0f, float(w_3 - 1U));
        float sy_0 = clamp(_S45 + sin(ang_0) * dist_0, 0.0f, float(h_3 - 1U));



        float sDepth_0 = kernelContext_3->albedoDepth_0[4U * (uint(clamp(int(round(sy_0)), int(0), int(h_3) - int(1))) * w_3 + uint(clamp(int(round(sx_0)), int(0), int(w_3) - int(1)))) + 3U];

#line 85
        float sZ_0;
        if(sDepth_0 > 9.9999997473787516e-06f)
        {

#line 86
            sZ_0 = sDepth_0;

#line 86
        }
        else
        {

#line 86
            sZ_0 = 1.0e+06f;

#line 86
        }
        float cS_0 = cocPixels_0(sDepth_0, focus_1, cocScale_1);

#line 87
        float effCoc_0;



        if(sZ_0 < (_S35 * 0.98000001907348633f))
        {

#line 91
            effCoc_0 = cS_0;

#line 91
        }
        else
        {

#line 91
            effCoc_0 = min(c0_0, cS_0 * 1.25f + 0.5f);

#line 91
        }
        if(effCoc_0 <= 0.25f)
        {

#line 93
            s_0 = s_0 + 1U;

#line 74
            continue;
        }

#line 97
        float wt_0 = smoothstepRust_0(dist_0 - 0.5f, dist_0 + max(1.25f, effCoc_0 * 0.2800000011920929f), effCoc_0);

#line 97
        float wSum_1;

#line 97
        float3 sum_1;
        if(wt_0 > 9.9999997473787516e-05f)
        {

#line 98
            float3 _S47 = sampleColor_0(w_3, h_3, sx_0, sy_0, kernelContext_3);



            float bokehW_0 = wt_0 * (1.0f + min(lum_0(_S47), 4.0f) * 0.059999998658895493f);

            float wSum_2 = wSum_0 + bokehW_0;

#line 104
            sum_1 = sum_0 + _S47 * float3(bokehW_0) ;

#line 104
            wSum_1 = wSum_2;

#line 98
        }
        else
        {

#line 98
            sum_1 = sum_0;

#line 98
            wSum_1 = wSum_0;

#line 98
        }

#line 98
        sum_0 = sum_1;

#line 98
        wSum_0 = wSum_1;

#line 74
        s_0 = s_0 + 1U;

#line 74
    }

#line 107
    return sum_0 / float3(max(wSum_0, 9.9999997473787516e-06f)) ;
}



float3 evalMotionBlur_0(uint w_4, uint h_4, uint2 tid_2, uint pixel_1, float3 baseCol_0, float mbScale_0, KernelContext_0 thread* kernelContext_4)
{
    float myDepth_1 = kernelContext_4->albedoDepth_0[4U * pixel_1 + 3U];

#line 114
    float _S48;
    if(myDepth_1 > 9.9999997473787516e-06f)
    {

#line 115
        _S48 = myDepth_1;

#line 115
    }
    else
    {

#line 115
        _S48 = 1.0e+06f;

#line 115
    }
    uint _S49 = 2U * pixel_1;

#line 116
    float2 _S50 = float2(mbScale_0) ;

#line 116
    float2 ownVel_0 = float2(kernelContext_4->motionBuf_0[_S49], kernelContext_4->motionBuf_0[_S49 + 1U]) * _S50;
    float ownSpeed_0 = length(ownVel_0);

#line 117
    float speed_0;

#line 117
    float wSum_3;

#line 117
    float sZ_1;

#line 117
    uint s_1;

#line 117
    float2 vel_0;

#line 123
    if(ownSpeed_0 < 2.0f)
    {

#line 123
        speed_0 = ownSpeed_0;

#line 123
        s_1 = 0U;

#line 123
        vel_0 = ownVel_0;

#line 129
        for(;;)
        {

#line 129
            if(s_1 < 8U)
            {
            }
            else
            {

#line 129
                break;
            }


            uint j_1 = uint(clamp(int(tid_2.y) + PROBES_0[s_1].y, int(0), int(h_4) - int(1))) * w_4 + uint(clamp(int(tid_2.x) + PROBES_0[s_1].x, int(0), int(w_4) - int(1)));
            float nDepth_0 = kernelContext_4->albedoDepth_0[4U * j_1 + 3U];
            if(nDepth_0 > 9.9999997473787516e-06f)
            {

#line 135
                wSum_3 = nDepth_0;

#line 135
            }
            else
            {

#line 135
                wSum_3 = 1.0e+06f;

#line 135
            }
            if(wSum_3 < (_S48 * 0.98000001907348633f))
            {
                uint _S51 = 2U * j_1;

#line 138
                float2 nv_0 = float2(kernelContext_4->motionBuf_0[_S51], kernelContext_4->motionBuf_0[_S51 + 1U]) * _S50;
                float ns_0 = length(nv_0);

#line 139
                float2 vel_1;
                if(ns_0 > speed_0)
                {

#line 140
                    sZ_1 = ns_0;

#line 140
                    vel_1 = nv_0;

#line 140
                }
                else
                {

#line 140
                    sZ_1 = speed_0;

#line 140
                    vel_1 = vel_0;

#line 140
                }

#line 140
                speed_0 = sZ_1;

#line 140
                vel_0 = vel_1;

#line 136
            }

#line 129
            s_1 = s_1 + 1U;

#line 129
        }

#line 123
    }
    else
    {

#line 123
        speed_0 = ownSpeed_0;

#line 123
        vel_0 = ownVel_0;

#line 123
    }

#line 149
    if(speed_0 < 0.34999999403953552f)
    {

#line 150
        return baseCol_0;
    }
    float _S52 = min(speed_0, 48.0f);
    float2 vel_2 = vel_0 * float2((_S52 / max(speed_0, 9.9999997473787516e-06f))) ;



    float _S53 = ign_0(tid_2, 1U) - 0.5f;
    float3 _S54 = baseCol_0 * float3(0.5f) ;

    float2 _S55 = float2(float(tid_2.x), float(tid_2.y));

#line 160
    s_1 = 0U;

#line 160
    float3 sum_2 = _S54;

#line 160
    wSum_3 = 0.5f;

    for(;;)
    {

#line 162
        if(s_1 < 16U)
        {
        }
        else
        {

#line 162
            break;
        }
        float t_1 = (float(s_1) + 0.5f + _S53) / 16.0f - 0.5f;
        float2 sp_0 = _S55 + vel_2 * float2(t_1) ;
        float sx_1 = clamp(sp_0.x, 0.0f, float(w_4 - 1U));
        float sy_1 = clamp(sp_0.y, 0.0f, float(h_4 - 1U));


        uint j_2 = uint(clamp(int(round(sy_1)), int(0), int(h_4) - int(1))) * w_4 + uint(clamp(int(round(sx_1)), int(0), int(w_4) - int(1)));

        float sDepth_1 = kernelContext_4->albedoDepth_0[4U * j_2 + 3U];
        if(sDepth_1 > 9.9999997473787516e-06f)
        {

#line 173
            sZ_1 = sDepth_1;

#line 173
        }
        else
        {

#line 173
            sZ_1 = 1.0e+06f;

#line 173
        }
        uint _S56 = 2U * j_2;
        float sSpeed_0 = length(float2(kernelContext_4->motionBuf_0[_S56], kernelContext_4->motionBuf_0[_S56 + 1U]) * _S50);

        float _S57 = abs(t_1);

#line 177
        float distPx_0 = _S57 * _S52;

        float shutterW_0 = smoothstepRust_0(0.54000002145767212f, 0.15999999642372131f, _S57);

#line 179
        float wt_1;


        if((abs(sZ_1 - _S48)) <= (max(_S48 * 0.059999998658895493f, 0.05000000074505806f)))
        {

#line 182
            wt_1 = shutterW_0;

#line 182
        }
        else
        {

            if(sZ_1 < (_S48 * 0.98000001907348633f))
            {

#line 186
                wt_1 = shutterW_0 * smoothstepRust_0(0.25f, 1.5f, sSpeed_0) * smoothstepRust_0(distPx_0 - 1.0f, distPx_0 + 1.0f, sSpeed_0 * 0.55000001192092896f + 1.0f);

#line 186
            }
            else
            {

#line 186
                wt_1 = shutterW_0 * smoothstepRust_0(0.25f, 1.5f, ownSpeed_0) * 0.85000002384185791f;

#line 186
            }

#line 182
        }

#line 198
        if(wt_1 > 9.9999997473787516e-05f)
        {

#line 198
            float3 _S58 = sampleColor_0(w_4, h_4, sx_1, sy_1, kernelContext_4);


            float wSum_4 = wSum_3 + wt_1;

#line 201
            sum_2 = sum_2 + _S58 * float3(wt_1) ;

#line 201
            wSum_3 = wSum_4;

#line 198
        }

#line 162
        s_1 = s_1 + 1U;

#line 162
    }

#line 204
    return sum_2 / float3(max(wSum_3, 9.9999997473787516e-06f)) ;
}


#line 259
float3 softKneeBright_0(float3 c_2, float threshold_0)
{
    float _S59 = max(lum_0(c_2), 0.0f);
    float _S60 = max(threshold_0 * 0.5f, 9.9999997473787516e-05f);
    float _S61 = _S59 - threshold_0;

#line 263
    float soft_0 = clamp(_S61 + _S60, 0.0f, 2.0f * _S60);


    return c_2 * float3(max(max(soft_0 * soft_0 / (4.0f * _S60), _S61) / max(_S59, 9.9999997473787516e-06f), 0.0f)) ;
}


#line 213
float3 bilinearTex_0(uint texSlot_0, float u_0, float v_0, KernelContext_0 thread* kernelContext_5)
{
    uint ti_0 = (texSlot_0 - 1U) * 3U;
    uint off_1 = kernelContext_5->stylizeTexInfo_0[ti_0];
    uint w_5 = kernelContext_5->stylizeTexInfo_0[ti_0 + 1U];
    uint h_5 = kernelContext_5->stylizeTexInfo_0[ti_0 + 2U];
    uint _S62 = w_5 - 1U;

#line 219
    float x_4 = clamp(u_0 * float(w_5) - 0.5f, 0.0f, float(_S62));
    uint _S63 = h_5 - 1U;

#line 220
    float y_3 = clamp(v_0 * float(h_5) - 0.5f, 0.0f, float(_S63));
    uint x0_1 = uint(x_4);
    uint y0_1 = uint(y_3);
    uint _S64 = min(x0_1 + 1U, _S62);



    uint _S65 = off_1 + y0_1 * w_5;

#line 227
    uint o00_0 = 3U * (_S65 + x0_1);
    uint o10_0 = 3U * (_S65 + _S64);
    uint _S66 = off_1 + min(y0_1 + 1U, _S63) * w_5;

#line 229
    uint o01_0 = 3U * (_S66 + x0_1);
    uint o11_0 = 3U * (_S66 + _S64);

#line 235
    float3 _S67 = float3((x_4 - float(x0_1))) ;

#line 235
    return mix(mix(float3(kernelContext_5->stylizeTexels_0[o00_0], kernelContext_5->stylizeTexels_0[o00_0 + 1U], kernelContext_5->stylizeTexels_0[o00_0 + 2U]), float3(kernelContext_5->stylizeTexels_0[o10_0], kernelContext_5->stylizeTexels_0[o10_0 + 1U], kernelContext_5->stylizeTexels_0[o10_0 + 2U]), _S67), mix(float3(kernelContext_5->stylizeTexels_0[o01_0], kernelContext_5->stylizeTexels_0[o01_0 + 1U], kernelContext_5->stylizeTexels_0[o01_0 + 2U]), float3(kernelContext_5->stylizeTexels_0[o11_0], kernelContext_5->stylizeTexels_0[o11_0 + 1U], kernelContext_5->stylizeTexels_0[o11_0 + 2U]), _S67), float3((y_3 - float(y0_1))) );
}


#line 31
float grainNoise_0(uint idx_0)
{
    uint state_0 = idx_0 * 747796405U + 2891336453U;
    uint word_0 = ((state_0 >> ((state_0 >> 28U) + 4U)) ^ state_0) * 277803737U;

    return float(((word_0 >> 22U) ^ word_0) >> 8U) * 5.9604644775390625e-08f * 2.0f - 1.0f;
}


#line 386
[[kernel]] void postprocess(uint3 tid_3 [[thread_position_in_grid]], uint device* stylizeParams_1 [[buffer(0)]], float device* albedoDepth_1 [[buffer(3)]], float device* inColor_1 [[buffer(1)]], float device* motionBuf_1 [[buffer(12)]], uint device* materialIds_1 [[buffer(5)]], uint device* stylizeHeaders_1 [[buffer(6)]], float device* uvSdf_1 [[buffer(8)]], uint device* stylizeTexInfo_1 [[buffer(10)]], float device* stylizeTexels_1 [[buffer(11)]], uint device* objectIds_1 [[buffer(4)]], float device* normals_1 [[buffer(2)]], float device* coverage_1 [[buffer(9)]], float device* outBeauty_1 [[buffer(7)]])
{

#line 386
    float edgeAlpha_0;

#line 386
    thread KernelContext_0 kernelContext_6;

#line 386
    (&kernelContext_6)->stylizeParams_0 = stylizeParams_1;

#line 386
    (&kernelContext_6)->albedoDepth_0 = albedoDepth_1;

#line 386
    (&kernelContext_6)->inColor_0 = inColor_1;

#line 386
    (&kernelContext_6)->motionBuf_0 = motionBuf_1;

#line 386
    (&kernelContext_6)->materialIds_0 = materialIds_1;

#line 386
    (&kernelContext_6)->stylizeHeaders_0 = stylizeHeaders_1;

#line 386
    (&kernelContext_6)->uvSdf_0 = uvSdf_1;

#line 386
    (&kernelContext_6)->stylizeTexInfo_0 = stylizeTexInfo_1;

#line 386
    (&kernelContext_6)->stylizeTexels_0 = stylizeTexels_1;

#line 386
    (&kernelContext_6)->objectIds_0 = objectIds_1;

#line 386
    (&kernelContext_6)->normals_0 = normals_1;

#line 386
    (&kernelContext_6)->coverage_0 = coverage_1;

#line 386
    (&kernelContext_6)->outBeauty_0 = outBeauty_1;

    uint w_6 = stylizeParams_1[int(0)];
    uint h_6 = stylizeParams_1[int(1)];
    uint _S68 = tid_3.x;

#line 390
    bool _S69;

#line 390
    if(_S68 >= w_6)
    {

#line 390
        _S69 = true;

#line 390
    }
    else
    {

#line 390
        _S69 = (tid_3.y) >= h_6;

#line 390
    }

#line 390
    if(_S69)
    {

#line 391
        return;
    }

#line 392
    uint _S70 = tid_3.y;

#line 392
    uint _S71 = _S70 * w_6;

#line 392
    uint pixel_2 = _S71 + _S68;
    uint postFlags_0 = (&kernelContext_6)->stylizeParams_0[int(35)];
    float dofScale_0 = (as_type<float>(((&kernelContext_6)->stylizeParams_0[int(33)])));
    float dofFocus_0 = (as_type<float>(((&kernelContext_6)->stylizeParams_0[int(34)])));
    float ca_0 = (as_type<float>(((&kernelContext_6)->stylizeParams_0[int(27)])));

#line 396
    float3 col_0;

    if(dofScale_0 > 0.0f)
    {

#line 398
        float3 _S72 = evalBokehDof_0(w_6, h_6, tid_3.xy, pixel_2, dofFocus_0, dofScale_0, (postFlags_0 & 2U) != 0U, &kernelContext_6);


        if(ca_0 > 0.0f)
        {
            float _S73 = float(_S68);
            float _S74 = float(_S70);
            float sx_2 = ((_S73 + 0.5f) / float(w_6) * 2.0f - 1.0f) * ca_0;
            float sy_2 = ((_S74 + 0.5f) / float(h_6) * 2.0f - 1.0f) * ca_0;

#line 406
            float3 _S75 = sampleColor_0(w_6, h_6, _S73 + sx_2, _S74 + sy_2, &kernelContext_6);
            float cr_0 = _S75.x;

#line 407
            float3 _S76 = sampleColor_0(w_6, h_6, _S73 - sx_2, _S74 - sy_2, &kernelContext_6);

#line 407
            col_0 = float3(mix(_S72.x, cr_0, 0.64999997615814209f), _S72.y, mix(_S72.z, _S76.z, 0.64999997615814209f));

#line 401
        }
        else
        {

#line 401
            col_0 = _S72;

#line 401
        }

#line 398
    }
    else
    {

#line 412
        if(ca_0 > 0.0f)
        {
            float _S77 = float(_S68);
            float _S78 = float(_S70);
            float sx_3 = ((_S77 + 0.5f) / float(w_6) * 2.0f - 1.0f) * ca_0;
            float sy_3 = ((_S78 + 0.5f) / float(h_6) * 2.0f - 1.0f) * ca_0;

#line 417
            float3 _S79 = sampleColor_0(w_6, h_6, _S77 + sx_3, _S78 + sy_3, &kernelContext_6);
            float cr_1 = _S79.x;
            float cg_0 = (&kernelContext_6)->inColor_0[3U * pixel_2 + 1U];

#line 419
            float3 _S80 = sampleColor_0(w_6, h_6, _S77 - sx_3, _S78 - sy_3, &kernelContext_6);

#line 419
            col_0 = float3(cr_1, cg_0, _S80.z);

#line 412
        }
        else
        {

#line 423
            if((postFlags_0 & 2U) != 0U)
            {

#line 423
                float3 _S81 = evalFxaa_0(w_6, h_6, tid_3.xy, &kernelContext_6);

#line 423
                col_0 = _S81;

#line 423
            }
            else
            {



                uint _S82 = 3U * pixel_2;

#line 429
                col_0 = float3((&kernelContext_6)->inColor_0[_S82], (&kernelContext_6)->inColor_0[_S82 + 1U], (&kernelContext_6)->inColor_0[_S82 + 2U]);

#line 423
            }

#line 412
        }

#line 398
    }

#line 432
    float mbScale_1 = (as_type<float>(((&kernelContext_6)->stylizeParams_0[int(36)])));
    if(mbScale_1 > 0.0f)
    {

#line 433
        float3 _S83 = evalMotionBlur_0(w_6, h_6, tid_3.xy, pixel_2, col_0, mbScale_1, &kernelContext_6);

#line 433
        col_0 = _S83;

#line 433
    }

#line 438
    float sharpenAmt_0 = (as_type<float>(((&kernelContext_6)->stylizeParams_0[int(32)])));
    if(sharpenAmt_0 > 0.0f)
    {

#line 439
        uint xm_0;

        if(_S68 > 0U)
        {

#line 441
            xm_0 = _S68 - 1U;

#line 441
        }
        else
        {

#line 441
            xm_0 = 0U;

#line 441
        }
        uint _S84 = min(_S68 + 1U, w_6 - 1U);

#line 442
        uint ym_0;
        if(_S70 > 0U)
        {

#line 443
            ym_0 = _S70 - 1U;

#line 443
        }
        else
        {

#line 443
            ym_0 = 0U;

#line 443
        }

        uint jL_0 = 3U * (_S71 + xm_0);
        uint jR_0 = 3U * (_S71 + _S84);
        uint jU_0 = 3U * (ym_0 * w_6 + _S68);
        uint jD_0 = 3U * (min(_S70 + 1U, h_6 - 1U) * w_6 + _S68);
        float3 cL_0 = float3((&kernelContext_6)->inColor_0[jL_0], (&kernelContext_6)->inColor_0[jL_0 + 1U], (&kernelContext_6)->inColor_0[jL_0 + 2U]);
        float3 cR_0 = float3((&kernelContext_6)->inColor_0[jR_0], (&kernelContext_6)->inColor_0[jR_0 + 1U], (&kernelContext_6)->inColor_0[jR_0 + 2U]);
        float3 cU_0 = float3((&kernelContext_6)->inColor_0[jU_0], (&kernelContext_6)->inColor_0[jU_0 + 1U], (&kernelContext_6)->inColor_0[jU_0 + 2U]);
        float3 cD_0 = float3((&kernelContext_6)->inColor_0[jD_0], (&kernelContext_6)->inColor_0[jD_0 + 1U], (&kernelContext_6)->inColor_0[jD_0 + 2U]);
        uint _S85 = 3U * pixel_2;

#line 453
        float3 c0_1 = float3((&kernelContext_6)->inColor_0[_S85], (&kernelContext_6)->inColor_0[_S85 + 1U], (&kernelContext_6)->inColor_0[_S85 + 2U]);

#line 453
        col_0 = max(clamp(col_0 + (col_0 - float3(0.25f)  * (cL_0 + cR_0 + cU_0 + cD_0)) * float3((sharpenAmt_0 * 1.5f)) , min(c0_1, min(min(cL_0, cR_0), min(cU_0, cD_0))) * float3(0.85000002384185791f) , max(c0_1, max(max(cL_0, cR_0), max(cU_0, cD_0))) * float3(1.1499999761581421f) ), float3(0.0f) );

#line 439
    }

#line 461
    float bloomIntensity_0 = (as_type<float>(((&kernelContext_6)->stylizeParams_0[int(24)])));

#line 461
    bool _S86;

#line 461
    float3 c_3;

#line 461
    int wobY_0;

#line 461
    int wobX_0;

#line 461
    float effW_0;

#line 461
    float edgeAlpha_1;
    if(bloomIntensity_0 > 0.0f)
    {
        float _S87 = (as_type<float>(((&kernelContext_6)->stylizeParams_0[int(25)])));
        float radius_0 = clamp((as_type<float>(((&kernelContext_6)->stylizeParams_0[int(26)]))), 0.5f, 16.0f);
        int r_0 = int(ceil(radius_0));
        float _S88 = max(radius_0 * 0.5f, 0.5f);
        float _S89 = 0.5f / (_S88 * _S88);
        float3 _S90 = float3(0.0f) ;

        int _S91 = - r_0;

#line 471
        wobY_0 = _S91;

#line 471
        c_3 = _S90;

#line 471
        effW_0 = 0.0f;

#line 471
        for(;;)
        {

#line 471
            if(wobY_0 <= r_0)
            {
            }
            else
            {

#line 471
                break;
            }
            int sy_4 = int(_S70) + wobY_0;
            if(sy_4 < int(0))
            {

#line 474
                _S69 = true;

#line 474
            }
            else
            {

#line 474
                _S69 = sy_4 >= int(h_6);

#line 474
            }

#line 474
            float3 sum_3;

#line 474
            if(_S69)
            {

#line 474
                sum_3 = c_3;

#line 474
                edgeAlpha_1 = effW_0;
                wobY_0 = wobY_0 + int(1);

#line 475
                c_3 = sum_3;

#line 475
                effW_0 = edgeAlpha_1;

#line 471
                continue;
            }

#line 471
            wobX_0 = _S91;

#line 471
            sum_3 = c_3;

#line 471
            edgeAlpha_1 = effW_0;

#line 476
            for(;;)
            {

#line 476
                if(wobX_0 <= r_0)
                {
                }
                else
                {

#line 476
                    break;
                }
                int sx_4 = int(_S68) + wobX_0;
                if(sx_4 < int(0))
                {

#line 479
                    _S86 = true;

#line 479
                }
                else
                {

#line 479
                    _S86 = sx_4 >= int(w_6);

#line 479
                }

#line 479
                if(_S86)
                {

#line 480
                    wobX_0 = wobX_0 + int(1);

#line 476
                    continue;
                }



                uint j_3 = 3U * (uint(sy_4) * w_6 + uint(sx_4));

                float wt_2 = exp(- float(wobX_0 * wobX_0 + wobY_0 * wobY_0) * _S89);

                float wsum_0 = edgeAlpha_1 + wt_2;

#line 485
                sum_3 = sum_3 + float3(wt_2)  * softKneeBright_0(float3((&kernelContext_6)->inColor_0[j_3], (&kernelContext_6)->inColor_0[j_3 + 1U], (&kernelContext_6)->inColor_0[j_3 + 2U]), _S87);

#line 485
                edgeAlpha_1 = wsum_0;

#line 476
                wobX_0 = wobX_0 + int(1);

#line 476
            }

#line 471
            wobY_0 = wobY_0 + int(1);

#line 471
            c_3 = sum_3;

#line 471
            effW_0 = edgeAlpha_1;

#line 471
        }

#line 488
        if(effW_0 > 0.0f)
        {

#line 488
            col_0 = col_0 + c_3 * float3((bloomIntensity_0 / effW_0)) ;

#line 488
        }

#line 462
    }

#line 492
    uint id_0 = (&kernelContext_6)->materialIds_0[pixel_2];
    if((postFlags_0 & 1U) != 0U)
    {

#line 493
        _S69 = id_0 > 0U;

#line 493
    }
    else
    {

#line 493
        _S69 = false;

#line 493
    }

#line 493
    if(_S69)
    {

#line 493
        _S69 = id_0 <= ((&kernelContext_6)->stylizeParams_0)[int(21)];

#line 493
    }
    else
    {

#line 493
        _S69 = false;

#line 493
    }

#line 493
    if(_S69)
    {
        uint ho_0 = (id_0 - 1U) * 28U;
        if((&kernelContext_6)->stylizeHeaders_0[ho_0 + 8U] != 0U)
        {
            float opacity_0 = (as_type<float>(((&kernelContext_6)->stylizeHeaders_0[ho_0 + 4U])));
            float3 lineCol_0 = float3((as_type<float>(((&kernelContext_6)->stylizeHeaders_0[ho_0 + 9U]))), (as_type<float>(((&kernelContext_6)->stylizeHeaders_0[ho_0 + 10U]))), (as_type<float>(((&kernelContext_6)->stylizeHeaders_0[ho_0 + 11U]))));

#line 504
            float lineW_0 = (as_type<float>(((&kernelContext_6)->stylizeHeaders_0[ho_0 + 12U])));
            float _S92 = (as_type<float>(((&kernelContext_6)->stylizeHeaders_0[ho_0 + 13U])));
            float _S93 = (as_type<float>(((&kernelContext_6)->stylizeHeaders_0[ho_0 + 14U])));
            float sm_0 = (as_type<float>(((&kernelContext_6)->stylizeHeaders_0[ho_0 + 15U])));
            float distFade_0 = (as_type<float>(((&kernelContext_6)->stylizeHeaders_0[ho_0 + 16U])));
            uint maskSlot_0 = (&kernelContext_6)->stylizeHeaders_0[ho_0 + 17U];
            float silWeight_0 = (as_type<float>(((&kernelContext_6)->stylizeHeaders_0[ho_0 + 19U])));
            float _S94 = (as_type<float>(((&kernelContext_6)->stylizeHeaders_0[ho_0 + 20U])));
            float _S95 = (as_type<float>(((&kernelContext_6)->stylizeHeaders_0[ho_0 + 21U])));
            float taperAmt_0 = (as_type<float>(((&kernelContext_6)->stylizeHeaders_0[ho_0 + 22U])));
            float wobbleAmp_0 = (as_type<float>(((&kernelContext_6)->stylizeHeaders_0[ho_0 + 23U])));
            float wobbleFreq_0 = (as_type<float>(((&kernelContext_6)->stylizeHeaders_0[ho_0 + 24U])));
            float inkGrain_0 = (as_type<float>(((&kernelContext_6)->stylizeHeaders_0[ho_0 + 25U])));
            float myDepth_2 = (&kernelContext_6)->albedoDepth_0[4U * pixel_2 + 3U];

            if(distFade_0 > 0.0f)
            {

#line 519
                _S69 = myDepth_2 > 0.0f;

#line 519
            }
            else
            {

#line 519
                _S69 = false;

#line 519
            }

#line 519
            if(_S69)
            {

#line 519
                effW_0 = lineW_0 * clamp(distFade_0 / myDepth_2, 0.0f, 1.0f);

#line 519
            }
            else
            {

#line 519
                effW_0 = lineW_0;

#line 519
            }

            if(maskSlot_0 > 0U)
            {
                uint _S96 = 3U * pixel_2;
                uint _S97 = _S96 + 1U;

#line 524
                float3 _S98 = bilinearTex_0(maskSlot_0, (&kernelContext_6)->uvSdf_0[_S96] - floor((&kernelContext_6)->uvSdf_0[_S96]), (&kernelContext_6)->uvSdf_0[_S97] - floor((&kernelContext_6)->uvSdf_0[_S97]), &kernelContext_6);

#line 524
                effW_0 = effW_0 * clamp(_S98.x, 0.0f, 1.0f);

#line 521
            }

#line 527
            if(effW_0 > 9.9999997473787516e-05f)
            {
                float widthAlpha_0 = clamp(effW_0, 0.0f, 1.0f);
                float _S99 = max(effW_0, 1.0f);
                float maxD_0 = _S99 + sm_0;
                float _S100 = maxD_0 * maxD_0;
                int r_1 = int(ceil(maxD_0));
                uint _S101 = (&kernelContext_6)->objectIds_0[pixel_2];
                uint _S102 = 3U * pixel_2;

#line 535
                float3 _S103 = float3((&kernelContext_6)->normals_0[_S102], (&kernelContext_6)->normals_0[_S102 + 1U], (&kernelContext_6)->normals_0[_S102 + 2U]);


                if(wobbleAmp_0 > 0.0f)
                {
                    float fx_0 = float(_S68) * wobbleFreq_0;
                    float fy_0 = float(_S70) * wobbleFreq_0;
                    int _S104 = int(round(sin(fy_0 * 6.2831854820251465f + cos(fx_0 * 3.1415925025939941f)) * wobbleAmp_0));

#line 542
                    wobY_0 = int(round(cos(fx_0 * 6.2831854820251465f + sin(fy_0 * 3.1415925025939941f)) * wobbleAmp_0));

#line 542
                    wobX_0 = _S104;

#line 538
                }
                else
                {

#line 538
                    wobY_0 = int(0);

#line 538
                    wobX_0 = int(0);

#line 538
                }

#line 546
                bool _S105 = sm_0 > 0.0f;

#line 546
                if(_S105)
                {

#line 546
                    _S69 = silWeight_0 > 0.0f;

#line 546
                }
                else
                {

#line 546
                    _S69 = false;

#line 546
                }

#line 546
                if(_S69)
                {
                    float cov_0 = (&kernelContext_6)->coverage_0[pixel_2];
                    if(cov_0 > 0.0f)
                    {

#line 549
                        _S69 = cov_0 < 1.0f;

#line 549
                    }
                    else
                    {

#line 549
                        _S69 = false;

#line 549
                    }

#line 549
                    if(_S69)
                    {

#line 549
                        edgeAlpha_1 = clamp((1.0f - cov_0) * 2.0f * silWeight_0, 0.0f, 1.0f);

#line 549
                    }
                    else
                    {

#line 549
                        edgeAlpha_1 = 0.0f;

#line 549
                    }

#line 546
                }
                else
                {

#line 546
                    edgeAlpha_1 = 0.0f;

#line 546
                }

#line 552
                int _S106 = - r_1;

#line 552
                int dy_0 = _S106;

#line 552
                for(;;)
                {

#line 552
                    if(dy_0 <= r_1)
                    {

#line 552
                        _S69 = edgeAlpha_1 < 1.0f;

#line 552
                    }
                    else
                    {

#line 552
                        _S69 = false;

#line 552
                    }

#line 552
                    if(_S69)
                    {
                    }
                    else
                    {

#line 552
                        break;
                    }
                    int _S107 = int(_S70);

#line 554
                    int _S108 = int(h_6);

#line 554
                    int _S109 = clamp(_S107 + dy_0 + wobY_0, int(0), _S108 - int(1));
                    bool _S110 = wobbleAmp_0 == 0.0f;

#line 555
                    if(_S110)
                    {

#line 555
                        if((_S107 + dy_0) < int(0))
                        {

#line 555
                            _S86 = true;

#line 555
                        }
                        else
                        {

#line 555
                            _S86 = (_S107 + dy_0) >= _S108;

#line 555
                        }

#line 555
                    }
                    else
                    {

#line 555
                        _S86 = false;

#line 555
                    }

#line 555
                    if(_S86)
                    {

#line 556
                        dy_0 = dy_0 + int(1);

#line 552
                        continue;
                    }

#line 552
                    int dx_0 = _S106;

#line 552
                    float edgeAlpha_2 = edgeAlpha_1;

#line 557
                    for(;;)
                    {

#line 557
                        if(dx_0 <= r_1)
                        {
                        }
                        else
                        {

#line 557
                            edgeAlpha_0 = edgeAlpha_2;

#line 557
                            break;
                        }

#line 557
                        bool _S111;

                        if(dx_0 == int(0))
                        {

#line 559
                            _S111 = dy_0 == int(0);

#line 559
                        }
                        else
                        {

#line 559
                            _S111 = false;

#line 559
                        }

#line 559
                        if(_S111)
                        {

#line 560
                            dx_0 = dx_0 + int(1);

#line 557
                            continue;
                        }


                        float d2_0 = float(dx_0 * dx_0 + dy_0 * dy_0);
                        if(d2_0 > _S100)
                        {

#line 563
                            dx_0 = dx_0 + int(1);

#line 557
                            continue;
                        }

#line 557
                        bool _S112;

#line 564
                        if(_S110)
                        {

#line 564
                            int _S113 = int(_S68);

#line 564
                            if((_S113 + dx_0) < int(0))
                            {

#line 564
                                _S112 = true;

#line 564
                            }
                            else
                            {

#line 564
                                _S112 = (_S113 + dx_0) >= int(w_6);

#line 564
                            }

#line 564
                        }
                        else
                        {

#line 564
                            _S112 = false;

#line 564
                        }

#line 564
                        if(_S112)
                        {

#line 565
                            dx_0 = dx_0 + int(1);

#line 557
                            continue;
                        }

#line 566
                        int nx_0 = clamp(int(_S68) + dx_0 + wobX_0, int(0), int(w_6) - int(1));
                        float d_1 = sqrt(d2_0);
                        if(_S105)
                        {

#line 568
                            edgeAlpha_0 = clamp((maxD_0 - d_1) / sm_0, 0.0f, 1.0f);

#line 568
                        }
                        else
                        {

#line 568
                            if(d_1 <= _S99)
                            {

#line 568
                                effW_0 = 1.0f;

#line 568
                            }
                            else
                            {

#line 568
                                effW_0 = 0.0f;

#line 568
                            }

#line 568
                            edgeAlpha_0 = effW_0;

#line 568
                        }
                        if(edgeAlpha_0 <= 0.0f)
                        {

#line 570
                            dx_0 = dx_0 + int(1);

#line 557
                            continue;
                        }

#line 571
                        uint j_4 = uint(_S109) * w_6 + uint(nx_0);
                        uint nMat_0 = (&kernelContext_6)->materialIds_0[j_4];

#line 572
                        float e_0;

                        if(nMat_0 == 0U)
                        {

#line 574
                            e_0 = clamp(silWeight_0, 0.0f, 1.0f) * edgeAlpha_0;

#line 574
                        }
                        else
                        {



                            float nDepth_1 = (&kernelContext_6)->albedoDepth_0[4U * j_4 + 3U];
                            float rel_0 = (nDepth_1 - myDepth_2) / max(myDepth_2, 9.99999997475242708e-07f);

                            if(_S105)
                            {

#line 583
                                effW_0 = smoothstepRust_0(_S92, _S92 + max(_S92 * sm_0, 9.9999997473787516e-05f), rel_0);

#line 583
                            }
                            else
                            {

#line 584
                                if(rel_0 > _S92)
                                {

#line 584
                                    effW_0 = 1.0f;

#line 584
                                }
                                else
                                {

#line 584
                                    effW_0 = 0.0f;

#line 584
                                }

#line 583
                            }
                            float eDepth_0 = effW_0 * silWeight_0;

#line 584
                            bool _S114;

                            if(_S94 > 0.0f)
                            {

#line 586
                                _S114 = eDepth_0 < 1.0f;

#line 586
                            }
                            else
                            {

#line 586
                                _S114 = false;

#line 586
                            }

#line 586
                            bool _S115;

#line 586
                            if(_S114)
                            {

#line 586
                                _S115 = (&kernelContext_6)->objectIds_0[j_4] == _S101;

#line 586
                            }
                            else
                            {

#line 586
                                _S115 = false;

#line 586
                            }

#line 586
                            if(_S115)
                            {
                                uint _S116 = 3U * j_4;
                                float ndot_0 = dot(_S103, float3((&kernelContext_6)->normals_0[_S116], (&kernelContext_6)->normals_0[_S116 + 1U], (&kernelContext_6)->normals_0[_S116 + 2U]));

                                if(_S105)
                                {

#line 591
                                    e_0 = smoothstepRust_0(_S93, _S93 - 0.15000000596046448f * sm_0, ndot_0);

#line 591
                                }
                                else
                                {

#line 592
                                    if(ndot_0 < _S93)
                                    {

#line 592
                                        e_0 = 1.0f;

#line 592
                                    }
                                    else
                                    {

#line 592
                                        e_0 = 0.0f;

#line 592
                                    }

#line 591
                                }

#line 591
                                e_0 = e_0 * _S94;

#line 586
                            }
                            else
                            {

#line 586
                                e_0 = 0.0f;

#line 586
                            }

#line 586
                            bool _S117;

#line 595
                            if(_S95 > 0.0f)
                            {

#line 595
                                if(nMat_0 != id_0)
                                {

#line 595
                                    _S117 = true;

#line 595
                                }
                                else
                                {

#line 595
                                    _S117 = (&kernelContext_6)->objectIds_0[j_4] != _S101;

#line 595
                                }

#line 595
                            }
                            else
                            {

#line 595
                                _S117 = false;

#line 595
                            }

#line 595
                            bool _S118;

#line 595
                            if(_S117)
                            {

#line 595
                                _S118 = myDepth_2 <= (nDepth_1 * 1.0049999952316284f);

#line 595
                            }
                            else
                            {

#line 595
                                _S118 = false;

#line 595
                            }

#line 595
                            float eMat_0;

#line 595
                            if(_S118)
                            {

#line 595
                                eMat_0 = _S95;

#line 595
                            }
                            else
                            {

#line 595
                                eMat_0 = 0.0f;

#line 595
                            }

#line 595
                            e_0 = clamp(max(max(eDepth_0, e_0), eMat_0), 0.0f, 1.0f) * edgeAlpha_0;

#line 574
                        }

#line 601
                        float _S119 = max(edgeAlpha_2, e_0);
                        if(_S119 >= 1.0f)
                        {

#line 602
                            edgeAlpha_0 = _S119;
                            break;
                        }

#line 603
                        edgeAlpha_2 = _S119;

#line 557
                        dx_0 = dx_0 + int(1);

#line 557
                    }

#line 557
                    edgeAlpha_1 = edgeAlpha_0;

#line 552
                    dy_0 = dy_0 + int(1);

#line 552
                }

#line 606
                if(taperAmt_0 > 0.0f)
                {

#line 606
                    _S69 = edgeAlpha_1 > 0.0f;

#line 606
                }
                else
                {

#line 606
                    _S69 = false;

#line 606
                }

#line 606
                if(_S69)
                {

#line 606
                    edgeAlpha_1 = pow(edgeAlpha_1, 1.0f + taperAmt_0 * 1.5f);

#line 606
                }



                if(inkGrain_0 > 0.0f)
                {

#line 610
                    _S69 = edgeAlpha_1 > 0.0f;

#line 610
                }
                else
                {

#line 610
                    _S69 = false;

#line 610
                }

#line 610
                if(_S69)
                {

#line 610
                    edgeAlpha_1 = edgeAlpha_1 * clamp(1.0f - inkGrain_0 * (0.5f + 0.5f * grainNoise_0(pixel_2 * 7U + 13U)), 0.0f, 1.0f);

#line 610
                }

#line 615
                float alpha_0 = clamp(opacity_0 * widthAlpha_0 * edgeAlpha_1, 0.0f, 1.0f);
                if(alpha_0 > 0.0f)
                {

#line 616
                    col_0 = mix(col_0, lineCol_0, float3(alpha_0) );

#line 616
                }

#line 527
            }

#line 496
        }

#line 493
    }

#line 622
    if((&kernelContext_6)->stylizeParams_0[int(23)] != 0U)
    {

        float sat_0 = (as_type<float>(((&kernelContext_6)->stylizeParams_0[int(17)])));

        float contrast_0 = (as_type<float>(((&kernelContext_6)->stylizeParams_0[int(28)])));
        float3 c_4 = col_0 * float3((as_type<float>(((&kernelContext_6)->stylizeParams_0[int(16)]))))  * float3((as_type<float>(((&kernelContext_6)->stylizeParams_0[int(18)]))), (as_type<float>(((&kernelContext_6)->stylizeParams_0[int(19)]))), (as_type<float>(((&kernelContext_6)->stylizeParams_0[int(20)]))));
        if((abs(contrast_0 - 1.0f)) > 9.9999997473787516e-06f)
        {

#line 629
            float3 _S120 = float3(0.18000000715255737f) ;

#line 629
            c_3 = _S120 * pow(max(c_4 / _S120, float3(0.0f) ), float3(contrast_0) );

#line 629
        }
        else
        {

#line 629
            c_3 = c_4;

#line 629
        }

#line 629
        float3 _S121 = float3(lum_0(c_3)) ;

#line 629
        col_0 = max(_S121 + (c_3 - _S121) * float3(sat_0) , float3(0.0f) );

#line 622
    }

#line 635
    float vig_0 = (as_type<float>(((&kernelContext_6)->stylizeParams_0[int(29)])));
    if(vig_0 > 0.0f)
    {
        float smooth_0 = clamp((as_type<float>(((&kernelContext_6)->stylizeParams_0[int(30)]))), 0.05000000074505806f, 1.0f);
        float nx_1 = (float(_S68) + 0.5f) / float(w_6) * 2.0f - 1.0f;
        float ny_0 = (float(_S70) + 0.5f) / float(h_6) * 2.0f - 1.0f;

        float _S122 = max(1.1499999761581421f - smooth_0, 0.0f);

#line 642
        col_0 = col_0 * float3(max(1.0f - vig_0 * smoothstepRust_0(_S122, _S122 + max(smooth_0, 0.10000000149011612f) * 0.89999997615814209f, sqrt(nx_1 * nx_1 + ny_0 * ny_0)), 0.0f)) ;

#line 636
    }

#line 648
    float grain_0 = (as_type<float>(((&kernelContext_6)->stylizeParams_0[int(31)])));
    if(grain_0 > 0.0f)
    {

        float _S123 = max(lum_0(col_0), 0.0f);
        float _S124 = 1.0f + _S123;

#line 653
        col_0 = max(col_0 + float3((grainNoise_0(pixel_2 + (postFlags_0 >> 8U) * 16645251U) * grain_0 * (0.25f + 0.75f * (4.0f * _S123 / (_S124 * _S124))))) , float3(0.0f) );

#line 649
    }

#line 658
    uint _S125 = 3U * pixel_2;

#line 658
    *((&kernelContext_6)->outBeauty_0+_S125) = col_0.x;
    *((&kernelContext_6)->outBeauty_0+(_S125 + 1U)) = col_0.y;
    *((&kernelContext_6)->outBeauty_0+(_S125 + 2U)) = col_0.z;
    return;
}

