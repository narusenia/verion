// Aerion A5 Hi-Z Depth Pyramid conservative 2x2 max-depth downsample pass.
// Aerion uses standard [0, 1] depth (0 = near, 1 = far, LessEqual), so each mip stores the
// maximum (farthest) depth of its 2x2 (or 3x3 on odd dimensions) footprint.

// Params (4 words): 0 dstW, 1 dstH, 2 srcW, 3 srcH.
StructuredBuffer<uint> params;
Texture2D<float> srcDepth;
RWTexture2D<float> dstDepth;

[shader("compute")]
[numthreads(8, 8, 1)]
void hiz_downsample(uint3 tid : SV_DispatchThreadID)
{
    uint dstW = params[0u];
    uint dstH = params[1u];
    if (tid.x >= dstW || tid.y >= dstH)
        return;

    uint srcW = max(params[2u], 1u);
    uint srcH = max(params[3u], 1u);
    uint sx = min(tid.x * 2u, srcW - 1u);
    uint sy = min(tid.y * 2u, srcH - 1u);
    uint sx1 = min(sx + 1u, srcW - 1u);
    uint sy1 = min(sy + 1u, srcH - 1u);

    float d00 = srcDepth.Load(int3(int(sx), int(sy), 0));
    float d10 = srcDepth.Load(int3(int(sx1), int(sy), 0));
    float d01 = srcDepth.Load(int3(int(sx), int(sy1), 0));
    float d11 = srcDepth.Load(int3(int(sx1), int(sy1), 0));
    float m = max(max(d00, d10), max(d01, d11));

    // Conservative extra taps when downsampling an odd dimension so far edge pixels are never lost.
    bool oddX = (srcW > dstW * 2u);
    bool oddY = (srcH > dstH * 2u);
    if (oddX)
    {
        uint sx2 = min(sx + 2u, srcW - 1u);
        m = max(m, max(srcDepth.Load(int3(int(sx2), int(sy), 0)), srcDepth.Load(int3(int(sx2), int(sy1), 0))));
    }
    if (oddY)
    {
        uint sy2 = min(sy + 2u, srcH - 1u);
        m = max(m, max(srcDepth.Load(int3(int(sx), int(sy2), 0)), srcDepth.Load(int3(int(sx1), int(sy2), 0))));
        if (oddX)
        {
            uint sx2 = min(sx + 2u, srcW - 1u);
            m = max(m, srcDepth.Load(int3(int(sx2), int(sy2), 0)));
        }
    }

    dstDepth[tid.xy] = m;
}
