#include <metal_stdlib>
#include <metal_math>
#include <metal_texture>
using namespace metal;

#line 90 "shaders/aerion/hiz_downsample.slang"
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
            if(_S1 == (_S3 * 2U))
            {

#line 41
                _S5 = _S2 == (_S4 * 2U);

#line 41
            }
            else
            {

#line 41
                _S5 = false;

#line 41
            }

#line 41
            if(_S5)
            {
                uint sx0_0 = gx_0 * 2U;
                uint sy0_0 = gy_0 * 2U;
                int _S6 = int(sx0_0);

#line 45
                int _S7 = int(sy0_0);

#line 45
                int3 _S8 = int3(_S6, _S7, int(0));
                int _S9 = int(sx0_0 + 1U);

#line 46
                int3 _S10 = int3(_S9, _S7, int(0));
                int _S11 = int(sy0_0 + 1U);

#line 47
                int3 _S12 = int3(_S6, _S11, int(0));
                int3 _S13 = int3(_S9, _S11, int(0));

#line 48
                m_0 = max(max((((&kernelContext_0)->srcDepth_0).read(vec<uint,2>(((_S8)).xy), uint(((_S8)).z)).x), (((&kernelContext_0)->srcDepth_0).read(vec<uint,2>(((_S10)).xy), uint(((_S10)).z)).x)), max((((&kernelContext_0)->srcDepth_0).read(vec<uint,2>(((_S12)).xy), uint(((_S12)).z)).x), (((&kernelContext_0)->srcDepth_0).read(vec<uint,2>(((_S13)).xy), uint(((_S13)).z)).x)));

#line 41
            }
            else
            {

#line 55
                float scaleX_0 = float(_S1) / float(_S3);
                float scaleY_0 = float(_S2) / float(_S4);
                uint x0_0 = uint(floor(float(gx_0) * scaleX_0));

                uint y0_0 = uint(floor(float(gy_0) * scaleY_0));

                uint _S14 = max(min(uint(ceil(float(gx_0 + 1U) * scaleX_0)), _S1), x0_0 + 1U);
                uint _S15 = max(min(uint(ceil(float(gy_0 + 1U) * scaleY_0)), _S2), y0_0 + 1U);

#line 62
                m_0 = 0.0f;

#line 62
                uint sy_0 = y0_0;
                for(;;)
                {

#line 63
                    if(sy_0 < _S15)
                    {
                    }
                    else
                    {

#line 63
                        break;
                    }

#line 63
                    uint sx_0 = x0_0;

                    for(;;)
                    {

#line 65
                        if(sx_0 < _S14)
                        {
                        }
                        else
                        {

#line 65
                            break;
                        }
                        int3 _S16 = int3(int(sx_0), int(sy_0), int(0));

#line 67
                        float _S17 = max(m_0, (((&kernelContext_0)->srcDepth_0).read(vec<uint,2>(((_S16)).xy), uint(((_S16)).z)).x));

#line 65
                        uint _S18 = sx_0 + 1U;

#line 65
                        m_0 = _S17;

#line 65
                        sx_0 = _S18;

#line 65
                    }

#line 63
                    sy_0 = sy_0 + 1U;

#line 63
                }

#line 41
            }

#line 39
        }
        else
        {

#line 74
            uint _S19 = _S1 - 1U;

#line 74
            uint _S20 = min(gx_0 * 2U, _S19);
            uint _S21 = _S2 - 1U;

#line 75
            uint _S22 = min(gy_0 * 2U, _S21);


            int _S23 = int(_S20);

#line 78
            int _S24 = int(_S22);

#line 78
            int3 _S25 = int3(_S23, _S24, int(0));
            int _S26 = int(min(_S20 + 1U, _S19));

#line 79
            int3 _S27 = int3(_S26, _S24, int(0));
            int _S28 = int(min(_S22 + 1U, _S21));

#line 80
            int3 _S29 = int3(_S23, _S28, int(0));
            int3 _S30 = int3(_S26, _S28, int(0));

#line 81
            m_0 = max(max((((&kernelContext_0)->srcDepth_0).read(vec<uint,2>(((_S25)).xy), uint(((_S25)).z)).x), (((&kernelContext_0)->srcDepth_0).read(vec<uint,2>(((_S27)).xy), uint(((_S27)).z)).x)), max((((&kernelContext_0)->srcDepth_0).read(vec<uint,2>(((_S29)).xy), uint(((_S29)).z)).x), (((&kernelContext_0)->srcDepth_0).read(vec<uint,2>(((_S30)).xy), uint(((_S30)).z)).x)));

#line 39
        }

#line 84
        (&kernelContext_0)->dstMip0_0.write(float4(m_0, int(0), int(0), int(0)),uint2(gx_0, gy_0));

#line 37
    }
    else
    {

#line 37
        m_0 = 0.0f;

#line 37
    }

#line 87
    if(numMips_0 <= 1U)
    {

#line 88
        return;
    }

#line 88
    array<array<float, int(16)>, int(16)> threadgroup* _S31 = (&kernelContext_0)->sTile_0;

    (*_S31)[ly_0][lx_0] = m_0;
    threadgroup_barrier(mem_flags::mem_threadgroup);


    uint _S32 = max(_S3 >> 1U, 1U);
    uint _S33 = max(_S4 >> 1U, 1U);
    if(lx_0 < 8U)
    {

#line 96
        _S5 = ly_0 < 8U;

#line 96
    }
    else
    {

#line 96
        _S5 = false;

#line 96
    }

#line 96
    if(_S5)
    {
        uint x_0 = lx_0 * 2U;
        uint y_0 = ly_0 * 2U;

        uint _S34 = min(x_0 + 1U, 15U);

#line 100
        float _S35 = max(max((*(&kernelContext_0)->sTile_0)[y_0][x_0], (*(&kernelContext_0)->sTile_0)[y_0][_S34]), max((*(&kernelContext_0)->sTile_0)[min(y_0 + 1U, 15U)][x_0], (*(&kernelContext_0)->sTile_0)[min(y_0 + 1U, 15U)][_S34]));


        uint ox_0 = gid_0.x * 8U + lx_0;
        uint oy_0 = gid_0.y * 8U + ly_0;
        if(ox_0 < _S32)
        {

#line 105
            _S5 = oy_0 < _S33;

#line 105
        }
        else
        {

#line 105
            _S5 = false;

#line 105
        }

#line 105
        if(_S5)
        {

#line 106
            (&kernelContext_0)->dstMip1_0.write(float4(_S35, int(0), int(0), int(0)),uint2(ox_0, oy_0));

#line 105
        }

        (*_S31)[ly_0][lx_0] = _S35;

#line 96
    }

#line 109
    if(numMips_0 <= 2U)
    {

#line 110
        return;
    }

#line 111
    threadgroup_barrier(mem_flags::mem_threadgroup);


    uint _S36 = max(_S3 >> 2U, 1U);
    uint _S37 = max(_S4 >> 2U, 1U);
    if(lx_0 < 4U)
    {

#line 116
        _S5 = ly_0 < 4U;

#line 116
    }
    else
    {

#line 116
        _S5 = false;

#line 116
    }

#line 116
    if(_S5)
    {
        uint x_1 = lx_0 * 2U;
        uint y_1 = ly_0 * 2U;

        uint _S38 = x_1 + 1U;

#line 120
        float _S39 = max(max((*(&kernelContext_0)->sTile_0)[y_1][x_1], (*(&kernelContext_0)->sTile_0)[y_1][_S38]), max((*(&kernelContext_0)->sTile_0)[y_1 + 1U][x_1], (*(&kernelContext_0)->sTile_0)[y_1 + 1U][_S38]));


        uint ox_1 = gid_0.x * 4U + lx_0;
        uint oy_1 = gid_0.y * 4U + ly_0;
        if(ox_1 < _S36)
        {

#line 125
            _S5 = oy_1 < _S37;

#line 125
        }
        else
        {

#line 125
            _S5 = false;

#line 125
        }

#line 125
        if(_S5)
        {

#line 126
            (&kernelContext_0)->dstMip2_0.write(float4(_S39, int(0), int(0), int(0)),uint2(ox_1, oy_1));

#line 125
        }

        (*_S31)[ly_0][lx_0] = _S39;

#line 116
    }

#line 129
    if(numMips_0 <= 3U)
    {

#line 130
        return;
    }

#line 131
    threadgroup_barrier(mem_flags::mem_threadgroup);


    uint _S40 = max(_S3 >> 3U, 1U);
    uint _S41 = max(_S4 >> 3U, 1U);
    if(lx_0 < 2U)
    {

#line 136
        _S5 = ly_0 < 2U;

#line 136
    }
    else
    {

#line 136
        _S5 = false;

#line 136
    }

#line 136
    if(_S5)
    {
        uint x_2 = lx_0 * 2U;
        uint y_2 = ly_0 * 2U;

        uint _S42 = x_2 + 1U;

#line 140
        float _S43 = max(max((*(&kernelContext_0)->sTile_0)[y_2][x_2], (*(&kernelContext_0)->sTile_0)[y_2][_S42]), max((*(&kernelContext_0)->sTile_0)[y_2 + 1U][x_2], (*(&kernelContext_0)->sTile_0)[y_2 + 1U][_S42]));


        uint ox_2 = gid_0.x * 2U + lx_0;
        uint oy_2 = gid_0.y * 2U + ly_0;
        if(ox_2 < _S40)
        {

#line 145
            _S5 = oy_2 < _S41;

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
            (&kernelContext_0)->dstMip3_0.write(float4(_S43, int(0), int(0), int(0)),uint2(ox_2, oy_2));

#line 145
        }

        (*_S31)[ly_0][lx_0] = _S43;

#line 136
    }

#line 149
    if(numMips_0 <= 4U)
    {

#line 150
        return;
    }

#line 151
    threadgroup_barrier(mem_flags::mem_threadgroup);


    uint _S44 = max(_S3 >> 4U, 1U);
    uint _S45 = max(_S4 >> 4U, 1U);
    if(lx_0 == 0U)
    {

#line 156
        _S5 = ly_0 == 0U;

#line 156
    }
    else
    {

#line 156
        _S5 = false;

#line 156
    }

#line 156
    if(_S5)
    {
        float _S46 = max(max((*(&kernelContext_0)->sTile_0)[int(0)][int(0)], (*(&kernelContext_0)->sTile_0)[int(0)][int(1)]), max((*(&kernelContext_0)->sTile_0)[int(1)][int(0)], (*(&kernelContext_0)->sTile_0)[int(1)][int(1)]));


        uint _S47 = gid_0.x;

#line 161
        if(_S47 < _S44)
        {

#line 161
            _S5 = (gid_0.y) < _S45;

#line 161
        }
        else
        {

#line 161
            _S5 = false;

#line 161
        }

#line 161
        if(_S5)
        {

#line 162
            (&kernelContext_0)->dstMip4_0.write(float4(_S46, int(0), int(0), int(0)),uint2(_S47, gid_0.y));

#line 161
        }

#line 156
    }

#line 164
    return;
}

