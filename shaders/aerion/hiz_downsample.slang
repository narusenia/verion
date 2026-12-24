// Aerion A5 Hi-Z Depth Pyramid conservative max-depth multi-mip downsample pass.
// Reduces up to 5 power-of-two mip levels per dispatch using groupshared memory (16x16 threads),
// cutting 1080p Hi-Z generation from 11 serial texture-barrier stalls down to 2 dispatches / 1 barrier.

// Params (8 words):
// 0 srcW, 1 srcH, 2 dst0W, 3 dst0H, 4 numMips (1..5), 5 isFirstPass (0/1), 6..7 pad.
StructuredBuffer<uint> params;
Texture2D<float> srcDepth;
RWTexture2D<float> dstMip0;
RWTexture2D<float> dstMip1;
RWTexture2D<float> dstMip2;
RWTexture2D<float> dstMip3;
RWTexture2D<float> dstMip4;

groupshared float sTile[16][16];

[shader("compute")]
[numthreads(16, 16, 1)]
void hiz_downsample(
    uint3 tid : SV_DispatchThreadID,
    uint3 ltid : SV_GroupThreadID,
    uint3 gid : SV_GroupID)
{
    uint srcW = max(params[0u], 1u);
    uint srcH = max(params[1u], 1u);
    uint dst0W = max(params[2u], 1u);
    uint dst0H = max(params[3u], 1u);
    uint numMips = params[4u];
    bool isFirst = params[5u] != 0u;

    uint gx = tid.x;
    uint gy = tid.y;
    uint lx = ltid.x;
    uint ly = ltid.y;

    float m = 0.0;
    if (gx < dst0W && gy < dst0H)
    {
        if (isFirst)
        {
            if (srcW == dst0W * 2u && srcH == dst0H * 2u)
            {
                uint sx0 = gx * 2u;
                uint sy0 = gy * 2u;
                float d00 = srcDepth.Load(int3(int(sx0), int(sy0), 0));
                float d10 = srcDepth.Load(int3(int(sx0 + 1u), int(sy0), 0));
                float d01 = srcDepth.Load(int3(int(sx0), int(sy0 + 1u), 0));
                float d11 = srcDepth.Load(int3(int(sx0 + 1u), int(sy0 + 1u), 0));
                m = max(max(d00, d10), max(d01, d11));
            }
            else
            {
                // Conservative footprint covering all source depth texels mapping into (gx, gy),
                // using float reciprocal scale to avoid per-thread integer division.
                float scaleX = float(srcW) / float(dst0W);
                float scaleY = float(srcH) / float(dst0H);
                uint x0 = uint(floor(float(gx) * scaleX));
                uint x1 = min(uint(ceil(float(gx + 1u) * scaleX)), srcW);
                uint y0 = uint(floor(float(gy) * scaleY));
                uint y1 = min(uint(ceil(float(gy + 1u) * scaleY)), srcH);
                x1 = max(x1, x0 + 1u);
                y1 = max(y1, y0 + 1u);
                for (uint sy = y0; sy < y1; sy++)
                {
                    for (uint sx = x0; sx < x1; sx++)
                    {
                        m = max(m, srcDepth.Load(int3(int(sx), int(sy), 0)));
                    }
                }
            }
        }
        else
        {
            uint sx0 = min(gx * 2u, srcW - 1u);
            uint sy0 = min(gy * 2u, srcH - 1u);
            uint sx1 = min(sx0 + 1u, srcW - 1u);
            uint sy1 = min(sy0 + 1u, srcH - 1u);
            float d00 = srcDepth.Load(int3(int(sx0), int(sy0), 0));
            float d10 = srcDepth.Load(int3(int(sx1), int(sy0), 0));
            float d01 = srcDepth.Load(int3(int(sx0), int(sy1), 0));
            float d11 = srcDepth.Load(int3(int(sx1), int(sy1), 0));
            m = max(max(d00, d10), max(d01, d11));
        }
        dstMip0[uint2(gx, gy)] = m;
    }

    if (numMips <= 1u)
        return;

    sTile[ly][lx] = m;
    GroupMemoryBarrierWithGroupSync();

    // Mip 1 (8x8 per group)
    uint w1 = max(dst0W >> 1u, 1u);
    uint h1 = max(dst0H >> 1u, 1u);
    if (lx < 8u && ly < 8u)
    {
        uint x = lx * 2u;
        uint y = ly * 2u;
        float v = max(
            max(sTile[y][x], sTile[y][min(x + 1u, 15u)]),
            max(sTile[min(y + 1u, 15u)][x], sTile[min(y + 1u, 15u)][min(x + 1u, 15u)]));
        uint ox = gid.x * 8u + lx;
        uint oy = gid.y * 8u + ly;
        if (ox < w1 && oy < h1)
            dstMip1[uint2(ox, oy)] = v;
        sTile[ly][lx] = v;
    }
    if (numMips <= 2u)
        return;
    GroupMemoryBarrierWithGroupSync();

    // Mip 2 (4x4 per group)
    uint w2 = max(dst0W >> 2u, 1u);
    uint h2 = max(dst0H >> 2u, 1u);
    if (lx < 4u && ly < 4u)
    {
        uint x = lx * 2u;
        uint y = ly * 2u;
        float v = max(
            max(sTile[y][x], sTile[y][x + 1u]),
            max(sTile[y + 1u][x], sTile[y + 1u][x + 1u]));
        uint ox = gid.x * 4u + lx;
        uint oy = gid.y * 4u + ly;
        if (ox < w2 && oy < h2)
            dstMip2[uint2(ox, oy)] = v;
        sTile[ly][lx] = v;
    }
    if (numMips <= 3u)
        return;
    GroupMemoryBarrierWithGroupSync();

    // Mip 3 (2x2 per group)
    uint w3 = max(dst0W >> 3u, 1u);
    uint h3 = max(dst0H >> 3u, 1u);
    if (lx < 2u && ly < 2u)
    {
        uint x = lx * 2u;
        uint y = ly * 2u;
        float v = max(
            max(sTile[y][x], sTile[y][x + 1u]),
            max(sTile[y + 1u][x], sTile[y + 1u][x + 1u]));
        uint ox = gid.x * 2u + lx;
        uint oy = gid.y * 2u + ly;
        if (ox < w3 && oy < h3)
            dstMip3[uint2(ox, oy)] = v;
        sTile[ly][lx] = v;
    }
    if (numMips <= 4u)
        return;
    GroupMemoryBarrierWithGroupSync();

    // Mip 4 (1x1 per group)
    uint w4 = max(dst0W >> 4u, 1u);
    uint h4 = max(dst0H >> 4u, 1u);
    if (lx == 0u && ly == 0u)
    {
        float v = max(
            max(sTile[0][0], sTile[0][1]),
            max(sTile[1][0], sTile[1][1]));
        if (gid.x < w4 && gid.y < h4)
            dstMip4[uint2(gid.x, gid.y)] = v;
    }
}
