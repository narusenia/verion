#include <metal_stdlib>
#include <metal_math>
#include <metal_texture>
using namespace metal;

#line 30 "shaders/postprocess.slang"
float cocPixels_0(float depth_0, float focus_0, float cocScale_0)
{

#line 30
    float d_0;


    if(depth_0 > 9.9999997473787516e-06f)
    {

#line 33
        d_0 = depth_0;

#line 33
    }
    else
    {

#line 33
        d_0 = 1.0e+06f;

#line 33
    }
    return clamp(cocScale_0 * abs(d_0 - focus_0) / max(d_0 * focus_0, 9.9999997473787516e-06f), 0.0f, 24.0f);
}


#line 82
float smoothstepRust_0(float e0_0, float e1_0, float x_0)
{
    float t_0 = clamp((x_0 - e0_0) / (e1_0 - e0_0), 0.0f, 1.0f);
    return t_0 * t_0 * (3.0f - 2.0f * t_0);
}


#line 20
float lum_0(float3 c_0)
{

#line 20
    return dot(c_0, float3(0.2125999927520752f, 0.71520000696182251f, 0.072200000286102295f));
}


#line 491
struct KernelContext_0
{
    uint device* stylizeParams_0;
    float device* albedoDepth_0;
    float device* inColor_0;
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


#line 38
float3 evalBokehDof_0(uint w_0, uint h_0, uint2 tid_0, uint pixel_0, float focus_1, float cocScale_1, KernelContext_0 thread* kernelContext_0)
{
    float myDepth_0 = kernelContext_0->albedoDepth_0[4U * pixel_0 + 3U];

#line 40
    float _S1;
    if(myDepth_0 > 9.9999997473787516e-06f)
    {

#line 41
        _S1 = myDepth_0;

#line 41
    }
    else
    {

#line 41
        _S1 = 1.0e+06f;

#line 41
    }
    float c0_0 = cocPixels_0(myDepth_0, focus_1, cocScale_1);

    float _S2 = max(c0_0, min(cocScale_1 * 0.079999998211860657f, 12.0f));
    uint _S3 = 3U * pixel_0;

#line 45
    float3 centerCol_0 = float3(kernelContext_0->inColor_0[_S3], kernelContext_0->inColor_0[_S3 + 1U], kernelContext_0->inColor_0[_S3 + 2U]);
    if(_S2 < 0.34999999403953552f)
    {

#line 47
        return centerCol_0;
    }

#line 47
    uint s_0 = 0U;

#line 47
    float3 sum_0 = centerCol_0;

#line 47
    float wSum_0 = 1.0f;

#line 54
    for(;;)
    {

#line 54
        if(s_0 < 24U)
        {
        }
        else
        {

#line 54
            break;
        }
        float _S4 = float(s_0);
        float dist_0 = sqrt((_S4 + 0.5f) * 0.041666667908430099f) * _S2;
        float ang_0 = _S4 * 2.3999631404876709f;


        uint j_0 = uint(clamp(int(round(float(tid_0.y) + sin(ang_0) * dist_0)), int(0), int(h_0) - int(1))) * w_0 + uint(clamp(int(round(float(tid_0.x) + cos(ang_0) * dist_0)), int(0), int(w_0) - int(1)));
        float sDepth_0 = kernelContext_0->albedoDepth_0[4U * j_0 + 3U];

#line 62
        float sZ_0;
        if(sDepth_0 > 9.9999997473787516e-06f)
        {

#line 63
            sZ_0 = sDepth_0;

#line 63
        }
        else
        {

#line 63
            sZ_0 = 1.0e+06f;

#line 63
        }
        float cS_0 = cocPixels_0(sDepth_0, focus_1, cocScale_1);

#line 64
        float effCoc_0;



        if(sZ_0 < (_S1 * 0.98000001907348633f))
        {

#line 68
            effCoc_0 = cS_0;

#line 68
        }
        else
        {

#line 68
            effCoc_0 = min(c0_0, cS_0 * 1.3500000238418579f + 0.5f);

#line 68
        }

#line 68
        float wt_0;
        if(effCoc_0 > 0.25f)
        {

#line 69
            wt_0 = smoothstepRust_0(dist_0 - 0.5f, dist_0 + 0.5f, effCoc_0);

#line 69
        }
        else
        {

#line 69
            wt_0 = 0.0f;

#line 69
        }
        if(wt_0 > 9.9999997473787516e-05f)
        {
            uint _S5 = 3U * j_0;

#line 72
            float3 sc_0 = float3(kernelContext_0->inColor_0[_S5], kernelContext_0->inColor_0[_S5 + 1U], kernelContext_0->inColor_0[_S5 + 2U]);

            float bokehW_0 = wt_0 * (1.0f + min(lum_0(sc_0), 4.0f) * 0.15000000596046448f);

            float wSum_1 = wSum_0 + bokehW_0;

#line 76
            sum_0 = sum_0 + sc_0 * float3(bokehW_0) ;

#line 76
            wSum_0 = wSum_1;

#line 70
        }

#line 54
        s_0 = s_0 + 1U;

#line 54
    }

#line 79
    return sum_0 / float3(max(wSum_0, 9.9999997473787516e-06f)) ;
}


#line 113
float3 sampleColor_0(uint w_1, uint h_1, float x_1, float y_0, KernelContext_0 thread* kernelContext_1)
{
    uint _S6 = w_1 - 1U;

#line 115
    float cx_0 = clamp(x_1, 0.0f, float(_S6));
    uint _S7 = h_1 - 1U;

#line 116
    float cy_0 = clamp(y_0, 0.0f, float(_S7));
    uint x0_0 = uint(floor(cx_0));
    uint y0_0 = uint(floor(cy_0));
    uint _S8 = min(x0_0 + 1U, _S6);



    uint _S9 = y0_0 * w_1;

#line 123
    uint i00_0 = 3U * (_S9 + x0_0);
    uint i10_0 = 3U * (_S9 + _S8);
    uint _S10 = min(y0_0 + 1U, _S7) * w_1;

#line 125
    uint i01_0 = 3U * (_S10 + x0_0);
    uint i11_0 = 3U * (_S10 + _S8);

#line 131
    float3 _S11 = float3((cx_0 - float(x0_0))) ;

#line 131
    return mix(mix(float3(kernelContext_1->inColor_0[i00_0], kernelContext_1->inColor_0[i00_0 + 1U], kernelContext_1->inColor_0[i00_0 + 2U]), float3(kernelContext_1->inColor_0[i10_0], kernelContext_1->inColor_0[i10_0 + 1U], kernelContext_1->inColor_0[i10_0 + 2U]), _S11), mix(float3(kernelContext_1->inColor_0[i01_0], kernelContext_1->inColor_0[i01_0 + 1U], kernelContext_1->inColor_0[i01_0 + 2U]), float3(kernelContext_1->inColor_0[i11_0], kernelContext_1->inColor_0[i11_0 + 1U], kernelContext_1->inColor_0[i11_0 + 2U]), _S11), float3((cy_0 - float(y0_0))) );
}


#line 151
float3 loadColor_0(uint w_2, uint h_2, int x_2, int y_1, KernelContext_0 thread* kernelContext_2)
{


    uint j_1 = 3U * (uint(clamp(y_1, int(0), int(h_2) - int(1))) * w_2 + uint(clamp(x_2, int(0), int(w_2) - int(1))));
    return float3(kernelContext_2->inColor_0[j_1], kernelContext_2->inColor_0[j_1 + 1U], kernelContext_2->inColor_0[j_1 + 2U]);
}


#line 144
float lumaFxaa_0(float3 c_1)
{
    float _S12 = max(lum_0(c_1), 0.0f);

    return sqrt(_S12 / (1.0f + _S12));
}


#line 160
float3 evalFxaa_0(uint w_3, uint h_3, uint2 tid_1, KernelContext_0 thread* kernelContext_3)
{

#line 160
    float stepMul_0;

    uint _S13 = tid_1.x;

#line 162
    int x_3 = int(_S13);
    uint _S14 = tid_1.y;

#line 163
    int y_2 = int(_S14);

#line 163
    float3 _S15 = loadColor_0(w_3, h_3, x_3, y_2, kernelContext_3);

    float lM_0 = lumaFxaa_0(_S15);
    int _S16 = y_2 - int(1);

#line 166
    float3 _S17 = loadColor_0(w_3, h_3, x_3, _S16, kernelContext_3);

#line 166
    float lN_0 = lumaFxaa_0(_S17);
    int _S18 = y_2 + int(1);

#line 167
    float3 _S19 = loadColor_0(w_3, h_3, x_3, _S18, kernelContext_3);

#line 167
    float lS_0 = lumaFxaa_0(_S19);
    int _S20 = x_3 - int(1);

#line 168
    float3 _S21 = loadColor_0(w_3, h_3, _S20, y_2, kernelContext_3);

#line 168
    float lW_0 = lumaFxaa_0(_S21);
    int _S22 = x_3 + int(1);

#line 169
    float3 _S23 = loadColor_0(w_3, h_3, _S22, y_2, kernelContext_3);

#line 169
    float lE_0 = lumaFxaa_0(_S23);


    float _S24 = max(lM_0, max(max(lN_0, lS_0), max(lW_0, lE_0)));
    float lRange_0 = _S24 - min(lM_0, min(min(lN_0, lS_0), min(lW_0, lE_0)));
    if(lRange_0 < (max(0.031199999153614044f, _S24 * 0.125f)))
    {

#line 175
        return _S15;
    }

#line 175
    float3 _S25 = loadColor_0(w_3, h_3, _S20, _S16, kernelContext_3);

    float lNW_0 = lumaFxaa_0(_S25);

#line 177
    float3 _S26 = loadColor_0(w_3, h_3, _S22, _S16, kernelContext_3);
    float lNE_0 = lumaFxaa_0(_S26);

#line 178
    float3 _S27 = loadColor_0(w_3, h_3, _S20, _S18, kernelContext_3);
    float lSW_0 = lumaFxaa_0(_S27);

#line 179
    float3 _S28 = loadColor_0(w_3, h_3, _S22, _S18, kernelContext_3);
    float lSE_0 = lumaFxaa_0(_S28);

    float lNS_0 = lN_0 + lS_0;
    float lWE_0 = lW_0 + lE_0;
    float subpixRcpRange_0 = 1.0f / lRange_0;
    float subpixNSWE_0 = lNS_0 + lWE_0;
    float _S29 = -2.0f * lM_0;

    float lNESE_0 = lNE_0 + lSE_0;



    float lNWSW_0 = lNW_0 + lSW_0;

#line 201
    bool horzSpan_0 = (abs(-2.0f * lW_0 + lNWSW_0) + (abs(_S29 + lNS_0) * 2.0f + abs(-2.0f * lE_0 + lNESE_0))) >= (abs(-2.0f * lS_0 + (lSW_0 + lSE_0)) + (abs(_S29 + lWE_0) * 2.0f + abs(-2.0f * lN_0 + (lNW_0 + lNE_0))));

#line 201
    float l1_0;
    if(horzSpan_0)
    {

#line 202
        l1_0 = lN_0;

#line 202
    }
    else
    {

#line 202
        l1_0 = lW_0;

#line 202
    }

#line 202
    float l2_0;
    if(horzSpan_0)
    {

#line 203
        l2_0 = lS_0;

#line 203
    }
    else
    {

#line 203
        l2_0 = lE_0;

#line 203
    }
    float grad1_0 = abs(l1_0 - lM_0);
    float grad2_0 = abs(l2_0 - lM_0);
    bool is1Steepest_0 = grad1_0 >= grad2_0;
    float gradScaled_0 = 0.25f * max(grad1_0, grad2_0);

#line 207
    float stepDir_0;

    if(is1Steepest_0)
    {

#line 209
        stepDir_0 = -1.0f;

#line 209
    }
    else
    {

#line 209
        stepDir_0 = 1.0f;

#line 209
    }
    if(is1Steepest_0)
    {
    }
    else
    {

#line 210
        l1_0 = l2_0;

#line 210
    }

#line 210
    float lLocalAvg_0 = 0.5f * (l1_0 + lM_0);

    float _S30 = float(_S13);

#line 212
    float _S31 = float(_S14);

#line 212
    float2 pos_0 = float2(_S30, _S31);

#line 212
    float2 off_0;
    if(horzSpan_0)
    {

#line 213
        off_0 = float2(1.0f, 0.0f);

#line 213
    }
    else
    {

#line 213
        off_0 = float2(0.0f, 1.0f);

#line 213
    }

#line 213
    float2 pos1_0;
    if(horzSpan_0)
    {

#line 214
        pos1_0 = float2(0.0f, stepDir_0 * 0.5f);

#line 214
    }
    else
    {

#line 214
        pos1_0 = float2(stepDir_0 * 0.5f, 0.0f);

#line 214
    }

#line 214
    float2 curPos_0 = pos_0 + pos1_0;

    float2 pos1_1 = curPos_0 - off_0;
    float2 pos2_0 = curPos_0 + off_0;

#line 217
    float3 _S32 = sampleColor_0(w_3, h_3, pos1_1.x, pos1_1.y, kernelContext_3);
    float lEnd1_0 = lumaFxaa_0(_S32) - lLocalAvg_0;

#line 218
    float3 _S33 = sampleColor_0(w_3, h_3, pos2_0.x, pos2_0.y, kernelContext_3);
    float lEnd2_0 = lumaFxaa_0(_S33) - lLocalAvg_0;

    bool _S34 = (abs(lEnd2_0)) >= gradScaled_0;

#line 221
    bool reached1_0 = (abs(lEnd1_0)) >= gradScaled_0;

#line 221
    bool reached2_0 = _S34;

#line 221
    float lEnd1_1 = lEnd1_0;

#line 221
    float lEnd2_1 = lEnd2_0;

#line 221
    int i_0 = int(0);

#line 221
    pos1_0 = pos1_1;

#line 221
    float2 pos2_1 = pos2_0;
    for(;;)
    {

#line 222
        bool _S35;

#line 222
        if(i_0 < int(6))
        {

#line 222
            if(reached1_0)
            {

#line 222
                _S35 = reached2_0;

#line 222
            }
            else
            {

#line 222
                _S35 = false;

#line 222
            }

#line 222
            _S35 = !_S35;

#line 222
        }
        else
        {

#line 222
            _S35 = false;

#line 222
        }

#line 222
        if(_S35)
        {
        }
        else
        {

#line 222
            break;
        }
        if(i_0 < int(3))
        {

#line 224
            stepMul_0 = 1.0f;

#line 224
        }
        else
        {

#line 224
            stepMul_0 = 2.0f;

#line 224
        }
        if(!reached1_0)
        {
            float2 pos1_2 = pos1_0 - off_0 * float2(stepMul_0) ;

#line 227
            float3 _S36 = sampleColor_0(w_3, h_3, pos1_2.x, pos1_2.y, kernelContext_3);
            float lEnd1_2 = lumaFxaa_0(_S36) - lLocalAvg_0;

#line 228
            reached1_0 = (abs(lEnd1_2)) >= gradScaled_0;

#line 228
            lEnd1_1 = lEnd1_2;

#line 228
            pos1_0 = pos1_2;

#line 225
        }

#line 231
        if(!reached2_0)
        {
            float2 pos2_2 = pos2_1 + off_0 * float2(stepMul_0) ;

#line 233
            float3 _S37 = sampleColor_0(w_3, h_3, pos2_2.x, pos2_2.y, kernelContext_3);
            float lEnd2_2 = lumaFxaa_0(_S37) - lLocalAvg_0;

#line 234
            reached2_0 = (abs(lEnd2_2)) >= gradScaled_0;

#line 234
            lEnd2_1 = lEnd2_2;

#line 234
            pos2_1 = pos2_2;

#line 231
        }

#line 222
        i_0 = i_0 + int(1);

#line 222
    }

#line 239
    if(horzSpan_0)
    {

#line 239
        stepMul_0 = _S30 - pos1_0.x;

#line 239
    }
    else
    {

#line 239
        stepMul_0 = _S31 - pos1_0.y;

#line 239
    }

#line 239
    float dist2_0;
    if(horzSpan_0)
    {

#line 240
        dist2_0 = pos2_1.x - _S30;

#line 240
    }
    else
    {

#line 240
        dist2_0 = pos2_1.y - _S31;

#line 240
    }



    float pixelOff_0 = - min(stepMul_0, dist2_0) / max(stepMul_0 + dist2_0, 9.9999997473787516e-06f) + 0.5f;
    bool lMSmaller_0 = lM_0 < lLocalAvg_0;
    if(stepMul_0 < dist2_0)
    {

#line 246
        l1_0 = lEnd1_1;

#line 246
    }
    else
    {

#line 246
        l1_0 = lEnd2_1;

#line 246
    }

#line 246
    float edgeOff_0;
    if((l1_0 < 0.0f) != lMSmaller_0)
    {

#line 247
        edgeOff_0 = pixelOff_0;

#line 247
    }
    else
    {

#line 247
        edgeOff_0 = 0.0f;

#line 247
    }


    float subpixB_0 = clamp(abs((subpixNSWE_0 * 2.0f + lNWSW_0 + lNESE_0) * 0.083333335816860199f - lM_0) * subpixRcpRange_0, 0.0f, 1.0f);
    float subpixC_0 = (-2.0f * subpixB_0 + 3.0f) * subpixB_0 * subpixB_0;


    float _S38 = max(edgeOff_0, subpixC_0 * subpixC_0 * 0.64999997615814209f);
    if(horzSpan_0)
    {

#line 255
        off_0 = float2(0.0f, stepDir_0 * _S38);

#line 255
    }
    else
    {

#line 255
        off_0 = float2(stepDir_0 * _S38, 0.0f);

#line 255
    }

#line 255
    float2 finalPos_0 = pos_0 + off_0;

#line 255
    float3 _S39 = sampleColor_0(w_3, h_3, finalPos_0.x, finalPos_0.y, kernelContext_3);
    return _S39;
}


#line 134
float3 softKneeBright_0(float3 c_2, float threshold_0)
{
    float _S40 = max(lum_0(c_2), 0.0f);
    float _S41 = max(threshold_0 * 0.5f, 9.9999997473787516e-05f);
    float _S42 = _S40 - threshold_0;

#line 138
    float soft_0 = clamp(_S42 + _S41, 0.0f, 2.0f * _S41);


    return c_2 * float3(max(max(soft_0 * soft_0 / (4.0f * _S41), _S42) / max(_S40, 9.9999997473787516e-06f), 0.0f)) ;
}


#line 88
float3 bilinearTex_0(uint texSlot_0, float u_0, float v_0, KernelContext_0 thread* kernelContext_4)
{
    uint ti_0 = (texSlot_0 - 1U) * 3U;
    uint off_1 = kernelContext_4->stylizeTexInfo_0[ti_0];
    uint w_4 = kernelContext_4->stylizeTexInfo_0[ti_0 + 1U];
    uint h_4 = kernelContext_4->stylizeTexInfo_0[ti_0 + 2U];
    uint _S43 = w_4 - 1U;

#line 94
    float x_4 = clamp(u_0 * float(w_4) - 0.5f, 0.0f, float(_S43));
    uint _S44 = h_4 - 1U;

#line 95
    float y_3 = clamp(v_0 * float(h_4) - 0.5f, 0.0f, float(_S44));
    uint x0_1 = uint(x_4);
    uint y0_1 = uint(y_3);
    uint _S45 = min(x0_1 + 1U, _S43);



    uint _S46 = off_1 + y0_1 * w_4;

#line 102
    uint o00_0 = 3U * (_S46 + x0_1);
    uint o10_0 = 3U * (_S46 + _S45);
    uint _S47 = off_1 + min(y0_1 + 1U, _S44) * w_4;

#line 104
    uint o01_0 = 3U * (_S47 + x0_1);
    uint o11_0 = 3U * (_S47 + _S45);

#line 110
    float3 _S48 = float3((x_4 - float(x0_1))) ;

#line 110
    return mix(mix(float3(kernelContext_4->stylizeTexels_0[o00_0], kernelContext_4->stylizeTexels_0[o00_0 + 1U], kernelContext_4->stylizeTexels_0[o00_0 + 2U]), float3(kernelContext_4->stylizeTexels_0[o10_0], kernelContext_4->stylizeTexels_0[o10_0 + 1U], kernelContext_4->stylizeTexels_0[o10_0 + 2U]), _S48), mix(float3(kernelContext_4->stylizeTexels_0[o01_0], kernelContext_4->stylizeTexels_0[o01_0 + 1U], kernelContext_4->stylizeTexels_0[o01_0 + 2U]), float3(kernelContext_4->stylizeTexels_0[o11_0], kernelContext_4->stylizeTexels_0[o11_0 + 1U], kernelContext_4->stylizeTexels_0[o11_0 + 2U]), _S48), float3((y_3 - float(y0_1))) );
}


#line 22
float grainNoise_0(uint idx_0)
{
    uint state_0 = idx_0 * 747796405U + 2891336453U;
    uint word_0 = ((state_0 >> ((state_0 >> 28U) + 4U)) ^ state_0) * 277803737U;

    return float(((word_0 >> 22U) ^ word_0) >> 8U) * 5.9604644775390625e-08f * 2.0f - 1.0f;
}


#line 261
[[kernel]] void postprocess(uint3 tid_2 [[thread_position_in_grid]], uint device* stylizeParams_1 [[buffer(0)]], float device* albedoDepth_1 [[buffer(3)]], float device* inColor_1 [[buffer(1)]], uint device* materialIds_1 [[buffer(5)]], uint device* stylizeHeaders_1 [[buffer(6)]], float device* uvSdf_1 [[buffer(8)]], uint device* stylizeTexInfo_1 [[buffer(10)]], float device* stylizeTexels_1 [[buffer(11)]], uint device* objectIds_1 [[buffer(4)]], float device* normals_1 [[buffer(2)]], float device* coverage_1 [[buffer(9)]], float device* outBeauty_1 [[buffer(7)]])
{

#line 261
    float edgeAlpha_0;

#line 261
    thread KernelContext_0 kernelContext_5;

#line 261
    (&kernelContext_5)->stylizeParams_0 = stylizeParams_1;

#line 261
    (&kernelContext_5)->albedoDepth_0 = albedoDepth_1;

#line 261
    (&kernelContext_5)->inColor_0 = inColor_1;

#line 261
    (&kernelContext_5)->materialIds_0 = materialIds_1;

#line 261
    (&kernelContext_5)->stylizeHeaders_0 = stylizeHeaders_1;

#line 261
    (&kernelContext_5)->uvSdf_0 = uvSdf_1;

#line 261
    (&kernelContext_5)->stylizeTexInfo_0 = stylizeTexInfo_1;

#line 261
    (&kernelContext_5)->stylizeTexels_0 = stylizeTexels_1;

#line 261
    (&kernelContext_5)->objectIds_0 = objectIds_1;

#line 261
    (&kernelContext_5)->normals_0 = normals_1;

#line 261
    (&kernelContext_5)->coverage_0 = coverage_1;

#line 261
    (&kernelContext_5)->outBeauty_0 = outBeauty_1;

    uint w_5 = stylizeParams_1[int(0)];
    uint h_5 = stylizeParams_1[int(1)];
    uint _S49 = tid_2.x;

#line 265
    bool _S50;

#line 265
    if(_S49 >= w_5)
    {

#line 265
        _S50 = true;

#line 265
    }
    else
    {

#line 265
        _S50 = (tid_2.y) >= h_5;

#line 265
    }

#line 265
    if(_S50)
    {

#line 266
        return;
    }

#line 267
    uint _S51 = tid_2.y;

#line 267
    uint _S52 = _S51 * w_5;

#line 267
    uint pixel_1 = _S52 + _S49;
    uint postFlags_0 = (&kernelContext_5)->stylizeParams_0[int(35)];
    float dofScale_0 = (as_type<float>(((&kernelContext_5)->stylizeParams_0[int(33)])));
    float dofFocus_0 = (as_type<float>(((&kernelContext_5)->stylizeParams_0[int(34)])));
    float ca_0 = (as_type<float>(((&kernelContext_5)->stylizeParams_0[int(27)])));

#line 271
    float3 col_0;

    if(dofScale_0 > 0.0f)
    {

#line 273
        float3 _S53 = evalBokehDof_0(w_5, h_5, tid_2.xy, pixel_1, dofFocus_0, dofScale_0, &kernelContext_5);


        if(ca_0 > 0.0f)
        {
            float _S54 = float(_S49);
            float _S55 = float(_S51);
            float sx_0 = ((_S54 + 0.5f) / float(w_5) * 2.0f - 1.0f) * ca_0;
            float sy_0 = ((_S55 + 0.5f) / float(h_5) * 2.0f - 1.0f) * ca_0;

#line 281
            float3 _S56 = sampleColor_0(w_5, h_5, _S54 + sx_0, _S55 + sy_0, &kernelContext_5);
            float cr_0 = _S56.x;

#line 282
            float3 _S57 = sampleColor_0(w_5, h_5, _S54 - sx_0, _S55 - sy_0, &kernelContext_5);

#line 282
            col_0 = float3(mix(_S53.x, cr_0, 0.64999997615814209f), _S53.y, mix(_S53.z, _S57.z, 0.64999997615814209f));

#line 276
        }
        else
        {

#line 276
            col_0 = _S53;

#line 276
        }

#line 273
    }
    else
    {

#line 287
        if(ca_0 > 0.0f)
        {
            float _S58 = float(_S49);
            float _S59 = float(_S51);
            float sx_1 = ((_S58 + 0.5f) / float(w_5) * 2.0f - 1.0f) * ca_0;
            float sy_1 = ((_S59 + 0.5f) / float(h_5) * 2.0f - 1.0f) * ca_0;

#line 292
            float3 _S60 = sampleColor_0(w_5, h_5, _S58 + sx_1, _S59 + sy_1, &kernelContext_5);
            float cr_1 = _S60.x;
            float cg_0 = (&kernelContext_5)->inColor_0[3U * pixel_1 + 1U];

#line 294
            float3 _S61 = sampleColor_0(w_5, h_5, _S58 - sx_1, _S59 - sy_1, &kernelContext_5);

#line 294
            col_0 = float3(cr_1, cg_0, _S61.z);

#line 287
        }
        else
        {

#line 298
            if((postFlags_0 & 2U) != 0U)
            {

#line 298
                float3 _S62 = evalFxaa_0(w_5, h_5, tid_2.xy, &kernelContext_5);

#line 298
                col_0 = _S62;

#line 298
            }
            else
            {



                uint _S63 = 3U * pixel_1;

#line 304
                col_0 = float3((&kernelContext_5)->inColor_0[_S63], (&kernelContext_5)->inColor_0[_S63 + 1U], (&kernelContext_5)->inColor_0[_S63 + 2U]);

#line 298
            }

#line 287
        }

#line 273
    }

#line 307
    float sharpenAmt_0 = (as_type<float>(((&kernelContext_5)->stylizeParams_0[int(32)])));
    if(sharpenAmt_0 > 0.0f)
    {

#line 308
        uint xm_0;

        if(_S49 > 0U)
        {

#line 310
            xm_0 = _S49 - 1U;

#line 310
        }
        else
        {

#line 310
            xm_0 = 0U;

#line 310
        }
        uint _S64 = min(_S49 + 1U, w_5 - 1U);

#line 311
        uint ym_0;
        if(_S51 > 0U)
        {

#line 312
            ym_0 = _S51 - 1U;

#line 312
        }
        else
        {

#line 312
            ym_0 = 0U;

#line 312
        }

        uint jL_0 = 3U * (_S52 + xm_0);
        uint jR_0 = 3U * (_S52 + _S64);
        uint jU_0 = 3U * (ym_0 * w_5 + _S49);
        uint jD_0 = 3U * (min(_S51 + 1U, h_5 - 1U) * w_5 + _S49);
        float3 cL_0 = float3((&kernelContext_5)->inColor_0[jL_0], (&kernelContext_5)->inColor_0[jL_0 + 1U], (&kernelContext_5)->inColor_0[jL_0 + 2U]);
        float3 cR_0 = float3((&kernelContext_5)->inColor_0[jR_0], (&kernelContext_5)->inColor_0[jR_0 + 1U], (&kernelContext_5)->inColor_0[jR_0 + 2U]);
        float3 cU_0 = float3((&kernelContext_5)->inColor_0[jU_0], (&kernelContext_5)->inColor_0[jU_0 + 1U], (&kernelContext_5)->inColor_0[jU_0 + 2U]);
        float3 cD_0 = float3((&kernelContext_5)->inColor_0[jD_0], (&kernelContext_5)->inColor_0[jD_0 + 1U], (&kernelContext_5)->inColor_0[jD_0 + 2U]);
        uint _S65 = 3U * pixel_1;

#line 322
        float3 c0_1 = float3((&kernelContext_5)->inColor_0[_S65], (&kernelContext_5)->inColor_0[_S65 + 1U], (&kernelContext_5)->inColor_0[_S65 + 2U]);

#line 322
        col_0 = max(clamp(col_0 + (col_0 - float3(0.25f)  * (cL_0 + cR_0 + cU_0 + cD_0)) * float3((sharpenAmt_0 * 1.5f)) , min(c0_1, min(min(cL_0, cR_0), min(cU_0, cD_0))) * float3(0.85000002384185791f) , max(c0_1, max(max(cL_0, cR_0), max(cU_0, cD_0))) * float3(1.1499999761581421f) ), float3(0.0f) );

#line 308
    }

#line 330
    float bloomIntensity_0 = (as_type<float>(((&kernelContext_5)->stylizeParams_0[int(24)])));

#line 330
    bool _S66;

#line 330
    float3 c_3;

#line 330
    int dy_0;

#line 330
    int dx_0;

#line 330
    float effW_0;

#line 330
    float edgeAlpha_1;
    if(bloomIntensity_0 > 0.0f)
    {
        float _S67 = (as_type<float>(((&kernelContext_5)->stylizeParams_0[int(25)])));
        float radius_0 = clamp((as_type<float>(((&kernelContext_5)->stylizeParams_0[int(26)]))), 0.5f, 16.0f);
        int r_0 = int(ceil(radius_0));
        float _S68 = max(radius_0 * 0.5f, 0.5f);
        float _S69 = 0.5f / (_S68 * _S68);
        float3 _S70 = float3(0.0f) ;

        int _S71 = - r_0;

#line 340
        dy_0 = _S71;

#line 340
        c_3 = _S70;

#line 340
        effW_0 = 0.0f;

#line 340
        for(;;)
        {

#line 340
            if(dy_0 <= r_0)
            {
            }
            else
            {

#line 340
                break;
            }
            int sy_2 = int(_S51) + dy_0;
            if(sy_2 < int(0))
            {

#line 343
                _S50 = true;

#line 343
            }
            else
            {

#line 343
                _S50 = sy_2 >= int(h_5);

#line 343
            }

#line 343
            float3 sum_1;

#line 343
            if(_S50)
            {

#line 343
                sum_1 = c_3;

#line 343
                edgeAlpha_1 = effW_0;
                dy_0 = dy_0 + int(1);

#line 344
                c_3 = sum_1;

#line 344
                effW_0 = edgeAlpha_1;

#line 340
                continue;
            }

#line 340
            dx_0 = _S71;

#line 340
            sum_1 = c_3;

#line 340
            edgeAlpha_1 = effW_0;

#line 345
            for(;;)
            {

#line 345
                if(dx_0 <= r_0)
                {
                }
                else
                {

#line 345
                    break;
                }
                int sx_2 = int(_S49) + dx_0;
                if(sx_2 < int(0))
                {

#line 348
                    _S66 = true;

#line 348
                }
                else
                {

#line 348
                    _S66 = sx_2 >= int(w_5);

#line 348
                }

#line 348
                if(_S66)
                {

#line 349
                    dx_0 = dx_0 + int(1);

#line 345
                    continue;
                }



                uint j_2 = 3U * (uint(sy_2) * w_5 + uint(sx_2));

                float wt_1 = exp(- float(dx_0 * dx_0 + dy_0 * dy_0) * _S69);

                float wsum_0 = edgeAlpha_1 + wt_1;

#line 354
                sum_1 = sum_1 + float3(wt_1)  * softKneeBright_0(float3((&kernelContext_5)->inColor_0[j_2], (&kernelContext_5)->inColor_0[j_2 + 1U], (&kernelContext_5)->inColor_0[j_2 + 2U]), _S67);

#line 354
                edgeAlpha_1 = wsum_0;

#line 345
                dx_0 = dx_0 + int(1);

#line 345
            }

#line 340
            dy_0 = dy_0 + int(1);

#line 340
            c_3 = sum_1;

#line 340
            effW_0 = edgeAlpha_1;

#line 340
        }

#line 357
        if(effW_0 > 0.0f)
        {

#line 357
            col_0 = col_0 + c_3 * float3((bloomIntensity_0 / effW_0)) ;

#line 357
        }

#line 331
    }

#line 361
    uint id_0 = (&kernelContext_5)->materialIds_0[pixel_1];
    if((postFlags_0 & 1U) != 0U)
    {

#line 362
        _S50 = id_0 > 0U;

#line 362
    }
    else
    {

#line 362
        _S50 = false;

#line 362
    }

#line 362
    if(_S50)
    {

#line 362
        _S50 = id_0 <= ((&kernelContext_5)->stylizeParams_0)[int(21)];

#line 362
    }
    else
    {

#line 362
        _S50 = false;

#line 362
    }

#line 362
    if(_S50)
    {
        uint ho_0 = (id_0 - 1U) * 20U;
        if((&kernelContext_5)->stylizeHeaders_0[ho_0 + 8U] != 0U)
        {
            float opacity_0 = (as_type<float>(((&kernelContext_5)->stylizeHeaders_0[ho_0 + 4U])));
            float3 lineCol_0 = float3((as_type<float>(((&kernelContext_5)->stylizeHeaders_0[ho_0 + 9U]))), (as_type<float>(((&kernelContext_5)->stylizeHeaders_0[ho_0 + 10U]))), (as_type<float>(((&kernelContext_5)->stylizeHeaders_0[ho_0 + 11U]))));

#line 373
            float lineW_0 = (as_type<float>(((&kernelContext_5)->stylizeHeaders_0[ho_0 + 12U])));
            float _S72 = (as_type<float>(((&kernelContext_5)->stylizeHeaders_0[ho_0 + 13U])));
            float _S73 = (as_type<float>(((&kernelContext_5)->stylizeHeaders_0[ho_0 + 14U])));
            float sm_0 = (as_type<float>(((&kernelContext_5)->stylizeHeaders_0[ho_0 + 15U])));
            float distFade_0 = (as_type<float>(((&kernelContext_5)->stylizeHeaders_0[ho_0 + 16U])));
            uint maskSlot_0 = (&kernelContext_5)->stylizeHeaders_0[ho_0 + 17U];
            float myDepth_1 = (&kernelContext_5)->albedoDepth_0[4U * pixel_1 + 3U];

            if(distFade_0 > 0.0f)
            {

#line 381
                _S50 = myDepth_1 > 0.0f;

#line 381
            }
            else
            {

#line 381
                _S50 = false;

#line 381
            }

#line 381
            if(_S50)
            {

#line 381
                effW_0 = lineW_0 * clamp(distFade_0 / myDepth_1, 0.0f, 1.0f);

#line 381
            }
            else
            {

#line 381
                effW_0 = lineW_0;

#line 381
            }

            if(maskSlot_0 > 0U)
            {
                uint _S74 = 3U * pixel_1;
                uint _S75 = _S74 + 1U;

#line 386
                float3 _S76 = bilinearTex_0(maskSlot_0, (&kernelContext_5)->uvSdf_0[_S74] - floor((&kernelContext_5)->uvSdf_0[_S74]), (&kernelContext_5)->uvSdf_0[_S75] - floor((&kernelContext_5)->uvSdf_0[_S75]), &kernelContext_5);

#line 386
                effW_0 = effW_0 * clamp(_S76.x, 0.0f, 1.0f);

#line 383
            }

#line 389
            if(effW_0 > 9.9999997473787516e-05f)
            {
                float widthAlpha_0 = clamp(effW_0, 0.0f, 1.0f);
                float _S77 = max(effW_0, 1.0f);
                float maxD_0 = _S77 + sm_0;
                float _S78 = maxD_0 * maxD_0;
                int r_1 = int(ceil(maxD_0));
                uint _S79 = (&kernelContext_5)->objectIds_0[pixel_1];
                uint _S80 = 3U * pixel_1;

#line 397
                float3 _S81 = float3((&kernelContext_5)->normals_0[_S80], (&kernelContext_5)->normals_0[_S80 + 1U], (&kernelContext_5)->normals_0[_S80 + 2U]);

                bool _S82 = sm_0 > 0.0f;

#line 399
                if(_S82)
                {
                    float cov_0 = (&kernelContext_5)->coverage_0[pixel_1];
                    if(cov_0 > 0.0f)
                    {

#line 402
                        _S50 = cov_0 < 1.0f;

#line 402
                    }
                    else
                    {

#line 402
                        _S50 = false;

#line 402
                    }

#line 402
                    if(_S50)
                    {

#line 402
                        edgeAlpha_1 = clamp((1.0f - cov_0) * 2.0f, 0.0f, 1.0f);

#line 402
                    }
                    else
                    {

#line 402
                        edgeAlpha_1 = 0.0f;

#line 402
                    }

#line 399
                }
                else
                {

#line 399
                    edgeAlpha_1 = 0.0f;

#line 399
                }

#line 405
                int _S83 = - r_1;

#line 405
                dy_0 = _S83;

#line 405
                for(;;)
                {

#line 405
                    if(dy_0 <= r_1)
                    {

#line 405
                        _S50 = edgeAlpha_1 < 1.0f;

#line 405
                    }
                    else
                    {

#line 405
                        _S50 = false;

#line 405
                    }

#line 405
                    if(_S50)
                    {
                    }
                    else
                    {

#line 405
                        break;
                    }
                    int ny_0 = int(_S51) + dy_0;
                    if(ny_0 < int(0))
                    {

#line 408
                        _S66 = true;

#line 408
                    }
                    else
                    {

#line 408
                        _S66 = ny_0 >= int(h_5);

#line 408
                    }

#line 408
                    if(_S66)
                    {

#line 409
                        dy_0 = dy_0 + int(1);

#line 405
                        continue;
                    }

#line 405
                    float edgeAlpha_2 = edgeAlpha_1;

#line 405
                    dx_0 = _S83;

#line 410
                    for(;;)
                    {

#line 410
                        if(dx_0 <= r_1)
                        {
                        }
                        else
                        {

#line 410
                            edgeAlpha_0 = edgeAlpha_2;

#line 410
                            break;
                        }

#line 410
                        bool _S84;

                        if(dx_0 == int(0))
                        {

#line 412
                            _S84 = dy_0 == int(0);

#line 412
                        }
                        else
                        {

#line 412
                            _S84 = false;

#line 412
                        }

#line 412
                        if(_S84)
                        {

#line 413
                            dx_0 = dx_0 + int(1);

#line 410
                            continue;
                        }


                        float d2_0 = float(dx_0 * dx_0 + dy_0 * dy_0);
                        if(d2_0 > _S78)
                        {

#line 416
                            dx_0 = dx_0 + int(1);

#line 410
                            continue;
                        }

#line 417
                        int nx_0 = int(_S49) + dx_0;

#line 417
                        bool _S85;
                        if(nx_0 < int(0))
                        {

#line 418
                            _S85 = true;

#line 418
                        }
                        else
                        {

#line 418
                            _S85 = nx_0 >= int(w_5);

#line 418
                        }

#line 418
                        if(_S85)
                        {

#line 419
                            dx_0 = dx_0 + int(1);

#line 410
                            continue;
                        }

#line 420
                        float d_1 = sqrt(d2_0);
                        if(_S82)
                        {

#line 421
                            edgeAlpha_0 = clamp((maxD_0 - d_1) / sm_0, 0.0f, 1.0f);

#line 421
                        }
                        else
                        {

#line 421
                            if(d_1 <= _S77)
                            {

#line 421
                                effW_0 = 1.0f;

#line 421
                            }
                            else
                            {

#line 421
                                effW_0 = 0.0f;

#line 421
                            }

#line 421
                            edgeAlpha_0 = effW_0;

#line 421
                        }
                        if(edgeAlpha_0 <= 0.0f)
                        {

#line 423
                            dx_0 = dx_0 + int(1);

#line 410
                            continue;
                        }

#line 424
                        uint j_3 = uint(ny_0) * w_5 + uint(nx_0);

                        float nDepth_0 = (&kernelContext_5)->albedoDepth_0[4U * j_3 + 3U];
                        bool sameObj_0 = (&kernelContext_5)->objectIds_0[j_3] == _S79;
                        uint _S86 = 3U * j_3;

#line 428
                        float3 nN_0 = float3((&kernelContext_5)->normals_0[_S86], (&kernelContext_5)->normals_0[_S86 + 1U], (&kernelContext_5)->normals_0[_S86 + 2U]);

#line 428
                        float eSil_0;
                        if((&kernelContext_5)->materialIds_0[j_3] == 0U)
                        {

#line 429
                            eSil_0 = 1.0f;

#line 429
                        }
                        else
                        {

#line 429
                            eSil_0 = 0.0f;

#line 429
                        }
                        float rel_0 = (nDepth_0 - myDepth_1) / max(myDepth_1, 9.99999997475242708e-07f);

#line 430
                        float eDepth_0;

                        if(_S82)
                        {

#line 432
                            eDepth_0 = smoothstepRust_0(_S72, _S72 + max(_S72 * sm_0, 9.9999997473787516e-05f), rel_0);

#line 432
                        }
                        else
                        {

#line 433
                            if(rel_0 > _S72)
                            {

#line 433
                                effW_0 = 1.0f;

#line 433
                            }
                            else
                            {

#line 433
                                effW_0 = 0.0f;

#line 433
                            }

#line 433
                            eDepth_0 = effW_0;

#line 432
                        }

#line 432
                        float eCrease_0;


                        if(sameObj_0)
                        {
                            float ndot_0 = dot(_S81, nN_0);

                            if(_S82)
                            {

#line 439
                                effW_0 = smoothstepRust_0(_S73, _S73 - 0.15000000596046448f * sm_0, ndot_0);

#line 439
                            }
                            else
                            {

#line 440
                                if(ndot_0 < _S73)
                                {

#line 440
                                    effW_0 = 1.0f;

#line 440
                                }
                                else
                                {

#line 440
                                    effW_0 = 0.0f;

#line 440
                                }

#line 439
                            }

#line 439
                            eCrease_0 = effW_0;

#line 435
                        }
                        else
                        {

#line 435
                            eCrease_0 = 0.0f;

#line 435
                        }

#line 443
                        float _S87 = max(edgeAlpha_2, max(eSil_0, max(eDepth_0, eCrease_0)) * edgeAlpha_0);
                        if(_S87 >= 1.0f)
                        {

#line 444
                            edgeAlpha_0 = _S87;
                            break;
                        }

#line 445
                        edgeAlpha_2 = _S87;

#line 410
                        dx_0 = dx_0 + int(1);

#line 410
                    }

#line 410
                    edgeAlpha_1 = edgeAlpha_0;

#line 405
                    dy_0 = dy_0 + int(1);

#line 405
                }

#line 448
                float alpha_0 = clamp(opacity_0 * widthAlpha_0 * edgeAlpha_1, 0.0f, 1.0f);
                if(alpha_0 > 0.0f)
                {

#line 449
                    col_0 = mix(col_0, lineCol_0, float3(alpha_0) );

#line 449
                }

#line 389
            }

#line 365
        }

#line 362
    }

#line 455
    if((&kernelContext_5)->stylizeParams_0[int(23)] != 0U)
    {

        float sat_0 = (as_type<float>(((&kernelContext_5)->stylizeParams_0[int(17)])));

        float contrast_0 = (as_type<float>(((&kernelContext_5)->stylizeParams_0[int(28)])));
        float3 c_4 = col_0 * float3((as_type<float>(((&kernelContext_5)->stylizeParams_0[int(16)]))))  * float3((as_type<float>(((&kernelContext_5)->stylizeParams_0[int(18)]))), (as_type<float>(((&kernelContext_5)->stylizeParams_0[int(19)]))), (as_type<float>(((&kernelContext_5)->stylizeParams_0[int(20)]))));
        if((abs(contrast_0 - 1.0f)) > 9.9999997473787516e-06f)
        {

#line 462
            float3 _S88 = float3(0.18000000715255737f) ;

#line 462
            c_3 = _S88 * pow(max(c_4 / _S88, float3(0.0f) ), float3(contrast_0) );

#line 462
        }
        else
        {

#line 462
            c_3 = c_4;

#line 462
        }

#line 462
        float3 _S89 = float3(lum_0(c_3)) ;

#line 462
        col_0 = max(_S89 + (c_3 - _S89) * float3(sat_0) , float3(0.0f) );

#line 455
    }

#line 468
    float vig_0 = (as_type<float>(((&kernelContext_5)->stylizeParams_0[int(29)])));
    if(vig_0 > 0.0f)
    {
        float smooth_0 = clamp((as_type<float>(((&kernelContext_5)->stylizeParams_0[int(30)]))), 0.05000000074505806f, 1.0f);
        float nx_1 = (float(_S49) + 0.5f) / float(w_5) * 2.0f - 1.0f;
        float ny_1 = (float(_S51) + 0.5f) / float(h_5) * 2.0f - 1.0f;

        float _S90 = max(1.1499999761581421f - smooth_0, 0.0f);

#line 475
        col_0 = col_0 * float3(max(1.0f - vig_0 * smoothstepRust_0(_S90, _S90 + max(smooth_0, 0.10000000149011612f) * 0.89999997615814209f, sqrt(nx_1 * nx_1 + ny_1 * ny_1)), 0.0f)) ;

#line 469
    }

#line 481
    float grain_0 = (as_type<float>(((&kernelContext_5)->stylizeParams_0[int(31)])));
    if(grain_0 > 0.0f)
    {

        float _S91 = max(lum_0(col_0), 0.0f);
        float _S92 = 1.0f + _S91;

#line 486
        col_0 = max(col_0 + float3((grainNoise_0(pixel_1 + (postFlags_0 >> 8U) * 16645251U) * grain_0 * (0.25f + 0.75f * (4.0f * _S91 / (_S92 * _S92))))) , float3(0.0f) );

#line 482
    }

#line 491
    uint _S93 = 3U * pixel_1;

#line 491
    *((&kernelContext_5)->outBeauty_0+_S93) = col_0.x;
    *((&kernelContext_5)->outBeauty_0+(_S93 + 1U)) = col_0.y;
    *((&kernelContext_5)->outBeauty_0+(_S93 + 2U)) = col_0.z;
    return;
}

