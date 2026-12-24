// Aerion A3 Variance-Guided Edge-Avoiding A-Trous Wavelet Filter (2D Texture Edition).
// Uses separate per-lobe edge-stopping weights so Direct lighting keeps crisp textures/shadows
// while Indirect GI + GTAO denoise smoothly across bumped/textured surfaces without stopping on
// direct albedo or micro-bump contrast.

// Params (8 words):
// 0 width, 1 height, 2 step_size (1/2/4), 3 flags (bit 0: has_indirect),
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
StructuredBuffer<float> albedoDepth;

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
    bool hasIndirect = (params[3u] & 1u) != 0u;
    float phiColor = max(asfloat(params[4u]), 0.1);
    float phiDepth = max(asfloat(params[6u]), 1.0e-3);

    uint2 pId = ids.Load(int3(ip, 0));
    float4 pDir = inDirect.Load(int3(ip, 0));
    float4 pInd = hasIndirect ? inIndirect.Load(int3(ip, 0)) : float4(0.0);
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
    uint pIdx = tid.y * w + tid.x;
    float3 pAlb = float3(albedoDepth[4u * pIdx], albedoDepth[4u * pIdx + 1u], albedoDepth[4u * pIdx + 2u]);
    bool useDemod = max(pAlb.x, max(pAlb.y, pAlb.z)) > 0.03;
    float3 pDemod = useDemod ? max(pAlb, float3(0.05)) : float3(1.0);
    float3 pInvDemod = float3(1.0) / pDemod;
    float4 pDirIrr = float4(pDir.rgb * pInvDemod, pDir.a);
    float4 pIndIrr = hasIndirect ? float4(pInd.rgb * pInvDemod, pInd.a) : float4(0.0);
    float pDirL = lum(pDirIrr.rgb + pSpc.rgb);
    float pIndL = hasIndirect ? lum(pIndIrr.rgb) : 0.0;

    // 5-tap cross smoothed center variance estimate.
    float varSum = 0.5 * pMom.w;
    float varW = 0.5;
    static const int2 CROSS[4] = { int2(-1, 0), int2(1, 0), int2(0, -1), int2(0, 1) };
    for (uint k = 0u; k < 4u; k++)
    {
        int nx = clamp(ip.x + CROSS[k].x, 0, int(w) - 1);
        int ny = clamp(ip.y + CROSS[k].y, 0, int(h) - 1);
        uint2 nId = ids.Load(int3(nx, ny, 0));
        if (nId.x != pId.x || nId.y != pId.y)
            continue;
        varSum += 0.125 * inMoments.Load(int3(nx, ny, 0)).w;
        varW += 0.125;
    }
    float stdDev = sqrt(max(varSum / max(varW, 1.0e-5), 0.0));
    // Scale variance into demodulated irradiance space so edge-stopping matches albedo-free energy.
    float albLum = max(lum(pDemod), 0.15);
    float stdDevIrr = useDemod ? (stdDev / albLum) : stdDev;
    static const float LOG2_E = 1.44269504;
    float invDenomDir = LOG2_E / max(phiColor * stdDevIrr, 0.02 * pDirL + 1.0e-3);
    float invDenomInd = LOG2_E / max(phiColor * stdDevIrr * 1.65, 0.22 * pIndL + 0.06);
    float invDenomDepth = LOG2_E / max(phiDepth * pZ * float(step), 1.0e-4);

    static const float gw[3] = { 0.25, 0.5, 0.25 };
    // Pre-seed center tap (dx=0, dy=0, kBase=0.25) so the 3x3 loop only runs extra work on neighbors.
    float4 sumDir = 0.25 * pDirIrr;
    float4 sumSpc = 0.25 * pSpc;
    float4 sumInd = 0.25 * pIndIrr;
    float sumVar = 0.0625 * pMom.w;
    float wDirSum = 0.25;
    float wIndSum = 0.25;

    for (int dy = -1; dy <= 1; dy++)
    {
        int ny = ip.y + dy * step;
        if (ny < 0 || ny >= int(h))
            continue;
        for (int dx = -1; dx <= 1; dx++)
        {
            if (dx == 0 && dy == 0)
                continue;
            int nx = ip.x + dx * step;
            if (nx < 0 || nx >= int(w))
                continue;
            uint2 qId = ids.Load(int3(nx, ny, 0));
            if (qId.x != pId.x || qId.y != pId.y)
                continue;

            float4 qG = guide.Load(int3(nx, ny, 0));
            float nd = max(dot(pN, qG.xyz), 0.0);
            float nd2 = nd * nd;
            float nd4 = nd2 * nd2;
            float nd8 = nd4 * nd4;
            float wZ = exp2(-abs(pZ - qG.w) * invDenomDepth);
            float kBase = gw[dx + 1] * gw[dy + 1] * wZ;
            if (kBase * nd8 <= 1.0e-6)
                continue;

            float nd16 = nd8 * nd8;
            float nd32 = nd16 * nd16;
            float nd64 = nd32 * nd32;

            float3 qInvDemod = float3(1.0);
            if (useDemod)
            {
                uint qIdx = uint(ny) * w + uint(nx);
                float3 qAlb = float3(albedoDepth[4u * qIdx], albedoDepth[4u * qIdx + 1u], albedoDepth[4u * qIdx + 2u]);
                qInvDemod = float3(1.0) / max(qAlb, float3(0.05));
            }

            float4 qDir = inDirect.Load(int3(nx, ny, 0));
            float4 qDirIrr = float4(qDir.rgb * qInvDemod, qDir.a);
            float4 qSpc = inSpec.Load(int3(nx, ny, 0));
            float wD = kBase * nd64 * exp2(-abs(pDirL - lum(qDirIrr.rgb + qSpc.rgb)) * invDenomDir);
            if (wD > 1.0e-6)
            {
                sumDir += wD * qDirIrr;
                sumSpc += wD * qSpc;
                wDirSum += wD;
                sumVar += wD * wD * inMoments.Load(int3(nx, ny, 0)).w;
            }
            if (hasIndirect)
            {
                float4 qInd = inIndirect.Load(int3(nx, ny, 0));
                float4 qIndIrr = float4(qInd.rgb * qInvDemod, qInd.a);
                float wI = kBase * nd8 * exp2(-abs(pIndL - lum(qIndIrr.rgb)) * invDenomInd);
                if (wI > 1.0e-6)
                {
                    sumInd += wI * qIndIrr;
                    wIndSum += wI;
                }
            }
        }
    }

    float invD = 1.0 / max(wDirSum, 1.0e-6);
    float invI = 1.0 / max(wIndSum, 1.0e-6);
    float4 outD = sumDir * invD;
    outD.rgb *= pDemod;
    float4 outI = hasIndirect ? (sumInd * invI) : float4(0.0);
    outI.rgb *= pDemod;
    outDirect[tid.xy] = outD;
    outIndirect[tid.xy] = outI;
    outSpec[tid.xy] = sumSpc * invD;
    outMoments[tid.xy] = float4(pMom.xyz, sumVar * invD * invD);
}
