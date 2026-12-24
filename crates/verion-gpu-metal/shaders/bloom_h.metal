#include <metal_stdlib>
#include <metal_math>
#include <metal_texture>
using namespace metal;

#line 10 "shaders/bloom_h.slang"
float bloomLum_0(float3 c_0)
{

#line 10
    return dot(c_0, float3(0.2125999927520752f, 0.71520000696182251f, 0.072200000286102295f));
}


#line 12
float3 softKneeBright_0(float3 c_1, float threshold_0)
{
    float _S1 = max(bloomLum_0(c_1), 0.0f);
    float _S2 = max(threshold_0 * 0.5f, 9.9999997473787516e-05f);
    float _S3 = _S1 - threshold_0;

#line 16
    float soft_0 = clamp(_S3 + _S2, 0.0f, 2.0f * _S2);


    return c_1 * float3(max(max(soft_0 * soft_0 / (4.0f * _S2), _S3) / max(_S1, 9.9999997473787516e-06f), 0.0f)) ;
}


#line 8
struct KernelContext_0
{
    uint device* stylizeParams_0;
    float device* inColor_0;
    float device* outBloomH_0;
};


#line 24
[[kernel]] void bloom_h(uint3 tid_0 [[thread_position_in_grid]], uint device* stylizeParams_1 [[buffer(0)]], float device* inColor_1 [[buffer(1)]], float device* outBloomH_1 [[buffer(2)]])
{

#line 24
    thread KernelContext_0 kernelContext_0;

#line 24
    (&kernelContext_0)->stylizeParams_0 = stylizeParams_1;

#line 24
    (&kernelContext_0)->inColor_0 = inColor_1;

#line 24
    (&kernelContext_0)->outBloomH_0 = outBloomH_1;

    uint w_0 = stylizeParams_1[int(0)];
    uint h_0 = stylizeParams_1[int(1)];
    uint _S4 = tid_0.x;

#line 28
    bool _S5;

#line 28
    if(_S4 >= w_0)
    {

#line 28
        _S5 = true;

#line 28
    }
    else
    {

#line 28
        _S5 = (tid_0.y) >= h_0;

#line 28
    }

#line 28
    if(_S5)
    {

#line 29
        return;
    }
    float _S6 = (as_type<float>(((&kernelContext_0)->stylizeParams_0[int(25)])));
    float radius_0 = clamp((as_type<float>(((&kernelContext_0)->stylizeParams_0[int(26)]))), 0.5f, 16.0f);
    int r_0 = int(ceil(radius_0));
    float _S7 = max(radius_0 * 0.5f, 0.5f);
    float _S8 = 0.5f / (_S7 * _S7);

    uint rowBase_0 = tid_0.y * w_0;
    float3 _S9 = float3(0.0f) ;

#line 38
    int dx_0 = - r_0;

#line 38
    float3 sum_0 = _S9;

#line 38
    float wsum_0 = 0.0f;

    for(;;)
    {

#line 40
        if(dx_0 <= r_0)
        {
        }
        else
        {

#line 40
            break;
        }
        int sx_0 = int(_S4) + dx_0;
        if(sx_0 < int(0))
        {

#line 43
            _S5 = true;

#line 43
        }
        else
        {

#line 43
            _S5 = sx_0 >= int(w_0);

#line 43
        }

#line 43
        if(_S5)
        {

#line 44
            dx_0 = dx_0 + int(1);

#line 40
            continue;
        }



        uint j_0 = 3U * (rowBase_0 + uint(sx_0));

        float wt_0 = exp(- float(dx_0 * dx_0) * _S8);

        float wsum_1 = wsum_0 + wt_0;

#line 49
        sum_0 = sum_0 + float3(wt_0)  * softKneeBright_0(float3((&kernelContext_0)->inColor_0[j_0], (&kernelContext_0)->inColor_0[j_0 + 1U], (&kernelContext_0)->inColor_0[j_0 + 2U]), _S6);

#line 49
        wsum_0 = wsum_1;

#line 40
        dx_0 = dx_0 + int(1);

#line 40
    }

#line 40
    float3 outVal_0;

#line 52
    if(wsum_0 > 0.0f)
    {

#line 52
        outVal_0 = sum_0 / float3(wsum_0) ;

#line 52
    }
    else
    {

#line 52
        outVal_0 = _S9;

#line 52
    }
    uint dst_0 = 3U * (rowBase_0 + _S4);
    *((&kernelContext_0)->outBloomH_0+dst_0) = outVal_0.x;
    *((&kernelContext_0)->outBloomH_0+(dst_0 + 1U)) = outVal_0.y;
    *((&kernelContext_0)->outBloomH_0+(dst_0 + 2U)) = outVal_0.z;
    return;
}

