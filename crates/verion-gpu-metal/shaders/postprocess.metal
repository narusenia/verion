#include <metal_stdlib>
#include <metal_math>
#include <metal_texture>
using namespace metal;

#line 168 "shaders/postprocess.slang"
struct KernelContext_0
{
    uint device* stylizeParams_0;
    float device* inColor_0;
    uint device* materialIds_0;
    uint device* stylizeHeaders_0;
    float device* albedoDepth_0;
    uint device* objectIds_0;
    float device* normals_0;
    float device* outBeauty_0;
};


#line 17
float3 sampleColor_0(uint w_0, uint h_0, float x_0, float y_0, KernelContext_0 thread* kernelContext_0)
{
    uint _S1 = w_0 - 1U;

#line 19
    float cx_0 = clamp(x_0, 0.0f, float(_S1));
    uint _S2 = h_0 - 1U;

#line 20
    float cy_0 = clamp(y_0, 0.0f, float(_S2));
    uint x0_0 = uint(floor(cx_0));
    uint y0_0 = uint(floor(cy_0));
    uint _S3 = min(x0_0 + 1U, _S1);



    uint _S4 = y0_0 * w_0;

#line 27
    uint i00_0 = 3U * (_S4 + x0_0);
    uint i10_0 = 3U * (_S4 + _S3);
    uint _S5 = min(y0_0 + 1U, _S2) * w_0;

#line 29
    uint i01_0 = 3U * (_S5 + x0_0);
    uint i11_0 = 3U * (_S5 + _S3);

#line 35
    float3 _S6 = float3((cx_0 - float(x0_0))) ;

#line 35
    return mix(mix(float3(kernelContext_0->inColor_0[i00_0], kernelContext_0->inColor_0[i00_0 + 1U], kernelContext_0->inColor_0[i00_0 + 2U]), float3(kernelContext_0->inColor_0[i10_0], kernelContext_0->inColor_0[i10_0 + 1U], kernelContext_0->inColor_0[i10_0 + 2U]), _S6), mix(float3(kernelContext_0->inColor_0[i01_0], kernelContext_0->inColor_0[i01_0 + 1U], kernelContext_0->inColor_0[i01_0 + 2U]), float3(kernelContext_0->inColor_0[i11_0], kernelContext_0->inColor_0[i11_0 + 1U], kernelContext_0->inColor_0[i11_0 + 2U]), _S6), float3((cy_0 - float(y0_0))) );
}


#line 15
float lum_0(float3 c_0)
{

#line 15
    return dot(c_0, float3(0.2125999927520752f, 0.71520000696182251f, 0.072200000286102295f));
}


#line 38
float3 softKneeBright_0(float3 c_1, float threshold_0)
{
    float _S7 = max(lum_0(c_1), 0.0f);
    float _S8 = max(threshold_0 * 0.5f, 9.9999997473787516e-05f);
    float _S9 = _S7 - threshold_0;

#line 42
    float soft_0 = clamp(_S9 + _S8, 0.0f, 2.0f * _S8);


    return c_1 * float3(max(max(soft_0 * soft_0 / (4.0f * _S8), _S9) / max(_S7, 9.9999997473787516e-06f), 0.0f)) ;
}



[[kernel]] void postprocess(uint3 tid_0 [[thread_position_in_grid]], uint device* stylizeParams_1 [[buffer(0)]], float device* inColor_1 [[buffer(1)]], uint device* materialIds_1 [[buffer(5)]], uint device* stylizeHeaders_1 [[buffer(6)]], float device* albedoDepth_1 [[buffer(3)]], uint device* objectIds_1 [[buffer(4)]], float device* normals_1 [[buffer(2)]], float device* outBeauty_1 [[buffer(7)]])
{

#line 50
    bool edge_0;

#line 50
    thread KernelContext_0 kernelContext_1;

#line 50
    (&kernelContext_1)->stylizeParams_0 = stylizeParams_1;

#line 50
    (&kernelContext_1)->inColor_0 = inColor_1;

#line 50
    (&kernelContext_1)->materialIds_0 = materialIds_1;

#line 50
    (&kernelContext_1)->stylizeHeaders_0 = stylizeHeaders_1;

#line 50
    (&kernelContext_1)->albedoDepth_0 = albedoDepth_1;

#line 50
    (&kernelContext_1)->objectIds_0 = objectIds_1;

#line 50
    (&kernelContext_1)->normals_0 = normals_1;

#line 50
    (&kernelContext_1)->outBeauty_0 = outBeauty_1;

    uint w_1 = stylizeParams_1[int(0)];
    uint h_1 = stylizeParams_1[int(1)];
    uint _S10 = tid_0.x;

#line 54
    bool edge_1;

#line 54
    if(_S10 >= w_1)
    {

#line 54
        edge_1 = true;

#line 54
    }
    else
    {

#line 54
        edge_1 = (tid_0.y) >= h_1;

#line 54
    }

#line 54
    if(edge_1)
    {

#line 55
        return;
    }

#line 56
    uint _S11 = tid_0.y;

#line 56
    uint pixel_0 = _S11 * w_1 + _S10;
    float ca_0 = (as_type<float>(((&kernelContext_1)->stylizeParams_0[int(27)])));

#line 57
    float3 col_0;

    if(ca_0 > 0.0f)
    {
        float _S12 = float(_S10);
        float _S13 = float(_S11);
        float sx_0 = ((_S12 + 0.5f) / float(w_1) * 2.0f - 1.0f) * ca_0;
        float sy_0 = ((_S13 + 0.5f) / float(h_1) * 2.0f - 1.0f) * ca_0;

#line 64
        float3 _S14 = sampleColor_0(w_1, h_1, _S12 + sx_0, _S13 + sy_0, &kernelContext_1);
        float cr_0 = _S14.x;
        float cg_0 = (&kernelContext_1)->inColor_0[3U * pixel_0 + 1U];

#line 66
        float3 _S15 = sampleColor_0(w_1, h_1, _S12 - sx_0, _S13 - sy_0, &kernelContext_1);

#line 66
        col_0 = float3(cr_0, cg_0, _S15.z);

#line 59
    }
    else
    {

#line 72
        uint _S16 = 3U * pixel_0;

#line 72
        col_0 = float3((&kernelContext_1)->inColor_0[_S16], (&kernelContext_1)->inColor_0[_S16 + 1U], (&kernelContext_1)->inColor_0[_S16 + 2U]);

#line 59
    }

#line 75
    float bloomIntensity_0 = (as_type<float>(((&kernelContext_1)->stylizeParams_0[int(24)])));

#line 75
    bool _S17;

#line 75
    int dy_0;

#line 75
    int dx_0;
    if(bloomIntensity_0 > 0.0f)
    {
        float _S18 = (as_type<float>(((&kernelContext_1)->stylizeParams_0[int(25)])));
        float radius_0 = clamp((as_type<float>(((&kernelContext_1)->stylizeParams_0[int(26)]))), 0.5f, 16.0f);
        int r_0 = int(ceil(radius_0));
        float _S19 = max(radius_0 * 0.5f, 0.5f);
        float _S20 = 0.5f / (_S19 * _S19);
        float3 _S21 = float3(0.0f) ;

        int _S22 = - r_0;

#line 85
        dy_0 = _S22;

#line 85
        float3 sum_0 = _S21;

#line 85
        float wsum_0 = 0.0f;

#line 85
        for(;;)
        {

#line 85
            if(dy_0 <= r_0)
            {
            }
            else
            {

#line 85
                break;
            }
            int sy_1 = int(_S11) + dy_0;
            if(sy_1 < int(0))
            {

#line 88
                edge_1 = true;

#line 88
            }
            else
            {

#line 88
                edge_1 = sy_1 >= int(h_1);

#line 88
            }

#line 88
            float3 sum_1;

#line 88
            float wsum_1;

#line 88
            if(edge_1)
            {

#line 88
                sum_1 = sum_0;

#line 88
                wsum_1 = wsum_0;
                dy_0 = dy_0 + int(1);

#line 89
                sum_0 = sum_1;

#line 89
                wsum_0 = wsum_1;

#line 85
                continue;
            }

#line 85
            dx_0 = _S22;

#line 85
            sum_1 = sum_0;

#line 85
            wsum_1 = wsum_0;

#line 90
            for(;;)
            {

#line 90
                if(dx_0 <= r_0)
                {
                }
                else
                {

#line 90
                    break;
                }
                int sx_1 = int(_S10) + dx_0;
                if(sx_1 < int(0))
                {

#line 93
                    _S17 = true;

#line 93
                }
                else
                {

#line 93
                    _S17 = sx_1 >= int(w_1);

#line 93
                }

#line 93
                if(_S17)
                {

#line 94
                    dx_0 = dx_0 + int(1);

#line 90
                    continue;
                }



                uint j_0 = 3U * (uint(sy_1) * w_1 + uint(sx_1));

                float wt_0 = exp(- float(dx_0 * dx_0 + dy_0 * dy_0) * _S20);

                float wsum_2 = wsum_1 + wt_0;

#line 99
                sum_1 = sum_1 + float3(wt_0)  * softKneeBright_0(float3((&kernelContext_1)->inColor_0[j_0], (&kernelContext_1)->inColor_0[j_0 + 1U], (&kernelContext_1)->inColor_0[j_0 + 2U]), _S18);

#line 99
                wsum_1 = wsum_2;

#line 90
                dx_0 = dx_0 + int(1);

#line 90
            }

#line 85
            dy_0 = dy_0 + int(1);

#line 85
            sum_0 = sum_1;

#line 85
            wsum_0 = wsum_1;

#line 85
        }

#line 102
        if(wsum_0 > 0.0f)
        {

#line 102
            col_0 = col_0 + sum_0 * float3((bloomIntensity_0 / wsum_0)) ;

#line 102
        }

#line 76
    }

#line 106
    uint id_0 = (&kernelContext_1)->materialIds_0[pixel_0];
    if(id_0 > 0U)
    {

#line 107
        edge_1 = id_0 <= ((&kernelContext_1)->stylizeParams_0)[int(21)];

#line 107
    }
    else
    {

#line 107
        edge_1 = false;

#line 107
    }

#line 107
    if(edge_1)
    {
        uint ho_0 = (id_0 - 1U) * 16U;
        if((&kernelContext_1)->stylizeHeaders_0[ho_0 + 8U] != 0U)
        {
            float opacity_0 = (as_type<float>(((&kernelContext_1)->stylizeHeaders_0[ho_0 + 4U])));
            float3 lineCol_0 = float3((as_type<float>(((&kernelContext_1)->stylizeHeaders_0[ho_0 + 9U]))), (as_type<float>(((&kernelContext_1)->stylizeHeaders_0[ho_0 + 10U]))), (as_type<float>(((&kernelContext_1)->stylizeHeaders_0[ho_0 + 11U]))));

#line 118
            float lineW_0 = (as_type<float>(((&kernelContext_1)->stylizeHeaders_0[ho_0 + 12U])));
            float _S23 = (as_type<float>(((&kernelContext_1)->stylizeHeaders_0[ho_0 + 13U])));
            float _S24 = (as_type<float>(((&kernelContext_1)->stylizeHeaders_0[ho_0 + 14U])));
            int r_1 = int(ceil(lineW_0));
            float _S25 = lineW_0 * lineW_0;
            float _S26 = (&kernelContext_1)->albedoDepth_0[4U * pixel_0 + 3U];
            uint _S27 = (&kernelContext_1)->objectIds_0[pixel_0];
            uint _S28 = 3U * pixel_0;

#line 125
            float3 _S29 = float3((&kernelContext_1)->normals_0[_S28], (&kernelContext_1)->normals_0[_S28 + 1U], (&kernelContext_1)->normals_0[_S28 + 2U]);

            int _S30 = - r_1;

#line 127
            edge_1 = false;

#line 127
            dy_0 = _S30;

#line 127
            for(;;)
            {

#line 127
                if(dy_0 <= r_1)
                {

#line 127
                    _S17 = !edge_1;

#line 127
                }
                else
                {

#line 127
                    _S17 = false;

#line 127
                }

#line 127
                if(_S17)
                {
                }
                else
                {

#line 127
                    break;
                }
                int ny_0 = int(_S11) + dy_0;

#line 129
                bool _S31;
                if(ny_0 < int(0))
                {

#line 130
                    _S31 = true;

#line 130
                }
                else
                {

#line 130
                    _S31 = ny_0 >= int(h_1);

#line 130
                }

#line 130
                if(_S31)
                {

#line 131
                    dy_0 = dy_0 + int(1);

#line 127
                    continue;
                }

#line 127
                dx_0 = _S30;

#line 132
                for(;;)
                {

#line 132
                    if(dx_0 <= r_1)
                    {
                    }
                    else
                    {

#line 132
                        edge_0 = edge_1;

#line 132
                        break;
                    }
                    if(dx_0 == int(0))
                    {

#line 134
                        edge_0 = dy_0 == int(0);

#line 134
                    }
                    else
                    {

#line 134
                        edge_0 = false;

#line 134
                    }

#line 134
                    if(edge_0)
                    {

#line 135
                        dx_0 = dx_0 + int(1);

#line 132
                        continue;
                    }


                    if(float(dx_0 * dx_0 + dy_0 * dy_0) > _S25)
                    {

#line 137
                        dx_0 = dx_0 + int(1);

#line 132
                        continue;
                    }

#line 138
                    int nx_0 = int(_S10) + dx_0;

#line 138
                    bool _S32;
                    if(nx_0 < int(0))
                    {

#line 139
                        _S32 = true;

#line 139
                    }
                    else
                    {

#line 139
                        _S32 = nx_0 >= int(w_1);

#line 139
                    }

#line 139
                    if(_S32)
                    {

#line 140
                        dx_0 = dx_0 + int(1);

#line 132
                        continue;
                    }

#line 141
                    uint j_1 = uint(ny_0) * w_1 + uint(nx_0);

                    float nDepth_0 = (&kernelContext_1)->albedoDepth_0[4U * j_1 + 3U];
                    bool sameObj_0 = (&kernelContext_1)->objectIds_0[j_1] == _S27;
                    uint _S33 = 3U * j_1;

#line 145
                    float3 nN_0 = float3((&kernelContext_1)->normals_0[_S33], (&kernelContext_1)->normals_0[_S33 + 1U], (&kernelContext_1)->normals_0[_S33 + 2U]);

#line 145
                    bool _S34;
                    if((&kernelContext_1)->materialIds_0[j_1] == 0U)
                    {

#line 146
                        _S34 = true;

#line 146
                    }
                    else
                    {

#line 146
                        _S34 = nDepth_0 > (_S26 * (1.0f + _S23));

#line 146
                    }

#line 146
                    bool _S35;

#line 146
                    if(_S34)
                    {

#line 146
                        _S35 = true;

#line 146
                    }
                    else
                    {

#line 146
                        if(sameObj_0)
                        {

#line 146
                            _S35 = (dot(_S29, nN_0)) < _S24;

#line 146
                        }
                        else
                        {

#line 146
                            _S35 = false;

#line 146
                        }

#line 146
                    }

#line 146
                    if(_S35)
                    {

#line 146
                        edge_0 = true;


                        break;
                    }

#line 132
                    dx_0 = dx_0 + int(1);

#line 132
                }

#line 132
                edge_1 = edge_0;

#line 127
                dy_0 = dy_0 + int(1);

#line 127
            }

#line 153
            if(edge_1)
            {

#line 153
                col_0 = mix(col_0, lineCol_0, float3(opacity_0) );

#line 153
            }

#line 110
        }

#line 107
    }

#line 158
    if((&kernelContext_1)->stylizeParams_0[int(23)] != 0U)
    {



        float3 c_2 = col_0 * float3((as_type<float>(((&kernelContext_1)->stylizeParams_0[int(16)]))))  * float3((as_type<float>(((&kernelContext_1)->stylizeParams_0[int(18)]))), (as_type<float>(((&kernelContext_1)->stylizeParams_0[int(19)]))), (as_type<float>(((&kernelContext_1)->stylizeParams_0[int(20)]))));

#line 163
        float3 _S36 = float3(lum_0(c_2)) ;

#line 163
        col_0 = max(_S36 + (c_2 - _S36) * float3((as_type<float>(((&kernelContext_1)->stylizeParams_0[int(17)])))) , float3(0.0f) );

#line 158
    }

#line 168
    uint _S37 = 3U * pixel_0;

#line 168
    *((&kernelContext_1)->outBeauty_0+_S37) = col_0.x;
    *((&kernelContext_1)->outBeauty_0+(_S37 + 1U)) = col_0.y;
    *((&kernelContext_1)->outBeauty_0+(_S37 + 2U)) = col_0.z;
    return;
}

