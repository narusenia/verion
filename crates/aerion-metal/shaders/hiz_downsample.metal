#include <metal_stdlib>
#include <metal_math>
#include <metal_texture>
using namespace metal;

#line 8 "shaders/aerion/hiz_downsample.slang"
struct KernelContext_0
{
    uint device* params_0;
    texture2d<float, access::sample> srcDepth_0;
    texture2d<float, access::read_write> dstDepth_0;
};


#line 12
[[kernel]] void hiz_downsample(uint3 tid_0 [[thread_position_in_grid]], uint device* params_1 [[buffer(0)]], texture2d<float, access::sample> srcDepth_1 [[texture(0)]], texture2d<float, access::read_write> dstDepth_1 [[texture(1)]])
{

#line 12
    thread KernelContext_0 kernelContext_0;

#line 12
    (&kernelContext_0)->params_0 = params_1;

#line 12
    (&kernelContext_0)->srcDepth_0 = srcDepth_1;

#line 12
    (&kernelContext_0)->dstDepth_0 = dstDepth_1;

    uint dstW_0 = params_1[0U];
    uint dstH_0 = params_1[1U];
    uint _S1 = tid_0.x;

#line 16
    bool _S2;

#line 16
    if(_S1 >= dstW_0)
    {

#line 16
        _S2 = true;

#line 16
    }
    else
    {

#line 16
        _S2 = (tid_0.y) >= dstH_0;

#line 16
    }

#line 16
    if(_S2)
    {

#line 17
        return;
    }
    uint _S3 = max((&kernelContext_0)->params_0[2U], 1U);
    uint _S4 = max((&kernelContext_0)->params_0[3U], 1U);
    uint _S5 = _S3 - 1U;

#line 21
    uint _S6 = min(_S1 * 2U, _S5);
    uint _S7 = _S4 - 1U;

#line 22
    uint _S8 = min(tid_0.y * 2U, _S7);



    int _S9 = int(_S6);

#line 26
    int _S10 = int(_S8);

#line 26
    int3 _S11 = int3(_S9, _S10, int(0));
    int _S12 = int(min(_S6 + 1U, _S5));

#line 27
    int3 _S13 = int3(_S12, _S10, int(0));
    int _S14 = int(min(_S8 + 1U, _S7));

#line 28
    int3 _S15 = int3(_S9, _S14, int(0));
    int3 _S16 = int3(_S12, _S14, int(0));
    float _S17 = max(max((((&kernelContext_0)->srcDepth_0).read(vec<uint,2>(((_S11)).xy), uint(((_S11)).z)).x), (((&kernelContext_0)->srcDepth_0).read(vec<uint,2>(((_S13)).xy), uint(((_S13)).z)).x)), max((((&kernelContext_0)->srcDepth_0).read(vec<uint,2>(((_S15)).xy), uint(((_S15)).z)).x), (((&kernelContext_0)->srcDepth_0).read(vec<uint,2>(((_S16)).xy), uint(((_S16)).z)).x)));


    bool oddX_0 = _S3 > (dstW_0 * 2U);
    bool oddY_0 = _S4 > (dstH_0 * 2U);

#line 34
    float m_0;
    if(oddX_0)
    {

        int _S18 = int(min(_S6 + 2U, _S5));

#line 38
        int3 _S19 = int3(_S18, _S10, int(0));

#line 38
        int3 _S20 = int3(_S18, _S14, int(0));

#line 38
        m_0 = max(_S17, max((((&kernelContext_0)->srcDepth_0).read(vec<uint,2>(((_S19)).xy), uint(((_S19)).z)).x), (((&kernelContext_0)->srcDepth_0).read(vec<uint,2>(((_S20)).xy), uint(((_S20)).z)).x)));

#line 35
    }
    else
    {

#line 35
        m_0 = _S17;

#line 35
    }

#line 40
    if(oddY_0)
    {

        int _S21 = int(min(_S8 + 2U, _S7));

#line 43
        int3 _S22 = int3(_S9, _S21, int(0));

#line 43
        int3 _S23 = int3(_S12, _S21, int(0));

#line 43
        float _S24 = max(m_0, max((((&kernelContext_0)->srcDepth_0).read(vec<uint,2>(((_S22)).xy), uint(((_S22)).z)).x), (((&kernelContext_0)->srcDepth_0).read(vec<uint,2>(((_S23)).xy), uint(((_S23)).z)).x)));
        if(oddX_0)
        {

            int3 _S25 = int3(int(min(_S6 + 2U, _S5)), _S21, int(0));

#line 47
            m_0 = max(_S24, (((&kernelContext_0)->srcDepth_0).read(vec<uint,2>(((_S25)).xy), uint(((_S25)).z)).x));

#line 44
        }
        else
        {

#line 44
            m_0 = _S24;

#line 44
        }

#line 40
    }

#line 51
    (&kernelContext_0)->dstDepth_0.write(float4(m_0, int(0), int(0), int(0)),tid_0.xy);
    return;
}

