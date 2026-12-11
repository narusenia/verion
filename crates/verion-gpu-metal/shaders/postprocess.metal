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


#line 372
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

float3 softKneeBright_0(float3 c_1, float threshold_0)
{
    float _S12 = max(lum_0(c_1), 0.0f);
    float _S13 = max(threshold_0 * 0.5f, 9.9999997473787516e-05f);
    float _S14 = _S12 - threshold_0;

#line 138
    float soft_0 = clamp(_S14 + _S13, 0.0f, 2.0f * _S13);


    return c_1 * float3(max(max(soft_0 * soft_0 / (4.0f * _S13), _S14) / max(_S12, 9.9999997473787516e-06f), 0.0f)) ;
}


#line 88
float3 bilinearTex_0(uint texSlot_0, float u_0, float v_0, KernelContext_0 thread* kernelContext_2)
{
    uint ti_0 = (texSlot_0 - 1U) * 3U;
    uint off_0 = kernelContext_2->stylizeTexInfo_0[ti_0];
    uint w_2 = kernelContext_2->stylizeTexInfo_0[ti_0 + 1U];
    uint h_2 = kernelContext_2->stylizeTexInfo_0[ti_0 + 2U];
    uint _S15 = w_2 - 1U;

#line 94
    float x_2 = clamp(u_0 * float(w_2) - 0.5f, 0.0f, float(_S15));
    uint _S16 = h_2 - 1U;

#line 95
    float y_1 = clamp(v_0 * float(h_2) - 0.5f, 0.0f, float(_S16));
    uint x0_1 = uint(x_2);
    uint y0_1 = uint(y_1);
    uint _S17 = min(x0_1 + 1U, _S15);



    uint _S18 = off_0 + y0_1 * w_2;

#line 102
    uint o00_0 = 3U * (_S18 + x0_1);
    uint o10_0 = 3U * (_S18 + _S17);
    uint _S19 = off_0 + min(y0_1 + 1U, _S16) * w_2;

#line 104
    uint o01_0 = 3U * (_S19 + x0_1);
    uint o11_0 = 3U * (_S19 + _S17);

#line 110
    float3 _S20 = float3((x_2 - float(x0_1))) ;

#line 110
    return mix(mix(float3(kernelContext_2->stylizeTexels_0[o00_0], kernelContext_2->stylizeTexels_0[o00_0 + 1U], kernelContext_2->stylizeTexels_0[o00_0 + 2U]), float3(kernelContext_2->stylizeTexels_0[o10_0], kernelContext_2->stylizeTexels_0[o10_0 + 1U], kernelContext_2->stylizeTexels_0[o10_0 + 2U]), _S20), mix(float3(kernelContext_2->stylizeTexels_0[o01_0], kernelContext_2->stylizeTexels_0[o01_0 + 1U], kernelContext_2->stylizeTexels_0[o01_0 + 2U]), float3(kernelContext_2->stylizeTexels_0[o11_0], kernelContext_2->stylizeTexels_0[o11_0 + 1U], kernelContext_2->stylizeTexels_0[o11_0 + 2U]), _S20), float3((y_1 - float(y0_1))) );
}


#line 22
float grainNoise_0(uint idx_0)
{
    uint state_0 = idx_0 * 747796405U + 2891336453U;
    uint word_0 = ((state_0 >> ((state_0 >> 28U) + 4U)) ^ state_0) * 277803737U;

    return float(((word_0 >> 22U) ^ word_0) >> 8U) * 5.9604644775390625e-08f * 2.0f - 1.0f;
}


#line 146
[[kernel]] void postprocess(uint3 tid_1 [[thread_position_in_grid]], uint device* stylizeParams_1 [[buffer(0)]], float device* albedoDepth_1 [[buffer(3)]], float device* inColor_1 [[buffer(1)]], uint device* materialIds_1 [[buffer(5)]], uint device* stylizeHeaders_1 [[buffer(6)]], float device* uvSdf_1 [[buffer(8)]], uint device* stylizeTexInfo_1 [[buffer(10)]], float device* stylizeTexels_1 [[buffer(11)]], uint device* objectIds_1 [[buffer(4)]], float device* normals_1 [[buffer(2)]], float device* coverage_1 [[buffer(9)]], float device* outBeauty_1 [[buffer(7)]])
{

#line 146
    float edgeAlpha_0;

#line 146
    thread KernelContext_0 kernelContext_3;

#line 146
    (&kernelContext_3)->stylizeParams_0 = stylizeParams_1;

#line 146
    (&kernelContext_3)->albedoDepth_0 = albedoDepth_1;

#line 146
    (&kernelContext_3)->inColor_0 = inColor_1;

#line 146
    (&kernelContext_3)->materialIds_0 = materialIds_1;

#line 146
    (&kernelContext_3)->stylizeHeaders_0 = stylizeHeaders_1;

#line 146
    (&kernelContext_3)->uvSdf_0 = uvSdf_1;

#line 146
    (&kernelContext_3)->stylizeTexInfo_0 = stylizeTexInfo_1;

#line 146
    (&kernelContext_3)->stylizeTexels_0 = stylizeTexels_1;

#line 146
    (&kernelContext_3)->objectIds_0 = objectIds_1;

#line 146
    (&kernelContext_3)->normals_0 = normals_1;

#line 146
    (&kernelContext_3)->coverage_0 = coverage_1;

#line 146
    (&kernelContext_3)->outBeauty_0 = outBeauty_1;

    uint w_3 = stylizeParams_1[int(0)];
    uint h_3 = stylizeParams_1[int(1)];
    uint _S21 = tid_1.x;

#line 150
    bool _S22;

#line 150
    if(_S21 >= w_3)
    {

#line 150
        _S22 = true;

#line 150
    }
    else
    {

#line 150
        _S22 = (tid_1.y) >= h_3;

#line 150
    }

#line 150
    if(_S22)
    {

#line 151
        return;
    }

#line 152
    uint _S23 = tid_1.y;

#line 152
    uint _S24 = _S23 * w_3;

#line 152
    uint pixel_1 = _S24 + _S21;
    float dofScale_0 = (as_type<float>(((&kernelContext_3)->stylizeParams_0[int(33)])));
    float dofFocus_0 = (as_type<float>(((&kernelContext_3)->stylizeParams_0[int(34)])));
    float ca_0 = (as_type<float>(((&kernelContext_3)->stylizeParams_0[int(27)])));

#line 155
    float3 col_0;

    if(dofScale_0 > 0.0f)
    {

#line 157
        float3 _S25 = evalBokehDof_0(w_3, h_3, tid_1.xy, pixel_1, dofFocus_0, dofScale_0, &kernelContext_3);


        if(ca_0 > 0.0f)
        {
            float _S26 = float(_S21);
            float _S27 = float(_S23);
            float sx_0 = ((_S26 + 0.5f) / float(w_3) * 2.0f - 1.0f) * ca_0;
            float sy_0 = ((_S27 + 0.5f) / float(h_3) * 2.0f - 1.0f) * ca_0;

#line 165
            float3 _S28 = sampleColor_0(w_3, h_3, _S26 + sx_0, _S27 + sy_0, &kernelContext_3);
            float cr_0 = _S28.x;

#line 166
            float3 _S29 = sampleColor_0(w_3, h_3, _S26 - sx_0, _S27 - sy_0, &kernelContext_3);

#line 166
            col_0 = float3(mix(_S25.x, cr_0, 0.64999997615814209f), _S25.y, mix(_S25.z, _S29.z, 0.64999997615814209f));

#line 160
        }
        else
        {

#line 160
            col_0 = _S25;

#line 160
        }

#line 157
    }
    else
    {

#line 171
        if(ca_0 > 0.0f)
        {
            float _S30 = float(_S21);
            float _S31 = float(_S23);
            float sx_1 = ((_S30 + 0.5f) / float(w_3) * 2.0f - 1.0f) * ca_0;
            float sy_1 = ((_S31 + 0.5f) / float(h_3) * 2.0f - 1.0f) * ca_0;

#line 176
            float3 _S32 = sampleColor_0(w_3, h_3, _S30 + sx_1, _S31 + sy_1, &kernelContext_3);
            float cr_1 = _S32.x;
            float cg_0 = (&kernelContext_3)->inColor_0[3U * pixel_1 + 1U];

#line 178
            float3 _S33 = sampleColor_0(w_3, h_3, _S30 - sx_1, _S31 - sy_1, &kernelContext_3);

#line 178
            col_0 = float3(cr_1, cg_0, _S33.z);

#line 171
        }
        else
        {

#line 184
            uint _S34 = 3U * pixel_1;

#line 184
            col_0 = float3((&kernelContext_3)->inColor_0[_S34], (&kernelContext_3)->inColor_0[_S34 + 1U], (&kernelContext_3)->inColor_0[_S34 + 2U]);

#line 171
        }

#line 157
    }

#line 187
    float sharpenAmt_0 = (as_type<float>(((&kernelContext_3)->stylizeParams_0[int(32)])));
    if(sharpenAmt_0 > 0.0f)
    {

#line 188
        uint xm_0;

        if(_S21 > 0U)
        {

#line 190
            xm_0 = _S21 - 1U;

#line 190
        }
        else
        {

#line 190
            xm_0 = 0U;

#line 190
        }
        uint _S35 = min(_S21 + 1U, w_3 - 1U);

#line 191
        uint ym_0;
        if(_S23 > 0U)
        {

#line 192
            ym_0 = _S23 - 1U;

#line 192
        }
        else
        {

#line 192
            ym_0 = 0U;

#line 192
        }

        uint jL_0 = 3U * (_S24 + xm_0);
        uint jR_0 = 3U * (_S24 + _S35);
        uint jU_0 = 3U * (ym_0 * w_3 + _S21);
        uint jD_0 = 3U * (min(_S23 + 1U, h_3 - 1U) * w_3 + _S21);
        float3 cL_0 = float3((&kernelContext_3)->inColor_0[jL_0], (&kernelContext_3)->inColor_0[jL_0 + 1U], (&kernelContext_3)->inColor_0[jL_0 + 2U]);
        float3 cR_0 = float3((&kernelContext_3)->inColor_0[jR_0], (&kernelContext_3)->inColor_0[jR_0 + 1U], (&kernelContext_3)->inColor_0[jR_0 + 2U]);
        float3 cU_0 = float3((&kernelContext_3)->inColor_0[jU_0], (&kernelContext_3)->inColor_0[jU_0 + 1U], (&kernelContext_3)->inColor_0[jU_0 + 2U]);
        float3 cD_0 = float3((&kernelContext_3)->inColor_0[jD_0], (&kernelContext_3)->inColor_0[jD_0 + 1U], (&kernelContext_3)->inColor_0[jD_0 + 2U]);
        uint _S36 = 3U * pixel_1;

#line 202
        float3 c0_1 = float3((&kernelContext_3)->inColor_0[_S36], (&kernelContext_3)->inColor_0[_S36 + 1U], (&kernelContext_3)->inColor_0[_S36 + 2U]);

#line 202
        col_0 = max(clamp(col_0 + (col_0 - float3(0.25f)  * (cL_0 + cR_0 + cU_0 + cD_0)) * float3((sharpenAmt_0 * 1.5f)) , min(c0_1, min(min(cL_0, cR_0), min(cU_0, cD_0))) * float3(0.85000002384185791f) , max(c0_1, max(max(cL_0, cR_0), max(cU_0, cD_0))) * float3(1.1499999761581421f) ), float3(0.0f) );

#line 188
    }

#line 210
    float bloomIntensity_0 = (as_type<float>(((&kernelContext_3)->stylizeParams_0[int(24)])));

#line 210
    bool _S37;

#line 210
    float3 c_2;

#line 210
    int dy_0;

#line 210
    int dx_0;

#line 210
    float effW_0;

#line 210
    float edgeAlpha_1;
    if(bloomIntensity_0 > 0.0f)
    {
        float _S38 = (as_type<float>(((&kernelContext_3)->stylizeParams_0[int(25)])));
        float radius_0 = clamp((as_type<float>(((&kernelContext_3)->stylizeParams_0[int(26)]))), 0.5f, 16.0f);
        int r_0 = int(ceil(radius_0));
        float _S39 = max(radius_0 * 0.5f, 0.5f);
        float _S40 = 0.5f / (_S39 * _S39);
        float3 _S41 = float3(0.0f) ;

        int _S42 = - r_0;

#line 220
        dy_0 = _S42;

#line 220
        c_2 = _S41;

#line 220
        effW_0 = 0.0f;

#line 220
        for(;;)
        {

#line 220
            if(dy_0 <= r_0)
            {
            }
            else
            {

#line 220
                break;
            }
            int sy_2 = int(_S23) + dy_0;
            if(sy_2 < int(0))
            {

#line 223
                _S22 = true;

#line 223
            }
            else
            {

#line 223
                _S22 = sy_2 >= int(h_3);

#line 223
            }

#line 223
            float3 sum_1;

#line 223
            if(_S22)
            {

#line 223
                sum_1 = c_2;

#line 223
                edgeAlpha_1 = effW_0;
                dy_0 = dy_0 + int(1);

#line 224
                c_2 = sum_1;

#line 224
                effW_0 = edgeAlpha_1;

#line 220
                continue;
            }

#line 220
            dx_0 = _S42;

#line 220
            sum_1 = c_2;

#line 220
            edgeAlpha_1 = effW_0;

#line 225
            for(;;)
            {

#line 225
                if(dx_0 <= r_0)
                {
                }
                else
                {

#line 225
                    break;
                }
                int sx_2 = int(_S21) + dx_0;
                if(sx_2 < int(0))
                {

#line 228
                    _S37 = true;

#line 228
                }
                else
                {

#line 228
                    _S37 = sx_2 >= int(w_3);

#line 228
                }

#line 228
                if(_S37)
                {

#line 229
                    dx_0 = dx_0 + int(1);

#line 225
                    continue;
                }



                uint j_1 = 3U * (uint(sy_2) * w_3 + uint(sx_2));

                float wt_1 = exp(- float(dx_0 * dx_0 + dy_0 * dy_0) * _S40);

                float wsum_0 = edgeAlpha_1 + wt_1;

#line 234
                sum_1 = sum_1 + float3(wt_1)  * softKneeBright_0(float3((&kernelContext_3)->inColor_0[j_1], (&kernelContext_3)->inColor_0[j_1 + 1U], (&kernelContext_3)->inColor_0[j_1 + 2U]), _S38);

#line 234
                edgeAlpha_1 = wsum_0;

#line 225
                dx_0 = dx_0 + int(1);

#line 225
            }

#line 220
            dy_0 = dy_0 + int(1);

#line 220
            c_2 = sum_1;

#line 220
            effW_0 = edgeAlpha_1;

#line 220
        }

#line 237
        if(effW_0 > 0.0f)
        {

#line 237
            col_0 = col_0 + c_2 * float3((bloomIntensity_0 / effW_0)) ;

#line 237
        }

#line 211
    }

#line 241
    uint postFlags_0 = (&kernelContext_3)->stylizeParams_0[int(35)];
    uint id_0 = (&kernelContext_3)->materialIds_0[pixel_1];
    if((postFlags_0 & 1U) != 0U)
    {

#line 243
        _S22 = id_0 > 0U;

#line 243
    }
    else
    {

#line 243
        _S22 = false;

#line 243
    }

#line 243
    if(_S22)
    {

#line 243
        _S22 = id_0 <= ((&kernelContext_3)->stylizeParams_0)[int(21)];

#line 243
    }
    else
    {

#line 243
        _S22 = false;

#line 243
    }

#line 243
    if(_S22)
    {
        uint ho_0 = (id_0 - 1U) * 20U;
        if((&kernelContext_3)->stylizeHeaders_0[ho_0 + 8U] != 0U)
        {
            float opacity_0 = (as_type<float>(((&kernelContext_3)->stylizeHeaders_0[ho_0 + 4U])));
            float3 lineCol_0 = float3((as_type<float>(((&kernelContext_3)->stylizeHeaders_0[ho_0 + 9U]))), (as_type<float>(((&kernelContext_3)->stylizeHeaders_0[ho_0 + 10U]))), (as_type<float>(((&kernelContext_3)->stylizeHeaders_0[ho_0 + 11U]))));

#line 254
            float lineW_0 = (as_type<float>(((&kernelContext_3)->stylizeHeaders_0[ho_0 + 12U])));
            float _S43 = (as_type<float>(((&kernelContext_3)->stylizeHeaders_0[ho_0 + 13U])));
            float _S44 = (as_type<float>(((&kernelContext_3)->stylizeHeaders_0[ho_0 + 14U])));
            float sm_0 = (as_type<float>(((&kernelContext_3)->stylizeHeaders_0[ho_0 + 15U])));
            float distFade_0 = (as_type<float>(((&kernelContext_3)->stylizeHeaders_0[ho_0 + 16U])));
            uint maskSlot_0 = (&kernelContext_3)->stylizeHeaders_0[ho_0 + 17U];
            float myDepth_1 = (&kernelContext_3)->albedoDepth_0[4U * pixel_1 + 3U];

            if(distFade_0 > 0.0f)
            {

#line 262
                _S22 = myDepth_1 > 0.0f;

#line 262
            }
            else
            {

#line 262
                _S22 = false;

#line 262
            }

#line 262
            if(_S22)
            {

#line 262
                effW_0 = lineW_0 * clamp(distFade_0 / myDepth_1, 0.0f, 1.0f);

#line 262
            }
            else
            {

#line 262
                effW_0 = lineW_0;

#line 262
            }

            if(maskSlot_0 > 0U)
            {
                uint _S45 = 3U * pixel_1;
                uint _S46 = _S45 + 1U;

#line 267
                float3 _S47 = bilinearTex_0(maskSlot_0, (&kernelContext_3)->uvSdf_0[_S45] - floor((&kernelContext_3)->uvSdf_0[_S45]), (&kernelContext_3)->uvSdf_0[_S46] - floor((&kernelContext_3)->uvSdf_0[_S46]), &kernelContext_3);

#line 267
                effW_0 = effW_0 * clamp(_S47.x, 0.0f, 1.0f);

#line 264
            }

#line 270
            if(effW_0 > 9.9999997473787516e-05f)
            {
                float widthAlpha_0 = clamp(effW_0, 0.0f, 1.0f);
                float _S48 = max(effW_0, 1.0f);
                float maxD_0 = _S48 + sm_0;
                float _S49 = maxD_0 * maxD_0;
                int r_1 = int(ceil(maxD_0));
                uint _S50 = (&kernelContext_3)->objectIds_0[pixel_1];
                uint _S51 = 3U * pixel_1;

#line 278
                float3 _S52 = float3((&kernelContext_3)->normals_0[_S51], (&kernelContext_3)->normals_0[_S51 + 1U], (&kernelContext_3)->normals_0[_S51 + 2U]);

                bool _S53 = sm_0 > 0.0f;

#line 280
                if(_S53)
                {
                    float cov_0 = (&kernelContext_3)->coverage_0[pixel_1];
                    if(cov_0 > 0.0f)
                    {

#line 283
                        _S22 = cov_0 < 1.0f;

#line 283
                    }
                    else
                    {

#line 283
                        _S22 = false;

#line 283
                    }

#line 283
                    if(_S22)
                    {

#line 283
                        edgeAlpha_1 = clamp((1.0f - cov_0) * 2.0f, 0.0f, 1.0f);

#line 283
                    }
                    else
                    {

#line 283
                        edgeAlpha_1 = 0.0f;

#line 283
                    }

#line 280
                }
                else
                {

#line 280
                    edgeAlpha_1 = 0.0f;

#line 280
                }

#line 286
                int _S54 = - r_1;

#line 286
                dy_0 = _S54;

#line 286
                for(;;)
                {

#line 286
                    if(dy_0 <= r_1)
                    {

#line 286
                        _S22 = edgeAlpha_1 < 1.0f;

#line 286
                    }
                    else
                    {

#line 286
                        _S22 = false;

#line 286
                    }

#line 286
                    if(_S22)
                    {
                    }
                    else
                    {

#line 286
                        break;
                    }
                    int ny_0 = int(_S23) + dy_0;
                    if(ny_0 < int(0))
                    {

#line 289
                        _S37 = true;

#line 289
                    }
                    else
                    {

#line 289
                        _S37 = ny_0 >= int(h_3);

#line 289
                    }

#line 289
                    if(_S37)
                    {

#line 290
                        dy_0 = dy_0 + int(1);

#line 286
                        continue;
                    }

#line 286
                    float edgeAlpha_2 = edgeAlpha_1;

#line 286
                    dx_0 = _S54;

#line 291
                    for(;;)
                    {

#line 291
                        if(dx_0 <= r_1)
                        {
                        }
                        else
                        {

#line 291
                            edgeAlpha_0 = edgeAlpha_2;

#line 291
                            break;
                        }

#line 291
                        bool _S55;

                        if(dx_0 == int(0))
                        {

#line 293
                            _S55 = dy_0 == int(0);

#line 293
                        }
                        else
                        {

#line 293
                            _S55 = false;

#line 293
                        }

#line 293
                        if(_S55)
                        {

#line 294
                            dx_0 = dx_0 + int(1);

#line 291
                            continue;
                        }


                        float d2_0 = float(dx_0 * dx_0 + dy_0 * dy_0);
                        if(d2_0 > _S49)
                        {

#line 297
                            dx_0 = dx_0 + int(1);

#line 291
                            continue;
                        }

#line 298
                        int nx_0 = int(_S21) + dx_0;

#line 298
                        bool _S56;
                        if(nx_0 < int(0))
                        {

#line 299
                            _S56 = true;

#line 299
                        }
                        else
                        {

#line 299
                            _S56 = nx_0 >= int(w_3);

#line 299
                        }

#line 299
                        if(_S56)
                        {

#line 300
                            dx_0 = dx_0 + int(1);

#line 291
                            continue;
                        }

#line 301
                        float d_1 = sqrt(d2_0);
                        if(_S53)
                        {

#line 302
                            edgeAlpha_0 = clamp((maxD_0 - d_1) / sm_0, 0.0f, 1.0f);

#line 302
                        }
                        else
                        {

#line 302
                            if(d_1 <= _S48)
                            {

#line 302
                                effW_0 = 1.0f;

#line 302
                            }
                            else
                            {

#line 302
                                effW_0 = 0.0f;

#line 302
                            }

#line 302
                            edgeAlpha_0 = effW_0;

#line 302
                        }
                        if(edgeAlpha_0 <= 0.0f)
                        {

#line 304
                            dx_0 = dx_0 + int(1);

#line 291
                            continue;
                        }

#line 305
                        uint j_2 = uint(ny_0) * w_3 + uint(nx_0);

                        float nDepth_0 = (&kernelContext_3)->albedoDepth_0[4U * j_2 + 3U];
                        bool sameObj_0 = (&kernelContext_3)->objectIds_0[j_2] == _S50;
                        uint _S57 = 3U * j_2;

#line 309
                        float3 nN_0 = float3((&kernelContext_3)->normals_0[_S57], (&kernelContext_3)->normals_0[_S57 + 1U], (&kernelContext_3)->normals_0[_S57 + 2U]);

#line 309
                        float eSil_0;
                        if((&kernelContext_3)->materialIds_0[j_2] == 0U)
                        {

#line 310
                            eSil_0 = 1.0f;

#line 310
                        }
                        else
                        {

#line 310
                            eSil_0 = 0.0f;

#line 310
                        }
                        float rel_0 = (nDepth_0 - myDepth_1) / max(myDepth_1, 9.99999997475242708e-07f);

#line 311
                        float eDepth_0;

                        if(_S53)
                        {

#line 313
                            eDepth_0 = smoothstepRust_0(_S43, _S43 + max(_S43 * sm_0, 9.9999997473787516e-05f), rel_0);

#line 313
                        }
                        else
                        {

#line 314
                            if(rel_0 > _S43)
                            {

#line 314
                                effW_0 = 1.0f;

#line 314
                            }
                            else
                            {

#line 314
                                effW_0 = 0.0f;

#line 314
                            }

#line 314
                            eDepth_0 = effW_0;

#line 313
                        }

#line 313
                        float eCrease_0;


                        if(sameObj_0)
                        {
                            float ndot_0 = dot(_S52, nN_0);

                            if(_S53)
                            {

#line 320
                                effW_0 = smoothstepRust_0(_S44, _S44 - 0.15000000596046448f * sm_0, ndot_0);

#line 320
                            }
                            else
                            {

#line 321
                                if(ndot_0 < _S44)
                                {

#line 321
                                    effW_0 = 1.0f;

#line 321
                                }
                                else
                                {

#line 321
                                    effW_0 = 0.0f;

#line 321
                                }

#line 320
                            }

#line 320
                            eCrease_0 = effW_0;

#line 316
                        }
                        else
                        {

#line 316
                            eCrease_0 = 0.0f;

#line 316
                        }

#line 324
                        float _S58 = max(edgeAlpha_2, max(eSil_0, max(eDepth_0, eCrease_0)) * edgeAlpha_0);
                        if(_S58 >= 1.0f)
                        {

#line 325
                            edgeAlpha_0 = _S58;
                            break;
                        }

#line 326
                        edgeAlpha_2 = _S58;

#line 291
                        dx_0 = dx_0 + int(1);

#line 291
                    }

#line 291
                    edgeAlpha_1 = edgeAlpha_0;

#line 286
                    dy_0 = dy_0 + int(1);

#line 286
                }

#line 329
                float alpha_0 = clamp(opacity_0 * widthAlpha_0 * edgeAlpha_1, 0.0f, 1.0f);
                if(alpha_0 > 0.0f)
                {

#line 330
                    col_0 = mix(col_0, lineCol_0, float3(alpha_0) );

#line 330
                }

#line 270
            }

#line 246
        }

#line 243
    }

#line 336
    if((&kernelContext_3)->stylizeParams_0[int(23)] != 0U)
    {

        float sat_0 = (as_type<float>(((&kernelContext_3)->stylizeParams_0[int(17)])));

        float contrast_0 = (as_type<float>(((&kernelContext_3)->stylizeParams_0[int(28)])));
        float3 c_3 = col_0 * float3((as_type<float>(((&kernelContext_3)->stylizeParams_0[int(16)]))))  * float3((as_type<float>(((&kernelContext_3)->stylizeParams_0[int(18)]))), (as_type<float>(((&kernelContext_3)->stylizeParams_0[int(19)]))), (as_type<float>(((&kernelContext_3)->stylizeParams_0[int(20)]))));
        if((abs(contrast_0 - 1.0f)) > 9.9999997473787516e-06f)
        {

#line 343
            float3 _S59 = float3(0.18000000715255737f) ;

#line 343
            c_2 = _S59 * pow(max(c_3 / _S59, float3(0.0f) ), float3(contrast_0) );

#line 343
        }
        else
        {

#line 343
            c_2 = c_3;

#line 343
        }

#line 343
        float3 _S60 = float3(lum_0(c_2)) ;

#line 343
        col_0 = max(_S60 + (c_2 - _S60) * float3(sat_0) , float3(0.0f) );

#line 336
    }

#line 349
    float vig_0 = (as_type<float>(((&kernelContext_3)->stylizeParams_0[int(29)])));
    if(vig_0 > 0.0f)
    {
        float smooth_0 = clamp((as_type<float>(((&kernelContext_3)->stylizeParams_0[int(30)]))), 0.05000000074505806f, 1.0f);
        float nx_1 = (float(_S21) + 0.5f) / float(w_3) * 2.0f - 1.0f;
        float ny_1 = (float(_S23) + 0.5f) / float(h_3) * 2.0f - 1.0f;

        float _S61 = max(1.1499999761581421f - smooth_0, 0.0f);

#line 356
        col_0 = col_0 * float3(max(1.0f - vig_0 * smoothstepRust_0(_S61, _S61 + max(smooth_0, 0.10000000149011612f) * 0.89999997615814209f, sqrt(nx_1 * nx_1 + ny_1 * ny_1)), 0.0f)) ;

#line 350
    }

#line 362
    float grain_0 = (as_type<float>(((&kernelContext_3)->stylizeParams_0[int(31)])));
    if(grain_0 > 0.0f)
    {

        float _S62 = max(lum_0(col_0), 0.0f);
        float _S63 = 1.0f + _S62;

#line 367
        col_0 = max(col_0 + float3((grainNoise_0(pixel_1 + (postFlags_0 >> 8U) * 16645251U) * grain_0 * (0.25f + 0.75f * (4.0f * _S62 / (_S63 * _S63))))) , float3(0.0f) );

#line 363
    }

#line 372
    uint _S64 = 3U * pixel_1;

#line 372
    *((&kernelContext_3)->outBeauty_0+_S64) = col_0.x;
    *((&kernelContext_3)->outBeauty_0+(_S64 + 1U)) = col_0.y;
    *((&kernelContext_3)->outBeauty_0+(_S64 + 2U)) = col_0.z;
    return;
}

