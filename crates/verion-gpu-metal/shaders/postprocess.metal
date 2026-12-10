#include <metal_stdlib>
#include <metal_math>
#include <metal_texture>
using namespace metal;

#line 15 "shaders/postprocess.slang"
float lum_0(float3 c_0)
{

#line 15
    return dot(c_0, float3(0.2125999927520752f, 0.71520000696182251f, 0.072200000286102295f));
}


#line 11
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


#line 19
[[kernel]] void postprocess(uint3 tid_0 [[thread_position_in_grid]], uint device* stylizeParams_1 [[buffer(0)]], float device* inColor_1 [[buffer(1)]], uint device* materialIds_1 [[buffer(5)]], uint device* stylizeHeaders_1 [[buffer(6)]], float device* albedoDepth_1 [[buffer(3)]], uint device* objectIds_1 [[buffer(4)]], float device* normals_1 [[buffer(2)]], float device* outBeauty_1 [[buffer(7)]])
{

#line 19
    bool edge_0;

#line 19
    thread KernelContext_0 kernelContext_0;

#line 19
    (&kernelContext_0)->stylizeParams_0 = stylizeParams_1;

#line 19
    (&kernelContext_0)->inColor_0 = inColor_1;

#line 19
    (&kernelContext_0)->materialIds_0 = materialIds_1;

#line 19
    (&kernelContext_0)->stylizeHeaders_0 = stylizeHeaders_1;

#line 19
    (&kernelContext_0)->albedoDepth_0 = albedoDepth_1;

#line 19
    (&kernelContext_0)->objectIds_0 = objectIds_1;

#line 19
    (&kernelContext_0)->normals_0 = normals_1;

#line 19
    (&kernelContext_0)->outBeauty_0 = outBeauty_1;

    uint w_0 = stylizeParams_1[int(0)];
    uint h_0 = stylizeParams_1[int(1)];
    uint _S1 = tid_0.x;

#line 23
    bool edge_1;

#line 23
    if(_S1 >= w_0)
    {

#line 23
        edge_1 = true;

#line 23
    }
    else
    {

#line 23
        edge_1 = (tid_0.y) >= h_0;

#line 23
    }

#line 23
    if(edge_1)
    {

#line 24
        return;
    }

#line 25
    uint _S2 = tid_0.y;

#line 25
    uint pixel_0 = _S2 * w_0 + _S1;
    uint _S3 = 3U * pixel_0;

#line 26
    uint _S4 = _S3 + 1U;

#line 26
    uint _S5 = _S3 + 2U;

#line 26
    float3 col_0 = float3((&kernelContext_0)->inColor_0[_S3], (&kernelContext_0)->inColor_0[_S4], (&kernelContext_0)->inColor_0[_S5]);

    uint id_0 = (&kernelContext_0)->materialIds_0[pixel_0];
    if(id_0 > 0U)
    {

#line 29
        edge_1 = id_0 <= ((&kernelContext_0)->stylizeParams_0)[int(21)];

#line 29
    }
    else
    {

#line 29
        edge_1 = false;

#line 29
    }

#line 29
    float3 col_1;

#line 29
    if(edge_1)
    {
        uint ho_0 = (id_0 - 1U) * 16U;
        if((&kernelContext_0)->stylizeHeaders_0[ho_0 + 8U] != 0U)
        {
            float opacity_0 = (as_type<float>(((&kernelContext_0)->stylizeHeaders_0[ho_0 + 4U])));
            float3 lineCol_0 = float3((as_type<float>(((&kernelContext_0)->stylizeHeaders_0[ho_0 + 9U]))), (as_type<float>(((&kernelContext_0)->stylizeHeaders_0[ho_0 + 10U]))), (as_type<float>(((&kernelContext_0)->stylizeHeaders_0[ho_0 + 11U]))));

#line 40
            float lineW_0 = (as_type<float>(((&kernelContext_0)->stylizeHeaders_0[ho_0 + 12U])));
            float _S6 = (as_type<float>(((&kernelContext_0)->stylizeHeaders_0[ho_0 + 13U])));
            float _S7 = (as_type<float>(((&kernelContext_0)->stylizeHeaders_0[ho_0 + 14U])));
            int r_0 = int(ceil(lineW_0));
            float _S8 = lineW_0 * lineW_0;
            float _S9 = (&kernelContext_0)->albedoDepth_0[4U * pixel_0 + 3U];
            uint _S10 = (&kernelContext_0)->objectIds_0[pixel_0];
            float3 _S11 = float3((&kernelContext_0)->normals_0[_S3], (&kernelContext_0)->normals_0[_S4], (&kernelContext_0)->normals_0[_S5]);

            int _S12 = - r_0;

#line 49
            edge_1 = false;

#line 49
            int dy_0 = _S12;

#line 49
            for(;;)
            {

#line 49
                bool _S13;

#line 49
                if(dy_0 <= r_0)
                {

#line 49
                    _S13 = !edge_1;

#line 49
                }
                else
                {

#line 49
                    _S13 = false;

#line 49
                }

#line 49
                if(_S13)
                {
                }
                else
                {

#line 49
                    break;
                }
                int ny_0 = int(_S2) + dy_0;

#line 51
                bool _S14;
                if(ny_0 < int(0))
                {

#line 52
                    _S14 = true;

#line 52
                }
                else
                {

#line 52
                    _S14 = ny_0 >= int(h_0);

#line 52
                }

#line 52
                if(_S14)
                {

#line 53
                    dy_0 = dy_0 + int(1);

#line 49
                    continue;
                }

#line 49
                int dx_0 = _S12;

#line 54
                for(;;)
                {

#line 54
                    if(dx_0 <= r_0)
                    {
                    }
                    else
                    {

#line 54
                        edge_0 = edge_1;

#line 54
                        break;
                    }
                    if(dx_0 == int(0))
                    {

#line 56
                        edge_0 = dy_0 == int(0);

#line 56
                    }
                    else
                    {

#line 56
                        edge_0 = false;

#line 56
                    }

#line 56
                    if(edge_0)
                    {

#line 57
                        dx_0 = dx_0 + int(1);

#line 54
                        continue;
                    }


                    if(float(dx_0 * dx_0 + dy_0 * dy_0) > _S8)
                    {

#line 59
                        dx_0 = dx_0 + int(1);

#line 54
                        continue;
                    }

#line 60
                    int nx_0 = int(_S1) + dx_0;

#line 60
                    bool _S15;
                    if(nx_0 < int(0))
                    {

#line 61
                        _S15 = true;

#line 61
                    }
                    else
                    {

#line 61
                        _S15 = nx_0 >= int(w_0);

#line 61
                    }

#line 61
                    if(_S15)
                    {

#line 62
                        dx_0 = dx_0 + int(1);

#line 54
                        continue;
                    }

#line 63
                    uint j_0 = uint(ny_0) * w_0 + uint(nx_0);

                    float nDepth_0 = (&kernelContext_0)->albedoDepth_0[4U * j_0 + 3U];
                    bool sameObj_0 = (&kernelContext_0)->objectIds_0[j_0] == _S10;
                    uint _S16 = 3U * j_0;

#line 67
                    float3 nN_0 = float3((&kernelContext_0)->normals_0[_S16], (&kernelContext_0)->normals_0[_S16 + 1U], (&kernelContext_0)->normals_0[_S16 + 2U]);

#line 67
                    bool _S17;
                    if((&kernelContext_0)->materialIds_0[j_0] == 0U)
                    {

#line 68
                        _S17 = true;

#line 68
                    }
                    else
                    {

#line 68
                        _S17 = nDepth_0 > (_S9 * (1.0f + _S6));

#line 68
                    }

#line 68
                    bool _S18;

#line 68
                    if(_S17)
                    {

#line 68
                        _S18 = true;

#line 68
                    }
                    else
                    {

#line 68
                        if(sameObj_0)
                        {

#line 68
                            _S18 = (dot(_S11, nN_0)) < _S7;

#line 68
                        }
                        else
                        {

#line 68
                            _S18 = false;

#line 68
                        }

#line 68
                    }

#line 68
                    if(_S18)
                    {

#line 68
                        edge_0 = true;


                        break;
                    }

#line 54
                    dx_0 = dx_0 + int(1);

#line 54
                }

#line 54
                edge_1 = edge_0;

#line 49
                dy_0 = dy_0 + int(1);

#line 49
            }

#line 75
            if(edge_1)
            {

#line 75
                col_1 = mix(col_0, lineCol_0, float3(opacity_0) );

#line 75
            }
            else
            {

#line 75
                col_1 = col_0;

#line 75
            }

#line 32
        }
        else
        {

#line 32
            col_1 = col_0;

#line 32
        }

#line 29
    }
    else
    {

#line 29
        col_1 = col_0;

#line 29
    }

#line 80
    if((&kernelContext_0)->stylizeParams_0[int(23)] != 0U)
    {



        float3 c_1 = col_1 * float3((as_type<float>(((&kernelContext_0)->stylizeParams_0[int(16)]))))  * float3((as_type<float>(((&kernelContext_0)->stylizeParams_0[int(18)]))), (as_type<float>(((&kernelContext_0)->stylizeParams_0[int(19)]))), (as_type<float>(((&kernelContext_0)->stylizeParams_0[int(20)]))));

#line 85
        float3 _S19 = float3(lum_0(c_1)) ;

#line 85
        col_1 = max(_S19 + (c_1 - _S19) * float3((as_type<float>(((&kernelContext_0)->stylizeParams_0[int(17)])))) , float3(0.0f) );

#line 80
    }

#line 90
    *((&kernelContext_0)->outBeauty_0+_S3) = col_1.x;
    *((&kernelContext_0)->outBeauty_0+_S4) = col_1.y;
    *((&kernelContext_0)->outBeauty_0+_S5) = col_1.z;
    return;
}

