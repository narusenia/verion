#include <metal_stdlib>
#include <metal_math>
#include <metal_texture>
using namespace metal;

#line 126 "shaders/postprocess.slang"
constant array<int2, int(8)> PROBES_0 = { { int2(int(-8), int(0)), int2(int(8), int(0)), int2(int(0), int(-8)), int2(int(0), int(8)), int2(int(-16), int(-8)), int2(int(16), int(8)), int2(int(-8), int(16)), int2(int(8), int(-16)) } };

#line 40
float cocPixels_0(float depth_0, float focus_0, float cocScale_0)
{

#line 40
    float d_0;


    if(depth_0 > 9.9999997473787516e-06f)
    {

#line 43
        d_0 = depth_0;

#line 43
    }
    else
    {

#line 43
        d_0 = 1.0e+06f;

#line 43
    }
    return clamp(cocScale_0 * abs(d_0 - focus_0) / max(d_0 * focus_0, 9.9999997473787516e-06f), 0.0f, 32.0f);
}


#line 645
struct KernelContext_0
{
    uint device* stylizeParams_0;
    float device* albedoDepth_0;
    float device* inColor_0;
    float device* motionBuf_0;
    float device* bloomH_0;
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


#line 277
float3 loadColor_0(uint w_0, uint h_0, int x_0, int y_0, KernelContext_0 thread* kernelContext_0)
{


    uint j_0 = 3U * (uint(clamp(y_0, int(0), int(h_0) - int(1))) * w_0 + uint(clamp(x_0, int(0), int(w_0) - int(1))));
    return float3(kernelContext_0->inColor_0[j_0], kernelContext_0->inColor_0[j_0 + 1U], kernelContext_0->inColor_0[j_0 + 2U]);
}


#line 23
float lum_0(float3 c_0)
{

#line 23
    return dot(c_0, float3(0.2125999927520752f, 0.71520000696182251f, 0.072200000286102295f));
}


#line 270
float lumaFxaa_0(float3 c_1)
{
    float _S1 = max(lum_0(c_1), 0.0f);

    return sqrt(_S1 / (1.0f + _S1));
}


#line 239
float3 sampleColor_0(uint w_1, uint h_1, float x_1, float y_1, KernelContext_0 thread* kernelContext_1)
{
    uint _S2 = w_1 - 1U;

#line 241
    float cx_0 = clamp(x_1, 0.0f, float(_S2));
    uint _S3 = h_1 - 1U;

#line 242
    float cy_0 = clamp(y_1, 0.0f, float(_S3));
    uint x0_0 = uint(floor(cx_0));
    uint y0_0 = uint(floor(cy_0));
    uint _S4 = min(x0_0 + 1U, _S2);



    uint _S5 = y0_0 * w_1;

#line 249
    uint i00_0 = 3U * (_S5 + x0_0);
    uint i10_0 = 3U * (_S5 + _S4);
    uint _S6 = min(y0_0 + 1U, _S3) * w_1;

#line 251
    uint i01_0 = 3U * (_S6 + x0_0);
    uint i11_0 = 3U * (_S6 + _S4);

#line 257
    float3 _S7 = float3((cx_0 - float(x0_0))) ;

#line 257
    return mix(mix(float3(kernelContext_1->inColor_0[i00_0], kernelContext_1->inColor_0[i00_0 + 1U], kernelContext_1->inColor_0[i00_0 + 2U]), float3(kernelContext_1->inColor_0[i10_0], kernelContext_1->inColor_0[i10_0 + 1U], kernelContext_1->inColor_0[i10_0 + 2U]), _S7), mix(float3(kernelContext_1->inColor_0[i01_0], kernelContext_1->inColor_0[i01_0 + 1U], kernelContext_1->inColor_0[i01_0 + 2U]), float3(kernelContext_1->inColor_0[i11_0], kernelContext_1->inColor_0[i11_0 + 1U], kernelContext_1->inColor_0[i11_0 + 2U]), _S7), float3((cy_0 - float(y0_0))) );
}


#line 286
float3 evalFxaa_0(uint w_2, uint h_2, uint2 tid_0, KernelContext_0 thread* kernelContext_2)
{

#line 286
    float stepMul_0;

    uint _S8 = tid_0.x;

#line 288
    int x_2 = int(_S8);
    uint _S9 = tid_0.y;

#line 289
    int y_2 = int(_S9);

#line 289
    float3 _S10 = loadColor_0(w_2, h_2, x_2, y_2, kernelContext_2);

    float lM_0 = lumaFxaa_0(_S10);
    int _S11 = y_2 - int(1);

#line 292
    float3 _S12 = loadColor_0(w_2, h_2, x_2, _S11, kernelContext_2);

#line 292
    float lN_0 = lumaFxaa_0(_S12);
    int _S13 = y_2 + int(1);

#line 293
    float3 _S14 = loadColor_0(w_2, h_2, x_2, _S13, kernelContext_2);

#line 293
    float lS_0 = lumaFxaa_0(_S14);
    int _S15 = x_2 - int(1);

#line 294
    float3 _S16 = loadColor_0(w_2, h_2, _S15, y_2, kernelContext_2);

#line 294
    float lW_0 = lumaFxaa_0(_S16);
    int _S17 = x_2 + int(1);

#line 295
    float3 _S18 = loadColor_0(w_2, h_2, _S17, y_2, kernelContext_2);

#line 295
    float lE_0 = lumaFxaa_0(_S18);


    float _S19 = max(lM_0, max(max(lN_0, lS_0), max(lW_0, lE_0)));
    float lRange_0 = _S19 - min(lM_0, min(min(lN_0, lS_0), min(lW_0, lE_0)));
    if(lRange_0 < (max(0.031199999153614044f, _S19 * 0.125f)))
    {

#line 301
        return _S10;
    }

#line 301
    float3 _S20 = loadColor_0(w_2, h_2, _S15, _S11, kernelContext_2);

    float lNW_0 = lumaFxaa_0(_S20);

#line 303
    float3 _S21 = loadColor_0(w_2, h_2, _S17, _S11, kernelContext_2);
    float lNE_0 = lumaFxaa_0(_S21);

#line 304
    float3 _S22 = loadColor_0(w_2, h_2, _S15, _S13, kernelContext_2);
    float lSW_0 = lumaFxaa_0(_S22);

#line 305
    float3 _S23 = loadColor_0(w_2, h_2, _S17, _S13, kernelContext_2);
    float lSE_0 = lumaFxaa_0(_S23);

    float lNS_0 = lN_0 + lS_0;
    float lWE_0 = lW_0 + lE_0;
    float subpixRcpRange_0 = 1.0f / lRange_0;
    float subpixNSWE_0 = lNS_0 + lWE_0;
    float _S24 = -2.0f * lM_0;

    float lNESE_0 = lNE_0 + lSE_0;



    float lNWSW_0 = lNW_0 + lSW_0;

#line 327
    bool horzSpan_0 = (abs(-2.0f * lW_0 + lNWSW_0) + (abs(_S24 + lNS_0) * 2.0f + abs(-2.0f * lE_0 + lNESE_0))) >= (abs(-2.0f * lS_0 + (lSW_0 + lSE_0)) + (abs(_S24 + lWE_0) * 2.0f + abs(-2.0f * lN_0 + (lNW_0 + lNE_0))));

#line 327
    float l1_0;
    if(horzSpan_0)
    {

#line 328
        l1_0 = lN_0;

#line 328
    }
    else
    {

#line 328
        l1_0 = lW_0;

#line 328
    }

#line 328
    float l2_0;
    if(horzSpan_0)
    {

#line 329
        l2_0 = lS_0;

#line 329
    }
    else
    {

#line 329
        l2_0 = lE_0;

#line 329
    }
    float grad1_0 = abs(l1_0 - lM_0);
    float grad2_0 = abs(l2_0 - lM_0);
    bool is1Steepest_0 = grad1_0 >= grad2_0;
    float gradScaled_0 = 0.25f * max(grad1_0, grad2_0);

#line 333
    float stepDir_0;

    if(is1Steepest_0)
    {

#line 335
        stepDir_0 = -1.0f;

#line 335
    }
    else
    {

#line 335
        stepDir_0 = 1.0f;

#line 335
    }
    if(is1Steepest_0)
    {
    }
    else
    {

#line 336
        l1_0 = l2_0;

#line 336
    }

#line 336
    float lLocalAvg_0 = 0.5f * (l1_0 + lM_0);

    float _S25 = float(_S8);

#line 338
    float _S26 = float(_S9);

#line 338
    float2 pos_0 = float2(_S25, _S26);

#line 338
    float2 off_0;
    if(horzSpan_0)
    {

#line 339
        off_0 = float2(1.0f, 0.0f);

#line 339
    }
    else
    {

#line 339
        off_0 = float2(0.0f, 1.0f);

#line 339
    }

#line 339
    float2 pos1_0;
    if(horzSpan_0)
    {

#line 340
        pos1_0 = float2(0.0f, stepDir_0 * 0.5f);

#line 340
    }
    else
    {

#line 340
        pos1_0 = float2(stepDir_0 * 0.5f, 0.0f);

#line 340
    }

#line 340
    float2 curPos_0 = pos_0 + pos1_0;

    float2 pos1_1 = curPos_0 - off_0;
    float2 pos2_0 = curPos_0 + off_0;

#line 343
    float3 _S27 = sampleColor_0(w_2, h_2, pos1_1.x, pos1_1.y, kernelContext_2);
    float lEnd1_0 = lumaFxaa_0(_S27) - lLocalAvg_0;

#line 344
    float3 _S28 = sampleColor_0(w_2, h_2, pos2_0.x, pos2_0.y, kernelContext_2);
    float lEnd2_0 = lumaFxaa_0(_S28) - lLocalAvg_0;

    bool _S29 = (abs(lEnd2_0)) >= gradScaled_0;

#line 347
    bool reached1_0 = (abs(lEnd1_0)) >= gradScaled_0;

#line 347
    bool reached2_0 = _S29;

#line 347
    float lEnd1_1 = lEnd1_0;

#line 347
    float lEnd2_1 = lEnd2_0;

#line 347
    int i_0 = int(0);

#line 347
    pos1_0 = pos1_1;

#line 347
    float2 pos2_1 = pos2_0;
    for(;;)
    {

#line 348
        bool _S30;

#line 348
        if(i_0 < int(6))
        {

#line 348
            if(reached1_0)
            {

#line 348
                _S30 = reached2_0;

#line 348
            }
            else
            {

#line 348
                _S30 = false;

#line 348
            }

#line 348
            _S30 = !_S30;

#line 348
        }
        else
        {

#line 348
            _S30 = false;

#line 348
        }

#line 348
        if(_S30)
        {
        }
        else
        {

#line 348
            break;
        }
        if(i_0 < int(3))
        {

#line 350
            stepMul_0 = 1.0f;

#line 350
        }
        else
        {

#line 350
            stepMul_0 = 2.0f;

#line 350
        }
        if(!reached1_0)
        {
            float2 pos1_2 = pos1_0 - off_0 * float2(stepMul_0) ;

#line 353
            float3 _S31 = sampleColor_0(w_2, h_2, pos1_2.x, pos1_2.y, kernelContext_2);
            float lEnd1_2 = lumaFxaa_0(_S31) - lLocalAvg_0;

#line 354
            reached1_0 = (abs(lEnd1_2)) >= gradScaled_0;

#line 354
            lEnd1_1 = lEnd1_2;

#line 354
            pos1_0 = pos1_2;

#line 351
        }

#line 357
        if(!reached2_0)
        {
            float2 pos2_2 = pos2_1 + off_0 * float2(stepMul_0) ;

#line 359
            float3 _S32 = sampleColor_0(w_2, h_2, pos2_2.x, pos2_2.y, kernelContext_2);
            float lEnd2_2 = lumaFxaa_0(_S32) - lLocalAvg_0;

#line 360
            reached2_0 = (abs(lEnd2_2)) >= gradScaled_0;

#line 360
            lEnd2_1 = lEnd2_2;

#line 360
            pos2_1 = pos2_2;

#line 357
        }

#line 348
        i_0 = i_0 + int(1);

#line 348
    }

#line 365
    if(horzSpan_0)
    {

#line 365
        stepMul_0 = _S25 - pos1_0.x;

#line 365
    }
    else
    {

#line 365
        stepMul_0 = _S26 - pos1_0.y;

#line 365
    }

#line 365
    float dist2_0;
    if(horzSpan_0)
    {

#line 366
        dist2_0 = pos2_1.x - _S25;

#line 366
    }
    else
    {

#line 366
        dist2_0 = pos2_1.y - _S26;

#line 366
    }



    float pixelOff_0 = - min(stepMul_0, dist2_0) / max(stepMul_0 + dist2_0, 9.9999997473787516e-06f) + 0.5f;
    bool lMSmaller_0 = lM_0 < lLocalAvg_0;
    if(stepMul_0 < dist2_0)
    {

#line 372
        l1_0 = lEnd1_1;

#line 372
    }
    else
    {

#line 372
        l1_0 = lEnd2_1;

#line 372
    }

#line 372
    float edgeOff_0;
    if((l1_0 < 0.0f) != lMSmaller_0)
    {

#line 373
        edgeOff_0 = pixelOff_0;

#line 373
    }
    else
    {

#line 373
        edgeOff_0 = 0.0f;

#line 373
    }


    float subpixB_0 = clamp(abs((subpixNSWE_0 * 2.0f + lNWSW_0 + lNESE_0) * 0.083333335816860199f - lM_0) * subpixRcpRange_0, 0.0f, 1.0f);
    float subpixC_0 = (-2.0f * subpixB_0 + 3.0f) * subpixB_0 * subpixB_0;


    float _S33 = max(edgeOff_0, subpixC_0 * subpixC_0 * 0.64999997615814209f);
    if(horzSpan_0)
    {

#line 381
        off_0 = float2(0.0f, stepDir_0 * _S33);

#line 381
    }
    else
    {

#line 381
        off_0 = float2(stepDir_0 * _S33, 0.0f);

#line 381
    }

#line 381
    float2 finalPos_0 = pos_0 + off_0;

#line 381
    float3 _S34 = sampleColor_0(w_2, h_2, finalPos_0.x, finalPos_0.y, kernelContext_2);
    return _S34;
}


#line 26
float ign_0(uint2 p_0, uint seed_0)
{

    return fract(52.982917785644531f * fract(dot(float2(p_0) + float2(float(seed_0 & 63U) * 5.5882377624511719f, float((seed_0 >> 6U) & 63U) * 5.5882377624511719f), float2(0.067110560834407806f, 0.0058371499180793762f))));
}


#line 208
float smoothstepRust_0(float e0_0, float e1_0, float x_3)
{
    float t_0 = clamp((x_3 - e0_0) / (e1_0 - e0_0), 0.0f, 1.0f);
    return t_0 * t_0 * (3.0f - 2.0f * t_0);
}


#line 50
float3 evalBokehDof_0(uint w_3, uint h_3, uint2 tid_1, uint pixel_0, float focus_1, float cocScale_1, bool fxaaOn_0, KernelContext_0 thread* kernelContext_3)
{
    float myDepth_0 = kernelContext_3->albedoDepth_0[4U * pixel_0 + 3U];

#line 52
    float _S35;
    if(myDepth_0 > 9.9999997473787516e-06f)
    {

#line 53
        _S35 = myDepth_0;

#line 53
    }
    else
    {

#line 53
        _S35 = 1.0e+06f;

#line 53
    }
    float c0_0 = cocPixels_0(myDepth_0, focus_1, cocScale_1);

    float _S36 = max(c0_0, min(cocScale_1 * 0.11999999731779099f, 18.0f));

#line 56
    bool _S37;
    if(fxaaOn_0)
    {

#line 57
        _S37 = c0_0 < 0.64999997615814209f;

#line 57
    }
    else
    {

#line 57
        _S37 = false;

#line 57
    }

#line 57
    float3 centerCol_0;
    if(_S37)
    {

#line 58
        float3 _S38 = evalFxaa_0(w_3, h_3, tid_1, kernelContext_3);

#line 58
        centerCol_0 = _S38;

#line 58
    }
    else
    {

#line 59
        uint _S39 = 3U * pixel_0;

#line 59
        centerCol_0 = float3(kernelContext_3->inColor_0[_S39], kernelContext_3->inColor_0[_S39 + 1U], kernelContext_3->inColor_0[_S39 + 2U]);

#line 58
    }

    if(_S36 < 0.34999999403953552f)
    {

#line 61
        return centerCol_0;
    }

#line 61
    uint taps_0;

    if(_S36 <= 4.0f)
    {

#line 63
        taps_0 = 24U;

#line 63
    }
    else
    {

#line 63
        if(_S36 <= 10.0f)
        {

#line 63
            taps_0 = 48U;

#line 63
        }
        else
        {

#line 63
            taps_0 = 64U;

#line 63
        }

#line 63
    }
    float _S40 = 1.0f / float(taps_0);

    float _S41 = ign_0(tid_1 + uint2(17U, 31U), 0U);
    float _S42 = ign_0(tid_1, 0U) * 6.2831854820251465f;


    float centerW_0 = 1.0f / max(1.0f, c0_0 * 0.34999999403953552f);
    float3 _S43 = centerCol_0 * float3(centerW_0) ;

    float _S44 = float(tid_1.x);

#line 73
    float _S45 = float(tid_1.y);

#line 73
    uint s_0 = 0U;

#line 73
    float3 sum_0 = _S43;

#line 73
    float wSum_0 = centerW_0;

    for(;;)
    {

#line 75
        if(s_0 < taps_0)
        {
        }
        else
        {

#line 75
            break;
        }
        float _S46 = float(s_0);

        float dist_0 = sqrt((_S46 + 0.25f + 0.5f * fract(_S41 + _S46 * 0.6180340051651001f)) * _S40) * _S36;
        float ang_0 = _S42 + _S46 * 2.3999631404876709f;
        float sx_0 = clamp(_S44 + cos(ang_0) * dist_0, 0.0f, float(w_3 - 1U));
        float sy_0 = clamp(_S45 + sin(ang_0) * dist_0, 0.0f, float(h_3 - 1U));



        float sDepth_0 = kernelContext_3->albedoDepth_0[4U * (uint(clamp(int(round(sy_0)), int(0), int(h_3) - int(1))) * w_3 + uint(clamp(int(round(sx_0)), int(0), int(w_3) - int(1)))) + 3U];

#line 86
        float sZ_0;
        if(sDepth_0 > 9.9999997473787516e-06f)
        {

#line 87
            sZ_0 = sDepth_0;

#line 87
        }
        else
        {

#line 87
            sZ_0 = 1.0e+06f;

#line 87
        }
        float cS_0 = cocPixels_0(sDepth_0, focus_1, cocScale_1);

#line 88
        float effCoc_0;



        if(sZ_0 < (_S35 * 0.98000001907348633f))
        {

#line 92
            effCoc_0 = cS_0;

#line 92
        }
        else
        {

#line 92
            effCoc_0 = min(c0_0, cS_0 * 1.25f + 0.5f);

#line 92
        }
        if(effCoc_0 <= 0.25f)
        {

#line 94
            s_0 = s_0 + 1U;

#line 75
            continue;
        }

#line 98
        float wt_0 = smoothstepRust_0(dist_0 - 0.5f, dist_0 + max(1.25f, effCoc_0 * 0.2800000011920929f), effCoc_0);

#line 98
        float wSum_1;

#line 98
        float3 sum_1;
        if(wt_0 > 9.9999997473787516e-05f)
        {

#line 99
            float3 _S47 = sampleColor_0(w_3, h_3, sx_0, sy_0, kernelContext_3);



            float bokehW_0 = wt_0 * (1.0f + min(lum_0(_S47), 4.0f) * 0.059999998658895493f);

            float wSum_2 = wSum_0 + bokehW_0;

#line 105
            sum_1 = sum_0 + _S47 * float3(bokehW_0) ;

#line 105
            wSum_1 = wSum_2;

#line 99
        }
        else
        {

#line 99
            sum_1 = sum_0;

#line 99
            wSum_1 = wSum_0;

#line 99
        }

#line 99
        sum_0 = sum_1;

#line 99
        wSum_0 = wSum_1;

#line 75
        s_0 = s_0 + 1U;

#line 75
    }

#line 108
    return sum_0 / float3(max(wSum_0, 9.9999997473787516e-06f)) ;
}



float3 evalMotionBlur_0(uint w_4, uint h_4, uint2 tid_2, uint pixel_1, float3 baseCol_0, float mbScale_0, KernelContext_0 thread* kernelContext_4)
{
    float myDepth_1 = kernelContext_4->albedoDepth_0[4U * pixel_1 + 3U];

#line 115
    float _S48;
    if(myDepth_1 > 9.9999997473787516e-06f)
    {

#line 116
        _S48 = myDepth_1;

#line 116
    }
    else
    {

#line 116
        _S48 = 1.0e+06f;

#line 116
    }
    uint _S49 = 2U * pixel_1;

#line 117
    float2 _S50 = float2(mbScale_0) ;

#line 117
    float2 ownVel_0 = float2(kernelContext_4->motionBuf_0[_S49], kernelContext_4->motionBuf_0[_S49 + 1U]) * _S50;
    float ownSpeed_0 = length(ownVel_0);

#line 118
    float speed_0;

#line 118
    float wSum_3;

#line 118
    float sZ_1;

#line 118
    uint s_1;

#line 118
    float2 vel_0;

#line 124
    if(ownSpeed_0 < 2.0f)
    {

#line 124
        speed_0 = ownSpeed_0;

#line 124
        s_1 = 0U;

#line 124
        vel_0 = ownVel_0;

#line 130
        for(;;)
        {

#line 130
            if(s_1 < 8U)
            {
            }
            else
            {

#line 130
                break;
            }


            uint j_1 = uint(clamp(int(tid_2.y) + PROBES_0[s_1].y, int(0), int(h_4) - int(1))) * w_4 + uint(clamp(int(tid_2.x) + PROBES_0[s_1].x, int(0), int(w_4) - int(1)));
            float nDepth_0 = kernelContext_4->albedoDepth_0[4U * j_1 + 3U];
            if(nDepth_0 > 9.9999997473787516e-06f)
            {

#line 136
                wSum_3 = nDepth_0;

#line 136
            }
            else
            {

#line 136
                wSum_3 = 1.0e+06f;

#line 136
            }
            if(wSum_3 < (_S48 * 0.98000001907348633f))
            {
                uint _S51 = 2U * j_1;

#line 139
                float2 nv_0 = float2(kernelContext_4->motionBuf_0[_S51], kernelContext_4->motionBuf_0[_S51 + 1U]) * _S50;
                float ns_0 = length(nv_0);

#line 140
                float2 vel_1;
                if(ns_0 > speed_0)
                {

#line 141
                    sZ_1 = ns_0;

#line 141
                    vel_1 = nv_0;

#line 141
                }
                else
                {

#line 141
                    sZ_1 = speed_0;

#line 141
                    vel_1 = vel_0;

#line 141
                }

#line 141
                speed_0 = sZ_1;

#line 141
                vel_0 = vel_1;

#line 137
            }

#line 130
            s_1 = s_1 + 1U;

#line 130
        }

#line 124
    }
    else
    {

#line 124
        speed_0 = ownSpeed_0;

#line 124
        vel_0 = ownVel_0;

#line 124
    }

#line 150
    if(speed_0 < 0.34999999403953552f)
    {

#line 151
        return baseCol_0;
    }
    float _S52 = min(speed_0, 48.0f);
    float2 vel_2 = vel_0 * float2((_S52 / max(speed_0, 9.9999997473787516e-06f))) ;



    float _S53 = ign_0(tid_2, 1U) - 0.5f;
    float3 _S54 = baseCol_0 * float3(0.5f) ;

    float2 _S55 = float2(float(tid_2.x), float(tid_2.y));

#line 161
    s_1 = 0U;

#line 161
    float3 sum_2 = _S54;

#line 161
    wSum_3 = 0.5f;

    for(;;)
    {

#line 163
        if(s_1 < 16U)
        {
        }
        else
        {

#line 163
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

#line 174
            sZ_1 = sDepth_1;

#line 174
        }
        else
        {

#line 174
            sZ_1 = 1.0e+06f;

#line 174
        }
        uint _S56 = 2U * j_2;
        float sSpeed_0 = length(float2(kernelContext_4->motionBuf_0[_S56], kernelContext_4->motionBuf_0[_S56 + 1U]) * _S50);

        float _S57 = abs(t_1);

#line 178
        float distPx_0 = _S57 * _S52;

        float shutterW_0 = smoothstepRust_0(0.54000002145767212f, 0.15999999642372131f, _S57);

#line 180
        float wt_1;


        if((abs(sZ_1 - _S48)) <= (max(_S48 * 0.059999998658895493f, 0.05000000074505806f)))
        {

#line 183
            wt_1 = shutterW_0;

#line 183
        }
        else
        {

            if(sZ_1 < (_S48 * 0.98000001907348633f))
            {

#line 187
                wt_1 = shutterW_0 * smoothstepRust_0(0.25f, 1.5f, sSpeed_0) * smoothstepRust_0(distPx_0 - 1.0f, distPx_0 + 1.0f, sSpeed_0 * 0.55000001192092896f + 1.0f);

#line 187
            }
            else
            {

#line 187
                wt_1 = shutterW_0 * smoothstepRust_0(0.25f, 1.5f, ownSpeed_0) * 0.85000002384185791f;

#line 187
            }

#line 183
        }

#line 199
        if(wt_1 > 9.9999997473787516e-05f)
        {

#line 199
            float3 _S58 = sampleColor_0(w_4, h_4, sx_1, sy_1, kernelContext_4);


            float wSum_4 = wSum_3 + wt_1;

#line 202
            sum_2 = sum_2 + _S58 * float3(wt_1) ;

#line 202
            wSum_3 = wSum_4;

#line 199
        }

#line 163
        s_1 = s_1 + 1U;

#line 163
    }

#line 205
    return sum_2 / float3(max(wSum_3, 9.9999997473787516e-06f)) ;
}


#line 214
float3 bilinearTex_0(uint texSlot_0, float u_0, float v_0, KernelContext_0 thread* kernelContext_5)
{
    uint ti_0 = (texSlot_0 - 1U) * 3U;
    uint off_1 = kernelContext_5->stylizeTexInfo_0[ti_0];
    uint w_5 = kernelContext_5->stylizeTexInfo_0[ti_0 + 1U];
    uint h_5 = kernelContext_5->stylizeTexInfo_0[ti_0 + 2U];
    uint _S59 = w_5 - 1U;

#line 220
    float x_4 = clamp(u_0 * float(w_5) - 0.5f, 0.0f, float(_S59));
    uint _S60 = h_5 - 1U;

#line 221
    float y_3 = clamp(v_0 * float(h_5) - 0.5f, 0.0f, float(_S60));
    uint x0_1 = uint(x_4);
    uint y0_1 = uint(y_3);
    uint _S61 = min(x0_1 + 1U, _S59);



    uint _S62 = off_1 + y0_1 * w_5;

#line 228
    uint o00_0 = 3U * (_S62 + x0_1);
    uint o10_0 = 3U * (_S62 + _S61);
    uint _S63 = off_1 + min(y0_1 + 1U, _S60) * w_5;

#line 230
    uint o01_0 = 3U * (_S63 + x0_1);
    uint o11_0 = 3U * (_S63 + _S61);

#line 236
    float3 _S64 = float3((x_4 - float(x0_1))) ;

#line 236
    return mix(mix(float3(kernelContext_5->stylizeTexels_0[o00_0], kernelContext_5->stylizeTexels_0[o00_0 + 1U], kernelContext_5->stylizeTexels_0[o00_0 + 2U]), float3(kernelContext_5->stylizeTexels_0[o10_0], kernelContext_5->stylizeTexels_0[o10_0 + 1U], kernelContext_5->stylizeTexels_0[o10_0 + 2U]), _S64), mix(float3(kernelContext_5->stylizeTexels_0[o01_0], kernelContext_5->stylizeTexels_0[o01_0 + 1U], kernelContext_5->stylizeTexels_0[o01_0 + 2U]), float3(kernelContext_5->stylizeTexels_0[o11_0], kernelContext_5->stylizeTexels_0[o11_0 + 1U], kernelContext_5->stylizeTexels_0[o11_0 + 2U]), _S64), float3((y_3 - float(y0_1))) );
}


#line 32
float grainNoise_0(uint idx_0)
{
    uint state_0 = idx_0 * 747796405U + 2891336453U;
    uint word_0 = ((state_0 >> ((state_0 >> 28U) + 4U)) ^ state_0) * 277803737U;

    return float(((word_0 >> 22U) ^ word_0) >> 8U) * 5.9604644775390625e-08f * 2.0f - 1.0f;
}


#line 387
[[kernel]] void postprocess(uint3 tid_3 [[thread_position_in_grid]], uint device* stylizeParams_1 [[buffer(0)]], float device* albedoDepth_1 [[buffer(3)]], float device* inColor_1 [[buffer(1)]], float device* motionBuf_1 [[buffer(12)]], float device* bloomH_1 [[buffer(13)]], uint device* materialIds_1 [[buffer(5)]], uint device* stylizeHeaders_1 [[buffer(6)]], float device* uvSdf_1 [[buffer(8)]], uint device* stylizeTexInfo_1 [[buffer(10)]], float device* stylizeTexels_1 [[buffer(11)]], uint device* objectIds_1 [[buffer(4)]], float device* normals_1 [[buffer(2)]], float device* coverage_1 [[buffer(9)]], float device* outBeauty_1 [[buffer(7)]])
{

#line 387
    float edgeAlpha_0;

#line 387
    thread KernelContext_0 kernelContext_6;

#line 387
    (&kernelContext_6)->stylizeParams_0 = stylizeParams_1;

#line 387
    (&kernelContext_6)->albedoDepth_0 = albedoDepth_1;

#line 387
    (&kernelContext_6)->inColor_0 = inColor_1;

#line 387
    (&kernelContext_6)->motionBuf_0 = motionBuf_1;

#line 387
    (&kernelContext_6)->bloomH_0 = bloomH_1;

#line 387
    (&kernelContext_6)->materialIds_0 = materialIds_1;

#line 387
    (&kernelContext_6)->stylizeHeaders_0 = stylizeHeaders_1;

#line 387
    (&kernelContext_6)->uvSdf_0 = uvSdf_1;

#line 387
    (&kernelContext_6)->stylizeTexInfo_0 = stylizeTexInfo_1;

#line 387
    (&kernelContext_6)->stylizeTexels_0 = stylizeTexels_1;

#line 387
    (&kernelContext_6)->objectIds_0 = objectIds_1;

#line 387
    (&kernelContext_6)->normals_0 = normals_1;

#line 387
    (&kernelContext_6)->coverage_0 = coverage_1;

#line 387
    (&kernelContext_6)->outBeauty_0 = outBeauty_1;

    uint w_6 = stylizeParams_1[int(0)];
    uint h_6 = stylizeParams_1[int(1)];
    uint _S65 = tid_3.x;

#line 391
    bool _S66;

#line 391
    if(_S65 >= w_6)
    {

#line 391
        _S66 = true;

#line 391
    }
    else
    {

#line 391
        _S66 = (tid_3.y) >= h_6;

#line 391
    }

#line 391
    if(_S66)
    {

#line 392
        return;
    }

#line 393
    uint _S67 = tid_3.y;

#line 393
    uint _S68 = _S67 * w_6;

#line 393
    uint pixel_2 = _S68 + _S65;
    uint postFlags_0 = (&kernelContext_6)->stylizeParams_0[int(35)];
    float dofScale_0 = (as_type<float>(((&kernelContext_6)->stylizeParams_0[int(33)])));
    float dofFocus_0 = (as_type<float>(((&kernelContext_6)->stylizeParams_0[int(34)])));
    float ca_0 = (as_type<float>(((&kernelContext_6)->stylizeParams_0[int(27)])));

#line 397
    float3 col_0;

    if(dofScale_0 > 0.0f)
    {

#line 399
        float3 _S69 = evalBokehDof_0(w_6, h_6, tid_3.xy, pixel_2, dofFocus_0, dofScale_0, (postFlags_0 & 2U) != 0U, &kernelContext_6);


        if(ca_0 > 0.0f)
        {
            float _S70 = float(_S65);
            float _S71 = float(_S67);
            float sx_2 = ((_S70 + 0.5f) / float(w_6) * 2.0f - 1.0f) * ca_0;
            float sy_2 = ((_S71 + 0.5f) / float(h_6) * 2.0f - 1.0f) * ca_0;

#line 407
            float3 _S72 = sampleColor_0(w_6, h_6, _S70 + sx_2, _S71 + sy_2, &kernelContext_6);
            float cr_0 = _S72.x;

#line 408
            float3 _S73 = sampleColor_0(w_6, h_6, _S70 - sx_2, _S71 - sy_2, &kernelContext_6);

#line 408
            col_0 = float3(mix(_S69.x, cr_0, 0.64999997615814209f), _S69.y, mix(_S69.z, _S73.z, 0.64999997615814209f));

#line 402
        }
        else
        {

#line 402
            col_0 = _S69;

#line 402
        }

#line 399
    }
    else
    {

#line 413
        if(ca_0 > 0.0f)
        {
            float _S74 = float(_S65);
            float _S75 = float(_S67);
            float sx_3 = ((_S74 + 0.5f) / float(w_6) * 2.0f - 1.0f) * ca_0;
            float sy_3 = ((_S75 + 0.5f) / float(h_6) * 2.0f - 1.0f) * ca_0;

#line 418
            float3 _S76 = sampleColor_0(w_6, h_6, _S74 + sx_3, _S75 + sy_3, &kernelContext_6);
            float cr_1 = _S76.x;
            float cg_0 = (&kernelContext_6)->inColor_0[3U * pixel_2 + 1U];

#line 420
            float3 _S77 = sampleColor_0(w_6, h_6, _S74 - sx_3, _S75 - sy_3, &kernelContext_6);

#line 420
            col_0 = float3(cr_1, cg_0, _S77.z);

#line 413
        }
        else
        {

#line 424
            if((postFlags_0 & 2U) != 0U)
            {

#line 424
                float3 _S78 = evalFxaa_0(w_6, h_6, tid_3.xy, &kernelContext_6);

#line 424
                col_0 = _S78;

#line 424
            }
            else
            {



                uint _S79 = 3U * pixel_2;

#line 430
                col_0 = float3((&kernelContext_6)->inColor_0[_S79], (&kernelContext_6)->inColor_0[_S79 + 1U], (&kernelContext_6)->inColor_0[_S79 + 2U]);

#line 424
            }

#line 413
        }

#line 399
    }

#line 433
    float mbScale_1 = (as_type<float>(((&kernelContext_6)->stylizeParams_0[int(36)])));
    if(mbScale_1 > 0.0f)
    {

#line 434
        float3 _S80 = evalMotionBlur_0(w_6, h_6, tid_3.xy, pixel_2, col_0, mbScale_1, &kernelContext_6);

#line 434
        col_0 = _S80;

#line 434
    }

#line 439
    float sharpenAmt_0 = (as_type<float>(((&kernelContext_6)->stylizeParams_0[int(32)])));
    if(sharpenAmt_0 > 0.0f)
    {

#line 440
        uint xm_0;

        if(_S65 > 0U)
        {

#line 442
            xm_0 = _S65 - 1U;

#line 442
        }
        else
        {

#line 442
            xm_0 = 0U;

#line 442
        }
        uint _S81 = min(_S65 + 1U, w_6 - 1U);

#line 443
        uint ym_0;
        if(_S67 > 0U)
        {

#line 444
            ym_0 = _S67 - 1U;

#line 444
        }
        else
        {

#line 444
            ym_0 = 0U;

#line 444
        }

        uint jL_0 = 3U * (_S68 + xm_0);
        uint jR_0 = 3U * (_S68 + _S81);
        uint jU_0 = 3U * (ym_0 * w_6 + _S65);
        uint jD_0 = 3U * (min(_S67 + 1U, h_6 - 1U) * w_6 + _S65);
        float3 cL_0 = float3((&kernelContext_6)->inColor_0[jL_0], (&kernelContext_6)->inColor_0[jL_0 + 1U], (&kernelContext_6)->inColor_0[jL_0 + 2U]);
        float3 cR_0 = float3((&kernelContext_6)->inColor_0[jR_0], (&kernelContext_6)->inColor_0[jR_0 + 1U], (&kernelContext_6)->inColor_0[jR_0 + 2U]);
        float3 cU_0 = float3((&kernelContext_6)->inColor_0[jU_0], (&kernelContext_6)->inColor_0[jU_0 + 1U], (&kernelContext_6)->inColor_0[jU_0 + 2U]);
        float3 cD_0 = float3((&kernelContext_6)->inColor_0[jD_0], (&kernelContext_6)->inColor_0[jD_0 + 1U], (&kernelContext_6)->inColor_0[jD_0 + 2U]);
        uint _S82 = 3U * pixel_2;

#line 454
        float3 c0_1 = float3((&kernelContext_6)->inColor_0[_S82], (&kernelContext_6)->inColor_0[_S82 + 1U], (&kernelContext_6)->inColor_0[_S82 + 2U]);

#line 454
        col_0 = max(clamp(col_0 + (col_0 - float3(0.25f)  * (cL_0 + cR_0 + cU_0 + cD_0)) * float3((sharpenAmt_0 * 1.5f)) , min(c0_1, min(min(cL_0, cR_0), min(cU_0, cD_0))) * float3(0.85000002384185791f) , max(c0_1, max(max(cL_0, cR_0), max(cU_0, cD_0))) * float3(1.1499999761581421f) ), float3(0.0f) );

#line 440
    }

#line 462
    float bloomIntensity_0 = (as_type<float>(((&kernelContext_6)->stylizeParams_0[int(24)])));

#line 462
    float3 c_2;

#line 462
    int dy_0;

#line 462
    float effW_0;
    if(bloomIntensity_0 > 0.0f)
    {

        float radius_0 = clamp((as_type<float>(((&kernelContext_6)->stylizeParams_0[int(26)]))), 0.5f, 16.0f);
        int r_0 = int(ceil(radius_0));
        float _S83 = max(radius_0 * 0.5f, 0.5f);
        float _S84 = 0.5f / (_S83 * _S83);
        float3 _S85 = float3(0.0f) ;

#line 470
        dy_0 = - r_0;

#line 470
        c_2 = _S85;

#line 470
        effW_0 = 0.0f;

        for(;;)
        {

#line 472
            if(dy_0 <= r_0)
            {
            }
            else
            {

#line 472
                break;
            }
            int sy_4 = int(_S67) + dy_0;
            if(sy_4 < int(0))
            {

#line 475
                _S66 = true;

#line 475
            }
            else
            {

#line 475
                _S66 = sy_4 >= int(h_6);

#line 475
            }

#line 475
            if(_S66)
            {

#line 476
                dy_0 = dy_0 + int(1);

#line 472
                continue;
            }



            uint j_3 = 3U * (uint(sy_4) * w_6 + _S65);

            float wt_2 = exp(- float(dy_0 * dy_0) * _S84);

            float wsum_0 = effW_0 + wt_2;

#line 481
            c_2 = c_2 + float3(wt_2)  * float3((&kernelContext_6)->bloomH_0[j_3], (&kernelContext_6)->bloomH_0[j_3 + 1U], (&kernelContext_6)->bloomH_0[j_3 + 2U]);

#line 481
            effW_0 = wsum_0;

#line 472
            dy_0 = dy_0 + int(1);

#line 472
        }

#line 483
        if(effW_0 > 0.0f)
        {

#line 483
            col_0 = col_0 + c_2 * float3((bloomIntensity_0 / effW_0)) ;

#line 483
        }

#line 463
    }

#line 487
    uint id_0 = (&kernelContext_6)->materialIds_0[pixel_2];
    if((postFlags_0 & 1U) != 0U)
    {

#line 488
        _S66 = id_0 > 0U;

#line 488
    }
    else
    {

#line 488
        _S66 = false;

#line 488
    }

#line 488
    if(_S66)
    {

#line 488
        _S66 = id_0 <= ((&kernelContext_6)->stylizeParams_0)[int(21)];

#line 488
    }
    else
    {

#line 488
        _S66 = false;

#line 488
    }

#line 488
    if(_S66)
    {
        uint ho_0 = (id_0 - 1U) * 20U;
        if((&kernelContext_6)->stylizeHeaders_0[ho_0 + 8U] != 0U)
        {
            float opacity_0 = (as_type<float>(((&kernelContext_6)->stylizeHeaders_0[ho_0 + 4U])));
            float3 lineCol_0 = float3((as_type<float>(((&kernelContext_6)->stylizeHeaders_0[ho_0 + 9U]))), (as_type<float>(((&kernelContext_6)->stylizeHeaders_0[ho_0 + 10U]))), (as_type<float>(((&kernelContext_6)->stylizeHeaders_0[ho_0 + 11U]))));

#line 499
            float lineW_0 = (as_type<float>(((&kernelContext_6)->stylizeHeaders_0[ho_0 + 12U])));
            float _S86 = (as_type<float>(((&kernelContext_6)->stylizeHeaders_0[ho_0 + 13U])));
            float _S87 = (as_type<float>(((&kernelContext_6)->stylizeHeaders_0[ho_0 + 14U])));
            float sm_0 = (as_type<float>(((&kernelContext_6)->stylizeHeaders_0[ho_0 + 15U])));
            float distFade_0 = (as_type<float>(((&kernelContext_6)->stylizeHeaders_0[ho_0 + 16U])));
            uint maskSlot_0 = (&kernelContext_6)->stylizeHeaders_0[ho_0 + 17U];
            bool _S88 = (&kernelContext_6)->stylizeHeaders_0[ho_0 + 19U] != 0U;
            float myDepth_2 = (&kernelContext_6)->albedoDepth_0[4U * pixel_2 + 3U];

            if(distFade_0 > 0.0f)
            {

#line 508
                _S66 = myDepth_2 > 0.0f;

#line 508
            }
            else
            {

#line 508
                _S66 = false;

#line 508
            }

#line 508
            if(_S66)
            {

#line 508
                effW_0 = lineW_0 * clamp(distFade_0 / myDepth_2, 0.0f, 1.0f);

#line 508
            }
            else
            {

#line 508
                effW_0 = lineW_0;

#line 508
            }

            if(maskSlot_0 > 0U)
            {
                uint _S89 = 3U * pixel_2;
                uint _S90 = _S89 + 1U;

#line 513
                float3 _S91 = bilinearTex_0(maskSlot_0, (&kernelContext_6)->uvSdf_0[_S89] - floor((&kernelContext_6)->uvSdf_0[_S89]), (&kernelContext_6)->uvSdf_0[_S90] - floor((&kernelContext_6)->uvSdf_0[_S90]), &kernelContext_6);

#line 513
                effW_0 = effW_0 * clamp(_S91.x, 0.0f, 1.0f);

#line 510
            }

#line 516
            if(effW_0 > 9.9999997473787516e-05f)
            {
                float widthAlpha_0 = clamp(effW_0, 0.0f, 1.0f);
                float _S92 = max(effW_0, 1.0f);
                float _S93 = _S92 * _S92;
                float maxD_0 = _S92 + sm_0;
                float _S94 = maxD_0 * maxD_0;
                int r_1 = int(ceil(maxD_0));
                uint _S95 = (&kernelContext_6)->objectIds_0[pixel_2];
                uint _S96 = 3U * pixel_2;

#line 525
                float3 _S97 = float3((&kernelContext_6)->normals_0[_S96], (&kernelContext_6)->normals_0[_S96 + 1U], (&kernelContext_6)->normals_0[_S96 + 2U]);

                bool _S98 = sm_0 > 0.0f;

#line 527
                float edgeAlpha_1;

#line 527
                if(_S98)
                {
                    float cov_0 = (&kernelContext_6)->coverage_0[pixel_2];
                    if(cov_0 > 0.0f)
                    {

#line 530
                        _S66 = cov_0 < 1.0f;

#line 530
                    }
                    else
                    {

#line 530
                        _S66 = false;

#line 530
                    }

#line 530
                    if(_S66)
                    {

#line 530
                        edgeAlpha_1 = clamp((1.0f - cov_0) * 2.0f, 0.0f, 1.0f);

#line 530
                    }
                    else
                    {

#line 530
                        edgeAlpha_1 = 0.0f;

#line 530
                    }

#line 527
                }
                else
                {

#line 527
                    edgeAlpha_1 = 0.0f;

#line 527
                }

#line 533
                int _S99 = - r_1;

#line 533
                dy_0 = _S99;

#line 533
                for(;;)
                {

#line 533
                    if(dy_0 <= r_1)
                    {

#line 533
                        _S66 = edgeAlpha_1 < 1.0f;

#line 533
                    }
                    else
                    {

#line 533
                        _S66 = false;

#line 533
                    }

#line 533
                    if(_S66)
                    {
                    }
                    else
                    {

#line 533
                        break;
                    }
                    int ny_0 = int(_S67) + dy_0;

#line 535
                    bool _S100;
                    if(ny_0 < int(0))
                    {

#line 536
                        _S100 = true;

#line 536
                    }
                    else
                    {

#line 536
                        _S100 = ny_0 >= int(h_6);

#line 536
                    }

#line 536
                    if(_S100)
                    {

#line 537
                        dy_0 = dy_0 + int(1);

#line 533
                        continue;
                    }

#line 533
                    float edgeAlpha_2 = edgeAlpha_1;

#line 533
                    int dx_0 = _S99;

#line 538
                    for(;;)
                    {

#line 538
                        if(dx_0 <= r_1)
                        {
                        }
                        else
                        {

#line 538
                            edgeAlpha_0 = edgeAlpha_2;

#line 538
                            break;
                        }

#line 538
                        bool _S101;

                        if(dx_0 == int(0))
                        {

#line 540
                            _S101 = dy_0 == int(0);

#line 540
                        }
                        else
                        {

#line 540
                            _S101 = false;

#line 540
                        }

#line 540
                        if(_S101)
                        {

#line 541
                            dx_0 = dx_0 + int(1);

#line 538
                            continue;
                        }


                        float d2_0 = float(dx_0 * dx_0 + dy_0 * dy_0);
                        if(d2_0 > _S94)
                        {

#line 544
                            dx_0 = dx_0 + int(1);

#line 538
                            continue;
                        }

#line 545
                        int nx_0 = int(_S65) + dx_0;

#line 545
                        bool _S102;
                        if(nx_0 < int(0))
                        {

#line 546
                            _S102 = true;

#line 546
                        }
                        else
                        {

#line 546
                            _S102 = nx_0 >= int(w_6);

#line 546
                        }

#line 546
                        if(_S102)
                        {

#line 547
                            dx_0 = dx_0 + int(1);

#line 538
                            continue;
                        }

#line 549
                        if(d2_0 <= _S93)
                        {

#line 549
                            edgeAlpha_0 = 1.0f;

#line 549
                        }
                        else
                        {

#line 549
                            float _S103 = 0.0f;



                            if(_S98)
                            {
                                float wRad_0 = clamp((maxD_0 - sqrt(d2_0)) / sm_0, 0.0f, 1.0f);

#line 555
                                _S103 = wRad_0;
                                if(wRad_0 <= 0.0f)
                                {

#line 557
                                    dx_0 = dx_0 + int(1);

#line 538
                                    continue;
                                }

#line 553
                            }
                            else
                            {

#line 561
                                dx_0 = dx_0 + int(1);

#line 538
                                continue;
                            }

#line 538
                            edgeAlpha_0 = _S103;

#line 549
                        }

#line 563
                        uint j_4 = uint(ny_0) * w_6 + uint(nx_0);
                        uint nMat_0 = (&kernelContext_6)->materialIds_0[j_4];

#line 564
                        float e_0;

                        if(nMat_0 == 0U)
                        {

#line 566
                            e_0 = edgeAlpha_0;

#line 566
                        }
                        else
                        {

#line 573
                            float rel_0 = ((&kernelContext_6)->albedoDepth_0[4U * j_4 + 3U] - myDepth_2) / max(myDepth_2, 9.99999997475242708e-07f);

                            if(_S98)
                            {

#line 575
                                e_0 = smoothstepRust_0(_S86, _S86 + max(_S86 * sm_0, 9.9999997473787516e-05f), rel_0);

#line 575
                            }
                            else
                            {

#line 576
                                if(rel_0 > _S86)
                                {

#line 576
                                    effW_0 = 1.0f;

#line 576
                                }
                                else
                                {

#line 576
                                    effW_0 = 0.0f;

#line 576
                                }

#line 576
                                e_0 = effW_0;

#line 575
                            }

#line 575
                            bool _S104;


                            if(_S88)
                            {

#line 578
                                _S104 = nMat_0 != id_0;

#line 578
                            }
                            else
                            {

#line 578
                                _S104 = false;

#line 578
                            }

#line 578
                            bool _S105;

#line 578
                            if(_S104)
                            {

#line 578
                                _S105 = e_0 < 1.0f;

#line 578
                            }
                            else
                            {

#line 578
                                _S105 = false;

#line 578
                            }

#line 578
                            bool nHasOutline_0;

#line 578
                            float eMat_0;

#line 578
                            if(_S105)
                            {

                                if(nMat_0 <= ((&kernelContext_6)->stylizeParams_0)[int(21)])
                                {

#line 581
                                    nHasOutline_0 = (&kernelContext_6)->stylizeHeaders_0[(nMat_0 - 1U) * 20U + 8U] != 0U;

#line 581
                                }
                                else
                                {

#line 581
                                    nHasOutline_0 = false;

#line 581
                                }

#line 581
                                bool _S106;
                                if(rel_0 > 0.004999999888241291f)
                                {

#line 582
                                    _S106 = true;

#line 582
                                }
                                else
                                {

#line 582
                                    if((abs(rel_0)) <= 0.004999999888241291f)
                                    {

#line 582
                                        if(id_0 > nMat_0)
                                        {

#line 582
                                            _S106 = true;

#line 582
                                        }
                                        else
                                        {

#line 582
                                            _S106 = !nHasOutline_0;

#line 582
                                        }

#line 582
                                    }
                                    else
                                    {

#line 582
                                        _S106 = false;

#line 582
                                    }

#line 582
                                }

#line 582
                                if(_S106)
                                {

#line 582
                                    eMat_0 = 1.0f;

#line 582
                                }
                                else
                                {

#line 582
                                    eMat_0 = 0.0f;

#line 582
                                }

#line 578
                            }
                            else
                            {

#line 578
                                eMat_0 = 0.0f;

#line 578
                            }

#line 585
                            float _S107 = max(e_0, eMat_0);

                            if(_S107 < 1.0f)
                            {

#line 587
                                nHasOutline_0 = (&kernelContext_6)->objectIds_0[j_4] == _S95;

#line 587
                            }
                            else
                            {

#line 587
                                nHasOutline_0 = false;

#line 587
                            }

#line 587
                            float eCrease_0;

#line 587
                            if(nHasOutline_0)
                            {
                                uint _S108 = 3U * j_4;
                                float ndot_0 = dot(_S97, float3((&kernelContext_6)->normals_0[_S108], (&kernelContext_6)->normals_0[_S108 + 1U], (&kernelContext_6)->normals_0[_S108 + 2U]));

                                if(_S98)
                                {

#line 592
                                    effW_0 = smoothstepRust_0(_S87, _S87 - 0.15000000596046448f * sm_0, ndot_0);

#line 592
                                }
                                else
                                {

#line 593
                                    if(ndot_0 < _S87)
                                    {

#line 593
                                        effW_0 = 1.0f;

#line 593
                                    }
                                    else
                                    {

#line 593
                                        effW_0 = 0.0f;

#line 593
                                    }

#line 592
                                }

#line 592
                                eCrease_0 = effW_0;

#line 587
                            }
                            else
                            {

#line 587
                                eCrease_0 = 0.0f;

#line 587
                            }

#line 587
                            e_0 = max(_S107, eCrease_0) * edgeAlpha_0;

#line 566
                        }

#line 597
                        float _S109 = max(edgeAlpha_2, e_0);
                        if(_S109 >= 1.0f)
                        {

#line 598
                            edgeAlpha_0 = _S109;
                            break;
                        }

#line 599
                        edgeAlpha_2 = _S109;

#line 538
                        dx_0 = dx_0 + int(1);

#line 538
                    }

#line 538
                    edgeAlpha_1 = edgeAlpha_0;

#line 533
                    dy_0 = dy_0 + int(1);

#line 533
                }

#line 602
                float alpha_0 = clamp(opacity_0 * widthAlpha_0 * edgeAlpha_1, 0.0f, 1.0f);
                if(alpha_0 > 0.0f)
                {

#line 603
                    col_0 = mix(col_0, lineCol_0, float3(alpha_0) );

#line 603
                }

#line 516
            }

#line 491
        }

#line 488
    }

#line 609
    if((&kernelContext_6)->stylizeParams_0[int(23)] != 0U)
    {

        float sat_0 = (as_type<float>(((&kernelContext_6)->stylizeParams_0[int(17)])));

        float contrast_0 = (as_type<float>(((&kernelContext_6)->stylizeParams_0[int(28)])));
        float3 c_3 = col_0 * float3((as_type<float>(((&kernelContext_6)->stylizeParams_0[int(16)]))))  * float3((as_type<float>(((&kernelContext_6)->stylizeParams_0[int(18)]))), (as_type<float>(((&kernelContext_6)->stylizeParams_0[int(19)]))), (as_type<float>(((&kernelContext_6)->stylizeParams_0[int(20)]))));
        if((abs(contrast_0 - 1.0f)) > 9.9999997473787516e-06f)
        {

#line 616
            float3 _S110 = float3(0.18000000715255737f) ;

#line 616
            c_2 = _S110 * pow(max(c_3 / _S110, float3(0.0f) ), float3(contrast_0) );

#line 616
        }
        else
        {

#line 616
            c_2 = c_3;

#line 616
        }

#line 616
        float3 _S111 = float3(lum_0(c_2)) ;

#line 616
        col_0 = max(_S111 + (c_2 - _S111) * float3(sat_0) , float3(0.0f) );

#line 609
    }

#line 622
    float vig_0 = (as_type<float>(((&kernelContext_6)->stylizeParams_0[int(29)])));
    if(vig_0 > 0.0f)
    {
        float smooth_0 = clamp((as_type<float>(((&kernelContext_6)->stylizeParams_0[int(30)]))), 0.05000000074505806f, 1.0f);
        float nx_1 = (float(_S65) + 0.5f) / float(w_6) * 2.0f - 1.0f;
        float ny_1 = (float(_S67) + 0.5f) / float(h_6) * 2.0f - 1.0f;

        float _S112 = max(1.1499999761581421f - smooth_0, 0.0f);

#line 629
        col_0 = col_0 * float3(max(1.0f - vig_0 * smoothstepRust_0(_S112, _S112 + max(smooth_0, 0.10000000149011612f) * 0.89999997615814209f, sqrt(nx_1 * nx_1 + ny_1 * ny_1)), 0.0f)) ;

#line 623
    }

#line 635
    float grain_0 = (as_type<float>(((&kernelContext_6)->stylizeParams_0[int(31)])));
    if(grain_0 > 0.0f)
    {

        float _S113 = max(lum_0(col_0), 0.0f);
        float _S114 = 1.0f + _S113;

#line 640
        col_0 = max(col_0 + float3((grainNoise_0(pixel_2 + (postFlags_0 >> 8U) * 16645251U) * grain_0 * (0.25f + 0.75f * (4.0f * _S113 / (_S114 * _S114))))) , float3(0.0f) );

#line 636
    }

#line 645
    uint _S115 = 3U * pixel_2;

#line 645
    *((&kernelContext_6)->outBeauty_0+_S115) = col_0.x;
    *((&kernelContext_6)->outBeauty_0+(_S115 + 1U)) = col_0.y;
    *((&kernelContext_6)->outBeauty_0+(_S115 + 2U)) = col_0.z;
    return;
}

