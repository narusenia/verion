#include <metal_stdlib>
#include <metal_math>
#include <metal_texture>
using namespace metal;

#line 9 "shaders/restir_reproject.slang"
struct KernelContext_0
{
    uint device* reprojParams_0;
    float device* curRestir_0;
    uint device* materialIds_0;
    float device* motion_0;
    float device* prevRestir_0;
    uint device* objectIds_0;
    float device* albedoDepth_0;
    float device* normals_0;
};


#line 19
[[kernel]] void restir_reproject(uint3 tid_0 [[thread_position_in_grid]], uint device* reprojParams_1 [[buffer(0)]], float device* curRestir_1 [[buffer(2)]], uint device* materialIds_1 [[buffer(7)]], float device* motion_1 [[buffer(3)]], float device* prevRestir_1 [[buffer(1)]], uint device* objectIds_1 [[buffer(6)]], float device* albedoDepth_1 [[buffer(5)]], float device* normals_1 [[buffer(4)]])
{

#line 19
    thread KernelContext_0 kernelContext_0;

#line 19
    (&kernelContext_0)->reprojParams_0 = reprojParams_1;

#line 19
    (&kernelContext_0)->curRestir_0 = curRestir_1;

#line 19
    (&kernelContext_0)->materialIds_0 = materialIds_1;

#line 19
    (&kernelContext_0)->motion_0 = motion_1;

#line 19
    (&kernelContext_0)->prevRestir_0 = prevRestir_1;

#line 19
    (&kernelContext_0)->objectIds_0 = objectIds_1;

#line 19
    (&kernelContext_0)->albedoDepth_0 = albedoDepth_1;

#line 19
    (&kernelContext_0)->normals_0 = normals_1;

    uint w_0 = reprojParams_1[int(0)];
    uint h_0 = reprojParams_1[int(1)];
    uint _S1 = tid_0.x;

#line 23
    bool _S2;

#line 23
    if(_S1 >= w_0)
    {

#line 23
        _S2 = true;

#line 23
    }
    else
    {

#line 23
        _S2 = (tid_0.y) >= h_0;

#line 23
    }

#line 23
    if(_S2)
    {

#line 24
        return;
    }
    uint _S3 = tid_0.y;

#line 26
    uint pixel_0 = _S3 * w_0 + _S1;
    uint srcHalf_0 = (&kernelContext_0)->reprojParams_0[int(2)] & 1U;

    uint dst_0 = pixel_0 * 80U + ((&kernelContext_0)->reprojParams_0[int(3)] & 1U) * 28U;

    float _S4 = (as_type<float>((0U)));

#line 31
    *((&kernelContext_0)->curRestir_0+(dst_0 + 14U)) = _S4;
    *((&kernelContext_0)->curRestir_0+(dst_0 + 27U)) = _S4;

    uint curMat_0 = (&kernelContext_0)->materialIds_0[pixel_0];
    if(curMat_0 == 0U)
    {

#line 36
        return;
    }
    uint _S5 = 2U * pixel_0;
    int rx_0 = int(round(float(_S1) + (&kernelContext_0)->motion_0[_S5]));
    int ry_0 = int(round(float(_S3) + (&kernelContext_0)->motion_0[_S5 + 1U]));
    if(rx_0 < int(0))
    {

#line 41
        _S2 = true;

#line 41
    }
    else
    {

#line 41
        _S2 = ry_0 < int(0);

#line 41
    }

#line 41
    if(_S2)
    {

#line 41
        _S2 = true;

#line 41
    }
    else
    {

#line 41
        _S2 = rx_0 >= int(w_0);

#line 41
    }

#line 41
    if(_S2)
    {

#line 41
        _S2 = true;

#line 41
    }
    else
    {

#line 41
        _S2 = ry_0 >= int(h_0);

#line 41
    }

#line 41
    if(_S2)
    {

#line 42
        return;
    }

    uint src_0 = (uint(ry_0) * w_0 + uint(rx_0)) * 80U + srcHalf_0 * 28U;
    if((as_type<uint>(((&kernelContext_0)->prevRestir_0[src_0 + 14U]))) == 0U)
    {

#line 47
        return;
    }

    if((as_type<uint>(((&kernelContext_0)->prevRestir_0[src_0 + 7U]))) != ((((&kernelContext_0)->objectIds_0[pixel_0] & 65535U) << 16U) | (curMat_0 & 65535U)))
    {

#line 51
        return;
    }
    float curDepth_0 = (&kernelContext_0)->albedoDepth_0[4U * pixel_0 + 3U];


    if((abs((&kernelContext_0)->prevRestir_0[src_0 + 15U] - curDepth_0)) > ((as_type<float>(((&kernelContext_0)->reprojParams_0[int(5)]))) * max(curDepth_0, 0.0099999997764825821f)))
    {

#line 57
        return;
    }
    uint _S6 = 3U * pixel_0;


    if((dot(float3((&kernelContext_0)->normals_0[_S6], (&kernelContext_0)->normals_0[_S6 + 1U], (&kernelContext_0)->normals_0[_S6 + 2U]), float3((&kernelContext_0)->prevRestir_0[src_0 + 11U], (&kernelContext_0)->prevRestir_0[src_0 + 12U], (&kernelContext_0)->prevRestir_0[src_0 + 13U]))) < (as_type<float>(((&kernelContext_0)->reprojParams_0[int(6)]))))
    {

#line 63
        return;
    }
    float cap_0 = float(max((&kernelContext_0)->reprojParams_0[int(4)], 1U));

#line 65
    uint i_0 = 0U;
    for(;;)
    {

#line 66
        if(i_0 < 28U)
        {
        }
        else
        {

#line 66
            break;
        }

#line 67
        *((&kernelContext_0)->curRestir_0+(dst_0 + i_0)) = (&kernelContext_0)->prevRestir_0[src_0 + i_0];

#line 66
        i_0 = i_0 + 1U;

#line 66
    }


    *((&kernelContext_0)->curRestir_0+(dst_0 + 5U)) = min((&kernelContext_0)->prevRestir_0[src_0 + 5U], cap_0);
    *((&kernelContext_0)->curRestir_0+(dst_0 + 26U)) = min((&kernelContext_0)->prevRestir_0[src_0 + 26U], cap_0);
    *((&kernelContext_0)->curRestir_0+(dst_0 + 15U)) = curDepth_0;
    return;
}

