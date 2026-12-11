// Aerion A3 Variance-Guided Edge-Avoiding A-Trous Wavelet Filter (2D Texture Edition).
// Filters compact RGBA16Float Direct / Indirect / Specular textures using 2D tiled L1 cache.

// Params (8 words):
// 0 width, 1 height, 2 step_size (1/2/4), 3 pad,
// 4 phi_color [f32], 5 phi_normal [f32], 6 phi_depth [f32], 7 pad.
StructuredBuffer<uint> params;

Texture2D<float4> inDirect;
Texture2D<float4> inIndirect;
Texture2D<float4> inSpec;
Texture2D<float4> inMoments;
Texture2D<float4> guide; // (normal.xyz, depth)
Texture2D<uint2> ids;    // (objectId, materialId)

RWTexture2D<float4> outDirect;
RWTexture2D<float4> outIndirect;
RWTexture2D<float4> outSpec;
RWTexture2D<float4> outMoments;

float lum(float3 c) { return dot(c, float3(0.2126, 0.7152, 0.0722)); }

[shader("compute")]
[numthreads(8, 8, 1)]
void svgf_atrous(uint3 tid : SV_DispatchThreadID)
{
    uint w = params[0u];
    uint h = params[1u];
    if (tid.x >= w || tid.y >= h)
        return;

    int2 ip = int2(tid.xy);
    int step = int(max(params[2u], 1u));
    float phiColor = max(asfloat(params[4u]), 0.1);
    float phiNormal = max(asfloat(params[5u]), 1.0);
    float phiDepth = max(asfloat(params[6u]), 1.0e-3);

    uint2 pId = ids.Load(int3(ip, 0));
    float4 pDir = inDirect.Load(int3(ip, 0));
    float4 pInd = inIndirect.Load(int3(ip, 0));
    float4 pSpc = inSpec.Load(int3(ip, 0));
    float4 pMom = inMoments.Load(int3(ip, 0));

    if (pId.x == 0u)
    {
        outDirect[tid.xy] = pDir;
        outIndirect[tid.xy] = pInd;
        outSpec[tid.xy] = pSpc;
        outMoments[tid.xy] = pMom;
        return;
    }

    float4 pG = guide.Load(int3(ip, 0));
    float3 pN = pG.xyz;
    float pZ = pG.w;
    float pLum = lum(pDir.rgb + pInd.rgb + pSpc.rgb);

    // 3x3 smoothed center variance estimate.
    float varSum = 0.0;
    float varW = 0.0;
    static const float gw[3] = { 0.25, 0.5, 0.25 };
    for (int dy = -1; dy <= 1; dy++)
    {
        int ny = clamp(ip.y + dy, 0, int(h) - 1);
        for (int dx = -1; dx <= 1; dx++)
        {
            int nx = clamp(ip.x + dx, 0, int(w) - 1);
            uint2 nId = ids.Load(int3(nx, ny, 0));
            if (nId.x != pId.x || nId.y != pId.y)
                continue;
            float kw = gw[dx + 1] * gw[dy + 1];
            varSum += kw * inMoments.Load(int3(nx, ny, 0)).w;
            varW += kw;
        }
    }
    float stdDev = sqrt(max(varSum / max(varW, 1.0e-5), 0.0));
    float denomColor = phiColor * stdDev + 1.0e-4;
    float denomDepth = max(phiDepth * pZ * float(step), 1.0e-4);

    float4 sumDir = float4(0.0);
    float4 sumInd = float4(0.0);
    float4 sumSpc = float4(0.0);
    float sumVar = 0.0;
    float sumW = 0.0;

    for (int dy = -1; dy <= 1; dy++)
    {
        int ny = ip.y + dy * step;
        if (ny < 0 || ny >= int(h))
            continue;
        for (int dx = -1; dx <= 1; dx++)
        {
            int nx = ip.x + dx * step;
            if (nx < 0 || nx >= int(w))
                continue;
            uint2 qId = ids.Load(int3(nx, ny, 0));
            if (qId.x != pId.x || qId.y != pId.y)
                continue;

            float4 qDir = inDirect.Load(int3(nx, ny, 0));
            float4 qInd = inIndirect.Load(int3(nx, ny, 0));
            float4 qSpc = inSpec.Load(int3(nx, ny, 0));
            float wt = gw[dx + 1] * gw[dy + 1];
            if (dx != 0 || dy != 0)
            {
                float4 qG = guide.Load(int3(nx, ny, 0));
                float wN = pow(max(dot(pN, qG.xyz), 0.0), phiNormal);
                float wZ = exp(-abs(pZ - qG.w) / denomDepth);
                float wL = exp(-abs(pLum - lum(qDir.rgb + qInd.rgb + qSpc.rgb)) / denomColor);
                wt *= wN * wZ * wL;
            }
            if (wt <= 1.0e-6)
                continue;

            sumDir += wt * qDir;
            sumInd += wt * qInd;
            sumSpc += wt * qSpc;
            sumVar += wt * wt * inMoments.Load(int3(nx, ny, 0)).w;
            sumW += wt;
        }
    }

    float invW = 1.0 / max(sumW, 1.0e-6);
    outDirect[tid.xy] = sumDir * invW;
    outIndirect[tid.xy] = sumInd * invW;
    outSpec[tid.xy] = sumSpc * invW;
    outMoments[tid.xy] = float4(pMom.xyz, sumVar * invW * invW);
}
