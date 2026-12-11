#include <metal_stdlib>
#include <metal_math>
#include <metal_texture>
using namespace metal;

#line 74 "shaders/aerion/hiz_downsample.slang"
struct KernelContext_0
{
    uint device* params_0;
    texture2d<float, access::sample> srcDepth_0;
    texture2d<float, access::read_write> dstMip0_0;
    texture2d<float, access::read_write> dstMip1_0;
    texture2d<float, access::read_write> dstMip2_0;
    texture2d<float, access::read_write> dstMip3_0;
    texture2d<float, access::read_write> dstMip4_0;
    array<array<float, int(16)>, int(16)> threadgroup* sTile_0;
};


#line 19
[[kernel]] void hiz_downsample(uint3 tid_0 [[thread_position_in_grid]], uint3 ltid_0 [[thread_position_in_threadgroup]], uint3 gid_0 [[threadgroup_position_in_grid]], uint device* params_1 [[buffer(0)]], texture2d<float, access::sample> srcDepth_1 [[texture(0)]], texture2d<float, access::read_write> dstMip0_1 [[texture(1)]], texture2d<float, access::read_write> dstMip1_1 [[texture(2)]], texture2d<float, access::read_write> dstMip2_1 [[texture(3)]], texture2d<float, access::read_write> dstMip3_1 [[texture(4)]], texture2d<float, access::read_write> dstMip4_1 [[texture(5)]])
{

    thread KernelContext_0 kernelContext_0;

#line 22
    (&kernelContext_0)->params_0 = params_1;

#line 22
    (&kernelContext_0)->srcDepth_0 = srcDepth_1;

#line 22
    (&kernelContext_0)->dstMip0_0 = dstMip0_1;

#line 22
    (&kernelContext_0)->dstMip1_0 = dstMip1_1;

#line 22
    (&kernelContext_0)->dstMip2_0 = dstMip2_1;

#line 22
    (&kernelContext_0)->dstMip3_0 = dstMip3_1;

#line 22
    (&kernelContext_0)->dstMip4_0 = dstMip4_1;

#line 22
    threadgroup array<array<float, int(16)>, int(16)> sTile_1;

#line 22
    (&kernelContext_0)->sTile_0 = &sTile_1;

    uint _S1 = max(params_1[0U], 1U);
    uint _S2 = max(params_1[1U], 1U);
    uint _S3 = max(params_1[2U], 1U);
    uint _S4 = max(params_1[3U], 1U);
    uint numMips_0 = params_1[4U];
    bool isFirst_0 = params_1[5U] != 0U;

    uint gx_0 = tid_0.x;
    uint gy_0 = tid_0.y;
    uint lx_0 = ltid_0.x;
    uint ly_0 = ltid_0.y;

#line 34
    bool _S5;


    if(gx_0 < _S3)
    {

#line 37
        _S5 = gy_0 < _S4;

#line 37
    }
    else
    {

#line 37
        _S5 = false;

#line 37
    }

#line 37
    float m_0;

#line 37
    if(_S5)
    {
        if(isFirst_0)
        {

            uint x0_0 = gx_0 * _S1 / _S3;
            uint _S6 = ((gx_0 + 1U) * _S1 + _S3 - 1U) / _S3;

#line 43
            uint _S7 = min(_S6, _S1);
            uint y0_0 = gy_0 * _S2 / _S4;
            uint _S8 = ((gy_0 + 1U) * _S2 + _S4 - 1U) / _S4;
            uint _S9 = max(_S7, x0_0 + 1U);
            uint _S10 = max(min(_S8, _S2), y0_0 + 1U);

#line 47
            m_0 = 0.0f;

#line 47
            uint sy_0 = y0_0;
            for(;;)
            {

#line 48
                if(sy_0 < _S10)
                {
                }
                else
                {

#line 48
                    break;
                }

#line 48
                uint sx_0 = x0_0;

                for(;;)
                {

#line 50
                    if(sx_0 < _S9)
                    {
                    }
                    else
                    {

#line 50
                        break;
                    }
                    int3 _S11 = int3(int(sx_0), int(sy_0), int(0));

#line 52
                    float _S12 = max(m_0, (((&kernelContext_0)->srcDepth_0).read(vec<uint,2>(((_S11)).xy), uint(((_S11)).z)).x));

#line 50
                    uint _S13 = sx_0 + 1U;

#line 50
                    m_0 = _S12;

#line 50
                    sx_0 = _S13;

#line 50
                }

#line 48
                sy_0 = sy_0 + 1U;

#line 48
            }

#line 39
        }
        else
        {

#line 58
            uint _S14 = _S1 - 1U;

#line 58
            uint _S15 = min(gx_0 * 2U, _S14);
            uint _S16 = _S2 - 1U;

#line 59
            uint _S17 = min(gy_0 * 2U, _S16);


            int _S18 = int(_S15);

#line 62
            int _S19 = int(_S17);

#line 62
            int3 _S20 = int3(_S18, _S19, int(0));
            int _S21 = int(min(_S15 + 1U, _S14));

#line 63
            int3 _S22 = int3(_S21, _S19, int(0));
            int _S23 = int(min(_S17 + 1U, _S16));

#line 64
            int3 _S24 = int3(_S18, _S23, int(0));
            int3 _S25 = int3(_S21, _S23, int(0));

#line 65
            m_0 = max(max((((&kernelContext_0)->srcDepth_0).read(vec<uint,2>(((_S20)).xy), uint(((_S20)).z)).x), (((&kernelContext_0)->srcDepth_0).read(vec<uint,2>(((_S22)).xy), uint(((_S22)).z)).x)), max((((&kernelContext_0)->srcDepth_0).read(vec<uint,2>(((_S24)).xy), uint(((_S24)).z)).x), (((&kernelContext_0)->srcDepth_0).read(vec<uint,2>(((_S25)).xy), uint(((_S25)).z)).x)));

#line 39
        }

#line 68
        (&kernelContext_0)->dstMip0_0.write(float4(m_0, int(0), int(0), int(0)),uint2(gx_0, gy_0));

#line 37
    }
    else
    {

#line 37
        m_0 = 0.0f;

#line 37
    }

#line 71
    if(numMips_0 <= 1U)
    {

#line 72
        return;
    }

#line 72
    array<array<float, int(16)>, int(16)> threadgroup* _S26 = (&kernelContext_0)->sTile_0;

    (*_S26)[ly_0][lx_0] = m_0;
    threadgroup_barrier(mem_flags::mem_threadgroup);


    uint _S27 = max(_S3 >> 1U, 1U);
    uint _S28 = max(_S4 >> 1U, 1U);
    if(lx_0 < 8U)
    {

#line 80
        _S5 = ly_0 < 8U;

#line 80
    }
    else
    {

#line 80
        _S5 = false;

#line 80
    }

#line 80
    if(_S5)
    {
        uint x_0 = lx_0 * 2U;
        uint y_0 = ly_0 * 2U;

        uint _S29 = min(x_0 + 1U, 15U);

#line 84
        float _S30 = max(max((*(&kernelContext_0)->sTile_0)[y_0][x_0], (*(&kernelContext_0)->sTile_0)[y_0][_S29]), max((*(&kernelContext_0)->sTile_0)[min(y_0 + 1U, 15U)][x_0], (*(&kernelContext_0)->sTile_0)[min(y_0 + 1U, 15U)][_S29]));


        uint ox_0 = gid_0.x * 8U + lx_0;
        uint oy_0 = gid_0.y * 8U + ly_0;
        if(ox_0 < _S27)
        {

#line 89
            _S5 = oy_0 < _S28;

#line 89
        }
        else
        {

#line 89
            _S5 = false;

#line 89
        }

#line 89
        if(_S5)
        {

#line 90
            (&kernelContext_0)->dstMip1_0.write(float4(_S30, int(0), int(0), int(0)),uint2(ox_0, oy_0));

#line 89
        }

        (*_S26)[ly_0][lx_0] = _S30;

#line 80
    }

#line 93
    if(numMips_0 <= 2U)
    {

#line 94
        return;
    }

#line 95
    threadgroup_barrier(mem_flags::mem_threadgroup);


    uint _S31 = max(_S3 >> 2U, 1U);
    uint _S32 = max(_S4 >> 2U, 1U);
    if(lx_0 < 4U)
    {

#line 100
        _S5 = ly_0 < 4U;

#line 100
    }
    else
    {

#line 100
        _S5 = false;

#line 100
    }

#line 100
    if(_S5)
    {
        uint x_1 = lx_0 * 2U;
        uint y_1 = ly_0 * 2U;

        uint _S33 = x_1 + 1U;

#line 104
        float _S34 = max(max((*(&kernelContext_0)->sTile_0)[y_1][x_1], (*(&kernelContext_0)->sTile_0)[y_1][_S33]), max((*(&kernelContext_0)->sTile_0)[y_1 + 1U][x_1], (*(&kernelContext_0)->sTile_0)[y_1 + 1U][_S33]));


        uint ox_1 = gid_0.x * 4U + lx_0;
        uint oy_1 = gid_0.y * 4U + ly_0;
        if(ox_1 < _S31)
        {

#line 109
            _S5 = oy_1 < _S32;

#line 109
        }
        else
        {

#line 109
            _S5 = false;

#line 109
        }

#line 109
        if(_S5)
        {

#line 110
            (&kernelContext_0)->dstMip2_0.write(float4(_S34, int(0), int(0), int(0)),uint2(ox_1, oy_1));

#line 109
        }

        (*_S26)[ly_0][lx_0] = _S34;

#line 100
    }

#line 113
    if(numMips_0 <= 3U)
    {

#line 114
        return;
    }

#line 115
    threadgroup_barrier(mem_flags::mem_threadgroup);


    uint _S35 = max(_S3 >> 3U, 1U);
    uint _S36 = max(_S4 >> 3U, 1U);
    if(lx_0 < 2U)
    {

#line 120
        _S5 = ly_0 < 2U;

#line 120
    }
    else
    {

#line 120
        _S5 = false;

#line 120
    }

#line 120
    if(_S5)
    {
        uint x_2 = lx_0 * 2U;
        uint y_2 = ly_0 * 2U;

        uint _S37 = x_2 + 1U;

#line 124
        float _S38 = max(max((*(&kernelContext_0)->sTile_0)[y_2][x_2], (*(&kernelContext_0)->sTile_0)[y_2][_S37]), max((*(&kernelContext_0)->sTile_0)[y_2 + 1U][x_2], (*(&kernelContext_0)->sTile_0)[y_2 + 1U][_S37]));


        uint ox_2 = gid_0.x * 2U + lx_0;
        uint oy_2 = gid_0.y * 2U + ly_0;
        if(ox_2 < _S35)
        {

#line 129
            _S5 = oy_2 < _S36;

#line 129
        }
        else
        {

#line 129
            _S5 = false;

#line 129
        }

#line 129
        if(_S5)
        {

#line 130
            (&kernelContext_0)->dstMip3_0.write(float4(_S38, int(0), int(0), int(0)),uint2(ox_2, oy_2));

#line 129
        }

        (*_S26)[ly_0][lx_0] = _S38;

#line 120
    }

#line 133
    if(numMips_0 <= 4U)
    {

#line 134
        return;
    }

#line 135
    threadgroup_barrier(mem_flags::mem_threadgroup);


    uint _S39 = max(_S3 >> 4U, 1U);
    uint _S40 = max(_S4 >> 4U, 1U);
    if(lx_0 == 0U)
    {

#line 140
        _S5 = ly_0 == 0U;

#line 140
    }
    else
    {

#line 140
        _S5 = false;

#line 140
    }

#line 140
    if(_S5)
    {
        float _S41 = max(max((*(&kernelContext_0)->sTile_0)[int(0)][int(0)], (*(&kernelContext_0)->sTile_0)[int(0)][int(1)]), max((*(&kernelContext_0)->sTile_0)[int(1)][int(0)], (*(&kernelContext_0)->sTile_0)[int(1)][int(1)]));


        uint _S42 = gid_0.x;

#line 145
        if(_S42 < _S39)
        {

#line 145
            _S5 = (gid_0.y) < _S40;

#line 145
        }
        else
        {

#line 145
            _S5 = false;

#line 145
        }

#line 145
        if(_S5)
        {

#line 146
            (&kernelContext_0)->dstMip4_0.write(float4(_S41, int(0), int(0), int(0)),uint2(_S42, gid_0.y));

#line 145
        }

#line 140
    }

#line 148
    return;
}

