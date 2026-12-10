#include <metal_stdlib>
#include <metal_math>
#include <metal_texture>
using namespace metal;

#line 245 "shaders/postprocess.slang"
struct KernelContext_0
{
    uint device* stylizeParams_0;
    float device* inColor_0;
    uint device* materialIds_0;
    uint device* stylizeHeaders_0;
    float device* albedoDepth_0;
    float device* uvSdf_0;
    uint device* stylizeTexInfo_0;
    float device* stylizeTexels_0;
    uint device* objectIds_0;
    float device* normals_0;
    float device* coverage_0;
    float device* outBeauty_0;
};


#line 52
float3 sampleColor_0(uint w_0, uint h_0, float x_0, float y_0, KernelContext_0 thread* kernelContext_0)
{
    uint _S1 = w_0 - 1U;

#line 54
    float cx_0 = clamp(x_0, 0.0f, float(_S1));
    uint _S2 = h_0 - 1U;

#line 55
    float cy_0 = clamp(y_0, 0.0f, float(_S2));
    uint x0_0 = uint(floor(cx_0));
    uint y0_0 = uint(floor(cy_0));
    uint _S3 = min(x0_0 + 1U, _S1);



    uint _S4 = y0_0 * w_0;

#line 62
    uint i00_0 = 3U * (_S4 + x0_0);
    uint i10_0 = 3U * (_S4 + _S3);
    uint _S5 = min(y0_0 + 1U, _S2) * w_0;

#line 64
    uint i01_0 = 3U * (_S5 + x0_0);
    uint i11_0 = 3U * (_S5 + _S3);

#line 70
    float3 _S6 = float3((cx_0 - float(x0_0))) ;

#line 70
    return mix(mix(float3(kernelContext_0->inColor_0[i00_0], kernelContext_0->inColor_0[i00_0 + 1U], kernelContext_0->inColor_0[i00_0 + 2U]), float3(kernelContext_0->inColor_0[i10_0], kernelContext_0->inColor_0[i10_0 + 1U], kernelContext_0->inColor_0[i10_0 + 2U]), _S6), mix(float3(kernelContext_0->inColor_0[i01_0], kernelContext_0->inColor_0[i01_0 + 1U], kernelContext_0->inColor_0[i01_0 + 2U]), float3(kernelContext_0->inColor_0[i11_0], kernelContext_0->inColor_0[i11_0 + 1U], kernelContext_0->inColor_0[i11_0 + 2U]), _S6), float3((cy_0 - float(y0_0))) );
}


#line 19
float lum_0(float3 c_0)
{

#line 19
    return dot(c_0, float3(0.2125999927520752f, 0.71520000696182251f, 0.072200000286102295f));
}


#line 73
float3 softKneeBright_0(float3 c_1, float threshold_0)
{
    float _S7 = max(lum_0(c_1), 0.0f);
    float _S8 = max(threshold_0 * 0.5f, 9.9999997473787516e-05f);
    float _S9 = _S7 - threshold_0;

#line 77
    float soft_0 = clamp(_S9 + _S8, 0.0f, 2.0f * _S8);


    return c_1 * float3(max(max(soft_0 * soft_0 / (4.0f * _S8), _S9) / max(_S7, 9.9999997473787516e-06f), 0.0f)) ;
}


#line 27
float3 bilinearTex_0(uint texSlot_0, float u_0, float v_0, KernelContext_0 thread* kernelContext_1)
{
    uint ti_0 = (texSlot_0 - 1U) * 3U;
    uint off_0 = kernelContext_1->stylizeTexInfo_0[ti_0];
    uint w_1 = kernelContext_1->stylizeTexInfo_0[ti_0 + 1U];
    uint h_1 = kernelContext_1->stylizeTexInfo_0[ti_0 + 2U];
    uint _S10 = w_1 - 1U;

#line 33
    float x_1 = clamp(u_0 * float(w_1) - 0.5f, 0.0f, float(_S10));
    uint _S11 = h_1 - 1U;

#line 34
    float y_1 = clamp(v_0 * float(h_1) - 0.5f, 0.0f, float(_S11));
    uint x0_1 = uint(x_1);
    uint y0_1 = uint(y_1);
    uint _S12 = min(x0_1 + 1U, _S10);



    uint _S13 = off_0 + y0_1 * w_1;

#line 41
    uint o00_0 = 3U * (_S13 + x0_1);
    uint o10_0 = 3U * (_S13 + _S12);
    uint _S14 = off_0 + min(y0_1 + 1U, _S11) * w_1;

#line 43
    uint o01_0 = 3U * (_S14 + x0_1);
    uint o11_0 = 3U * (_S14 + _S12);

#line 49
    float3 _S15 = float3((x_1 - float(x0_1))) ;

#line 49
    return mix(mix(float3(kernelContext_1->stylizeTexels_0[o00_0], kernelContext_1->stylizeTexels_0[o00_0 + 1U], kernelContext_1->stylizeTexels_0[o00_0 + 2U]), float3(kernelContext_1->stylizeTexels_0[o10_0], kernelContext_1->stylizeTexels_0[o10_0 + 1U], kernelContext_1->stylizeTexels_0[o10_0 + 2U]), _S15), mix(float3(kernelContext_1->stylizeTexels_0[o01_0], kernelContext_1->stylizeTexels_0[o01_0 + 1U], kernelContext_1->stylizeTexels_0[o01_0 + 2U]), float3(kernelContext_1->stylizeTexels_0[o11_0], kernelContext_1->stylizeTexels_0[o11_0 + 1U], kernelContext_1->stylizeTexels_0[o11_0 + 2U]), _S15), float3((y_1 - float(y0_1))) );
}


#line 21
float smoothstepRust_0(float e0_0, float e1_0, float x_2)
{
    float t_0 = clamp((x_2 - e0_0) / (e1_0 - e0_0), 0.0f, 1.0f);
    return t_0 * t_0 * (3.0f - 2.0f * t_0);
}


#line 85
[[kernel]] void postprocess(uint3 tid_0 [[thread_position_in_grid]], uint device* stylizeParams_1 [[buffer(0)]], float device* inColor_1 [[buffer(1)]], uint device* materialIds_1 [[buffer(5)]], uint device* stylizeHeaders_1 [[buffer(6)]], float device* albedoDepth_1 [[buffer(3)]], float device* uvSdf_1 [[buffer(8)]], uint device* stylizeTexInfo_1 [[buffer(10)]], float device* stylizeTexels_1 [[buffer(11)]], uint device* objectIds_1 [[buffer(4)]], float device* normals_1 [[buffer(2)]], float device* coverage_1 [[buffer(9)]], float device* outBeauty_1 [[buffer(7)]])
{

#line 85
    float edgeAlpha_0;

#line 85
    thread KernelContext_0 kernelContext_2;

#line 85
    (&kernelContext_2)->stylizeParams_0 = stylizeParams_1;

#line 85
    (&kernelContext_2)->inColor_0 = inColor_1;

#line 85
    (&kernelContext_2)->materialIds_0 = materialIds_1;

#line 85
    (&kernelContext_2)->stylizeHeaders_0 = stylizeHeaders_1;

#line 85
    (&kernelContext_2)->albedoDepth_0 = albedoDepth_1;

#line 85
    (&kernelContext_2)->uvSdf_0 = uvSdf_1;

#line 85
    (&kernelContext_2)->stylizeTexInfo_0 = stylizeTexInfo_1;

#line 85
    (&kernelContext_2)->stylizeTexels_0 = stylizeTexels_1;

#line 85
    (&kernelContext_2)->objectIds_0 = objectIds_1;

#line 85
    (&kernelContext_2)->normals_0 = normals_1;

#line 85
    (&kernelContext_2)->coverage_0 = coverage_1;

#line 85
    (&kernelContext_2)->outBeauty_0 = outBeauty_1;

    uint w_2 = stylizeParams_1[int(0)];
    uint h_2 = stylizeParams_1[int(1)];
    uint _S16 = tid_0.x;

#line 89
    bool _S17;

#line 89
    if(_S16 >= w_2)
    {

#line 89
        _S17 = true;

#line 89
    }
    else
    {

#line 89
        _S17 = (tid_0.y) >= h_2;

#line 89
    }

#line 89
    if(_S17)
    {

#line 90
        return;
    }

#line 91
    uint _S18 = tid_0.y;

#line 91
    uint pixel_0 = _S18 * w_2 + _S16;
    float ca_0 = (as_type<float>(((&kernelContext_2)->stylizeParams_0[int(27)])));

#line 92
    float3 col_0;

    if(ca_0 > 0.0f)
    {
        float _S19 = float(_S16);
        float _S20 = float(_S18);
        float sx_0 = ((_S19 + 0.5f) / float(w_2) * 2.0f - 1.0f) * ca_0;
        float sy_0 = ((_S20 + 0.5f) / float(h_2) * 2.0f - 1.0f) * ca_0;

#line 99
        float3 _S21 = sampleColor_0(w_2, h_2, _S19 + sx_0, _S20 + sy_0, &kernelContext_2);
        float cr_0 = _S21.x;
        float cg_0 = (&kernelContext_2)->inColor_0[3U * pixel_0 + 1U];

#line 101
        float3 _S22 = sampleColor_0(w_2, h_2, _S19 - sx_0, _S20 - sy_0, &kernelContext_2);

#line 101
        col_0 = float3(cr_0, cg_0, _S22.z);

#line 94
    }
    else
    {

#line 107
        uint _S23 = 3U * pixel_0;

#line 107
        col_0 = float3((&kernelContext_2)->inColor_0[_S23], (&kernelContext_2)->inColor_0[_S23 + 1U], (&kernelContext_2)->inColor_0[_S23 + 2U]);

#line 94
    }

#line 110
    float bloomIntensity_0 = (as_type<float>(((&kernelContext_2)->stylizeParams_0[int(24)])));

#line 110
    bool _S24;

#line 110
    int dy_0;

#line 110
    int dx_0;

#line 110
    float effW_0;

#line 110
    float edgeAlpha_1;
    if(bloomIntensity_0 > 0.0f)
    {
        float _S25 = (as_type<float>(((&kernelContext_2)->stylizeParams_0[int(25)])));
        float radius_0 = clamp((as_type<float>(((&kernelContext_2)->stylizeParams_0[int(26)]))), 0.5f, 16.0f);
        int r_0 = int(ceil(radius_0));
        float _S26 = max(radius_0 * 0.5f, 0.5f);
        float _S27 = 0.5f / (_S26 * _S26);
        float3 _S28 = float3(0.0f) ;

        int _S29 = - r_0;

#line 120
        dy_0 = _S29;

#line 120
        float3 sum_0 = _S28;

#line 120
        effW_0 = 0.0f;

#line 120
        for(;;)
        {

#line 120
            if(dy_0 <= r_0)
            {
            }
            else
            {

#line 120
                break;
            }
            int sy_1 = int(_S18) + dy_0;
            if(sy_1 < int(0))
            {

#line 123
                _S17 = true;

#line 123
            }
            else
            {

#line 123
                _S17 = sy_1 >= int(h_2);

#line 123
            }

#line 123
            float3 sum_1;

#line 123
            if(_S17)
            {

#line 123
                sum_1 = sum_0;

#line 123
                edgeAlpha_1 = effW_0;
                dy_0 = dy_0 + int(1);

#line 124
                sum_0 = sum_1;

#line 124
                effW_0 = edgeAlpha_1;

#line 120
                continue;
            }

#line 120
            dx_0 = _S29;

#line 120
            sum_1 = sum_0;

#line 120
            edgeAlpha_1 = effW_0;

#line 125
            for(;;)
            {

#line 125
                if(dx_0 <= r_0)
                {
                }
                else
                {

#line 125
                    break;
                }
                int sx_1 = int(_S16) + dx_0;
                if(sx_1 < int(0))
                {

#line 128
                    _S24 = true;

#line 128
                }
                else
                {

#line 128
                    _S24 = sx_1 >= int(w_2);

#line 128
                }

#line 128
                if(_S24)
                {

#line 129
                    dx_0 = dx_0 + int(1);

#line 125
                    continue;
                }



                uint j_0 = 3U * (uint(sy_1) * w_2 + uint(sx_1));

                float wt_0 = exp(- float(dx_0 * dx_0 + dy_0 * dy_0) * _S27);

                float wsum_0 = edgeAlpha_1 + wt_0;

#line 134
                sum_1 = sum_1 + float3(wt_0)  * softKneeBright_0(float3((&kernelContext_2)->inColor_0[j_0], (&kernelContext_2)->inColor_0[j_0 + 1U], (&kernelContext_2)->inColor_0[j_0 + 2U]), _S25);

#line 134
                edgeAlpha_1 = wsum_0;

#line 125
                dx_0 = dx_0 + int(1);

#line 125
            }

#line 120
            dy_0 = dy_0 + int(1);

#line 120
            sum_0 = sum_1;

#line 120
            effW_0 = edgeAlpha_1;

#line 120
        }

#line 137
        if(effW_0 > 0.0f)
        {

#line 137
            col_0 = col_0 + sum_0 * float3((bloomIntensity_0 / effW_0)) ;

#line 137
        }

#line 111
    }

#line 141
    uint id_0 = (&kernelContext_2)->materialIds_0[pixel_0];
    if(id_0 > 0U)
    {

#line 142
        _S17 = id_0 <= ((&kernelContext_2)->stylizeParams_0)[int(21)];

#line 142
    }
    else
    {

#line 142
        _S17 = false;

#line 142
    }

#line 142
    if(_S17)
    {
        uint ho_0 = (id_0 - 1U) * 20U;
        if((&kernelContext_2)->stylizeHeaders_0[ho_0 + 8U] != 0U)
        {
            float opacity_0 = (as_type<float>(((&kernelContext_2)->stylizeHeaders_0[ho_0 + 4U])));
            float3 lineCol_0 = float3((as_type<float>(((&kernelContext_2)->stylizeHeaders_0[ho_0 + 9U]))), (as_type<float>(((&kernelContext_2)->stylizeHeaders_0[ho_0 + 10U]))), (as_type<float>(((&kernelContext_2)->stylizeHeaders_0[ho_0 + 11U]))));

#line 153
            float lineW_0 = (as_type<float>(((&kernelContext_2)->stylizeHeaders_0[ho_0 + 12U])));
            float _S30 = (as_type<float>(((&kernelContext_2)->stylizeHeaders_0[ho_0 + 13U])));
            float _S31 = (as_type<float>(((&kernelContext_2)->stylizeHeaders_0[ho_0 + 14U])));
            float sm_0 = (as_type<float>(((&kernelContext_2)->stylizeHeaders_0[ho_0 + 15U])));
            float distFade_0 = (as_type<float>(((&kernelContext_2)->stylizeHeaders_0[ho_0 + 16U])));
            uint maskSlot_0 = (&kernelContext_2)->stylizeHeaders_0[ho_0 + 17U];
            float myDepth_0 = (&kernelContext_2)->albedoDepth_0[4U * pixel_0 + 3U];

            if(distFade_0 > 0.0f)
            {

#line 161
                _S17 = myDepth_0 > 0.0f;

#line 161
            }
            else
            {

#line 161
                _S17 = false;

#line 161
            }

#line 161
            if(_S17)
            {

#line 161
                effW_0 = lineW_0 * clamp(distFade_0 / myDepth_0, 0.0f, 1.0f);

#line 161
            }
            else
            {

#line 161
                effW_0 = lineW_0;

#line 161
            }

            if(maskSlot_0 > 0U)
            {
                uint _S32 = 3U * pixel_0;
                uint _S33 = _S32 + 1U;

#line 166
                float3 _S34 = bilinearTex_0(maskSlot_0, (&kernelContext_2)->uvSdf_0[_S32] - floor((&kernelContext_2)->uvSdf_0[_S32]), (&kernelContext_2)->uvSdf_0[_S33] - floor((&kernelContext_2)->uvSdf_0[_S33]), &kernelContext_2);

#line 166
                effW_0 = effW_0 * clamp(_S34.x, 0.0f, 1.0f);

#line 163
            }

#line 169
            if(effW_0 > 9.9999997473787516e-05f)
            {
                float widthAlpha_0 = clamp(effW_0, 0.0f, 1.0f);
                float _S35 = max(effW_0, 1.0f);
                float maxD_0 = _S35 + sm_0;
                float _S36 = maxD_0 * maxD_0;
                int r_1 = int(ceil(maxD_0));
                uint _S37 = (&kernelContext_2)->objectIds_0[pixel_0];
                uint _S38 = 3U * pixel_0;

#line 177
                float3 _S39 = float3((&kernelContext_2)->normals_0[_S38], (&kernelContext_2)->normals_0[_S38 + 1U], (&kernelContext_2)->normals_0[_S38 + 2U]);

                bool _S40 = sm_0 > 0.0f;

#line 179
                if(_S40)
                {
                    float cov_0 = (&kernelContext_2)->coverage_0[pixel_0];
                    if(cov_0 > 0.0f)
                    {

#line 182
                        _S17 = cov_0 < 1.0f;

#line 182
                    }
                    else
                    {

#line 182
                        _S17 = false;

#line 182
                    }

#line 182
                    if(_S17)
                    {

#line 182
                        edgeAlpha_1 = clamp((1.0f - cov_0) * 2.0f, 0.0f, 1.0f);

#line 182
                    }
                    else
                    {

#line 182
                        edgeAlpha_1 = 0.0f;

#line 182
                    }

#line 179
                }
                else
                {

#line 179
                    edgeAlpha_1 = 0.0f;

#line 179
                }

#line 185
                int _S41 = - r_1;

#line 185
                dy_0 = _S41;

#line 185
                for(;;)
                {

#line 185
                    if(dy_0 <= r_1)
                    {

#line 185
                        _S17 = edgeAlpha_1 < 1.0f;

#line 185
                    }
                    else
                    {

#line 185
                        _S17 = false;

#line 185
                    }

#line 185
                    if(_S17)
                    {
                    }
                    else
                    {

#line 185
                        break;
                    }
                    int ny_0 = int(_S18) + dy_0;
                    if(ny_0 < int(0))
                    {

#line 188
                        _S24 = true;

#line 188
                    }
                    else
                    {

#line 188
                        _S24 = ny_0 >= int(h_2);

#line 188
                    }

#line 188
                    if(_S24)
                    {

#line 189
                        dy_0 = dy_0 + int(1);

#line 185
                        continue;
                    }

#line 185
                    float edgeAlpha_2 = edgeAlpha_1;

#line 185
                    dx_0 = _S41;

#line 190
                    for(;;)
                    {

#line 190
                        if(dx_0 <= r_1)
                        {
                        }
                        else
                        {

#line 190
                            edgeAlpha_0 = edgeAlpha_2;

#line 190
                            break;
                        }

#line 190
                        bool _S42;

                        if(dx_0 == int(0))
                        {

#line 192
                            _S42 = dy_0 == int(0);

#line 192
                        }
                        else
                        {

#line 192
                            _S42 = false;

#line 192
                        }

#line 192
                        if(_S42)
                        {

#line 193
                            dx_0 = dx_0 + int(1);

#line 190
                            continue;
                        }


                        float d2_0 = float(dx_0 * dx_0 + dy_0 * dy_0);
                        if(d2_0 > _S36)
                        {

#line 196
                            dx_0 = dx_0 + int(1);

#line 190
                            continue;
                        }

#line 197
                        int nx_0 = int(_S16) + dx_0;

#line 197
                        bool _S43;
                        if(nx_0 < int(0))
                        {

#line 198
                            _S43 = true;

#line 198
                        }
                        else
                        {

#line 198
                            _S43 = nx_0 >= int(w_2);

#line 198
                        }

#line 198
                        if(_S43)
                        {

#line 199
                            dx_0 = dx_0 + int(1);

#line 190
                            continue;
                        }

#line 200
                        float d_0 = sqrt(d2_0);
                        if(_S40)
                        {

#line 201
                            edgeAlpha_0 = clamp((maxD_0 - d_0) / sm_0, 0.0f, 1.0f);

#line 201
                        }
                        else
                        {

#line 201
                            if(d_0 <= _S35)
                            {

#line 201
                                effW_0 = 1.0f;

#line 201
                            }
                            else
                            {

#line 201
                                effW_0 = 0.0f;

#line 201
                            }

#line 201
                            edgeAlpha_0 = effW_0;

#line 201
                        }
                        if(edgeAlpha_0 <= 0.0f)
                        {

#line 203
                            dx_0 = dx_0 + int(1);

#line 190
                            continue;
                        }

#line 204
                        uint j_1 = uint(ny_0) * w_2 + uint(nx_0);

                        float nDepth_0 = (&kernelContext_2)->albedoDepth_0[4U * j_1 + 3U];
                        bool sameObj_0 = (&kernelContext_2)->objectIds_0[j_1] == _S37;
                        uint _S44 = 3U * j_1;

#line 208
                        float3 nN_0 = float3((&kernelContext_2)->normals_0[_S44], (&kernelContext_2)->normals_0[_S44 + 1U], (&kernelContext_2)->normals_0[_S44 + 2U]);

#line 208
                        float eSil_0;
                        if((&kernelContext_2)->materialIds_0[j_1] == 0U)
                        {

#line 209
                            eSil_0 = 1.0f;

#line 209
                        }
                        else
                        {

#line 209
                            eSil_0 = 0.0f;

#line 209
                        }
                        float rel_0 = (nDepth_0 - myDepth_0) / max(myDepth_0, 9.99999997475242708e-07f);

#line 210
                        float eDepth_0;

                        if(_S40)
                        {

#line 212
                            eDepth_0 = smoothstepRust_0(_S30, _S30 + max(_S30 * sm_0, 9.9999997473787516e-05f), rel_0);

#line 212
                        }
                        else
                        {

#line 213
                            if(rel_0 > _S30)
                            {

#line 213
                                effW_0 = 1.0f;

#line 213
                            }
                            else
                            {

#line 213
                                effW_0 = 0.0f;

#line 213
                            }

#line 213
                            eDepth_0 = effW_0;

#line 212
                        }

#line 212
                        float eCrease_0;


                        if(sameObj_0)
                        {
                            float ndot_0 = dot(_S39, nN_0);

                            if(_S40)
                            {

#line 219
                                effW_0 = smoothstepRust_0(_S31, _S31 - 0.15000000596046448f * sm_0, ndot_0);

#line 219
                            }
                            else
                            {

#line 220
                                if(ndot_0 < _S31)
                                {

#line 220
                                    effW_0 = 1.0f;

#line 220
                                }
                                else
                                {

#line 220
                                    effW_0 = 0.0f;

#line 220
                                }

#line 219
                            }

#line 219
                            eCrease_0 = effW_0;

#line 215
                        }
                        else
                        {

#line 215
                            eCrease_0 = 0.0f;

#line 215
                        }

#line 223
                        float _S45 = max(edgeAlpha_2, max(eSil_0, max(eDepth_0, eCrease_0)) * edgeAlpha_0);
                        if(_S45 >= 1.0f)
                        {

#line 224
                            edgeAlpha_0 = _S45;
                            break;
                        }

#line 225
                        edgeAlpha_2 = _S45;

#line 190
                        dx_0 = dx_0 + int(1);

#line 190
                    }

#line 190
                    edgeAlpha_1 = edgeAlpha_0;

#line 185
                    dy_0 = dy_0 + int(1);

#line 185
                }

#line 228
                float alpha_0 = clamp(opacity_0 * widthAlpha_0 * edgeAlpha_1, 0.0f, 1.0f);
                if(alpha_0 > 0.0f)
                {

#line 229
                    col_0 = mix(col_0, lineCol_0, float3(alpha_0) );

#line 229
                }

#line 169
            }

#line 145
        }

#line 142
    }

#line 235
    if((&kernelContext_2)->stylizeParams_0[int(23)] != 0U)
    {



        float3 c_2 = col_0 * float3((as_type<float>(((&kernelContext_2)->stylizeParams_0[int(16)]))))  * float3((as_type<float>(((&kernelContext_2)->stylizeParams_0[int(18)]))), (as_type<float>(((&kernelContext_2)->stylizeParams_0[int(19)]))), (as_type<float>(((&kernelContext_2)->stylizeParams_0[int(20)]))));

#line 240
        float3 _S46 = float3(lum_0(c_2)) ;

#line 240
        col_0 = max(_S46 + (c_2 - _S46) * float3((as_type<float>(((&kernelContext_2)->stylizeParams_0[int(17)])))) , float3(0.0f) );

#line 235
    }

#line 245
    uint _S47 = 3U * pixel_0;

#line 245
    *((&kernelContext_2)->outBeauty_0+_S47) = col_0.x;
    *((&kernelContext_2)->outBeauty_0+(_S47 + 1U)) = col_0.y;
    *((&kernelContext_2)->outBeauty_0+(_S47 + 2U)) = col_0.z;
    return;
}

