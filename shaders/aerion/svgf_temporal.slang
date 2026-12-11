// Aerion A3 SVGF Temporal Reprojection & Per-Lobe Variance Clamping (2D Texture Edition).
// Clamps Direct, Indirect GI, and Specular independently via fast per-lobe neighborhood bounds
// so Indirect GI accumulates smoothly over 32 frames while Specular reflections clamp tightly
// and decay rapidly under camera motion (no ghosting).

// Params (8 words):
// 0 width, 1 height, 2 has_history, 3 max_history, 4 static_frame, 5 has_indirect, 6..7 pad.
StructuredBuffer<uint> params;
StructuredBuffer<float> curMotion;

Texture2D<float4> curDirect;   // (directDiffuse.rgb, visRatio)
Texture2D<float4> curIndirect; // (indirectDiffuse.rgb, 0)
Texture2D<float4> curSpec;     // (specular.rgb, 0)
Texture2D<float4> curGuide;    // (normal.xyz, depth)
Texture2D<uint2> curIds;       // (objectId, materialId)

Texture2D<float4> prevDirect;
Texture2D<float4> prevIndirect;
Texture2D<float4> prevSpec;
Texture2D<float4> prevMoments; // (m1, m2, historyLen, variance)
Texture2D<float4> prevGuide;
Texture2D<uint2> prevIds;

RWTexture2D<float4> outDirect;
RWTexture2D<float4> outIndirect;
RWTexture2D<float4> outSpec;
RWTexture2D<float4> outMoments;

float lum(float3 c) { return dot(c, float3(0.2126, 0.7152, 0.0722)); }

[shader("compute")]
[numthreads(8, 8, 1)]
void svgf_temporal(uint3 tid : SV_DispatchThreadID)
{
    uint w = params[0u];
    uint h = params[1u];
    if (tid.x >= w || tid.y >= h)
        return;

    int2 ip = int2(tid.xy);
    uint pixel = tid.y * w + tid.x;
    bool hasHistory = (params[2u] != 0u);
    uint maxHistory = max(params[3u], 1u);
    bool staticFrame = (params[4u] != 0u);
    bool hasIndirect = (params[5u] != 0u);

    uint2 cId = curIds.Load(int3(ip, 0));
    float4 cDir = curDirect.Load(int3(ip, 0));
    float4 cInd = hasIndirect ? curIndirect.Load(int3(ip, 0)) : float4(0.0);
    float4 cSpc = curSpec.Load(int3(ip, 0));

    float curL = lum(cDir.rgb + cInd.rgb + cSpc.rgb);

    if (cId.x == 0u)
    {
        outDirect[tid.xy] = cDir;
        outIndirect[tid.xy] = cInd;
        outSpec[tid.xy] = cSpc;
        outMoments[tid.xy] = float4(curL, curL * curL, 1.0, 0.0);
        return;
    }

    float4 cGuide = curGuide.Load(int3(ip, 0));
    bool valid = false;
    float4 hDir = cDir;
    float4 hInd = cInd;
    float4 hSpc = cSpc;
    float4 hMom = float4(curL, curL * curL, 0.0, 0.0);
    float motionSpeed = 0.0;

    if (hasHistory)
    {
        float3 curN = cGuide.xyz;
        float curZ = cGuide.w;
        if (staticFrame)
        {
            uint2 pId = prevIds.Load(int3(ip, 0));
            if (pId.x == cId.x && pId.y == cId.y)
            {
                float4 pG = prevGuide.Load(int3(ip, 0));
                if (dot(pG.xyz, curN) >= 0.80 && abs(pG.w - curZ) <= max(0.05 * curZ, 0.02))
                {
                    hDir = prevDirect.Load(int3(ip, 0));
                    if (hasIndirect)
                        hInd = prevIndirect.Load(int3(ip, 0));
                    hSpc = prevSpec.Load(int3(ip, 0));
                    hMom = prevMoments.Load(int3(ip, 0));
                    valid = true;
                }
            }
        }
        else
        {
            float2 motion = float2(curMotion[2u * pixel], curMotion[2u * pixel + 1u]);
            motionSpeed = length(motion);
            float2 prevPx = float2(float(tid.x) + 0.5, float(tid.y) + 0.5) + motion;
            float2 f = prevPx - float2(0.5, 0.5);
            int x0 = int(floor(f.x));
            int y0 = int(floor(f.y));
            float fx = f.x - float(x0);
            float fy = f.y - float(y0);

            float bw[4] = {
                (1.0 - fx) * (1.0 - fy),
                fx * (1.0 - fy),
                (1.0 - fx) * fy,
                fx * fy
            };
            int2 off[4] = { int2(0, 0), int2(1, 0), int2(0, 1), int2(1, 1) };

            float4 accDir = float4(0.0);
            float4 accInd = float4(0.0);
            float4 accSpc = float4(0.0);
            float4 accMom = float4(0.0);
            float wSum = 0.0;

            for (uint t = 0u; t < 4u; t++)
            {
                float wt = bw[t];
                if (wt <= 1.0e-5)
                    continue;
                int px = x0 + off[t].x;
                int py = y0 + off[t].y;
                if (px < 0 || px >= int(w) || py < 0 || py >= int(h))
                    continue;
                uint2 pId = prevIds.Load(int3(px, py, 0));
                if (pId.x != cId.x || pId.y != cId.y)
                    continue;
                float4 pG = prevGuide.Load(int3(px, py, 0));
                if (dot(pG.xyz, curN) < 0.80)
                    continue;
                if (abs(pG.w - curZ) > max(0.05 * curZ, 0.02))
                    continue;
                wSum += wt;
                accDir += wt * prevDirect.Load(int3(px, py, 0));
                if (hasIndirect)
                    accInd += wt * prevIndirect.Load(int3(px, py, 0));
                accSpc += wt * prevSpec.Load(int3(px, py, 0));
                accMom += wt * prevMoments.Load(int3(px, py, 0));
            }
            if (wSum > 1.0e-4)
            {
                float invW = 1.0 / wSum;
                hDir = accDir * invW;
                if (hasIndirect)
                    hInd = accInd * invW;
                hSpc = accSpc * invW;
                hMom = accMom * invW;
                valid = true;
            }
        }
    }

    // 5-tap cross same-object/material neighborhood bounds per lobe (zero transcendentals).
    float3 dirLo = cDir.rgb, dirHi = cDir.rgb;
    float3 indLo = cInd.rgb, indHi = cInd.rgb;
    float3 spcLo = cSpc.rgb, spcHi = cSpc.rgb;
    float lM1 = curL, lM2 = curL * curL;
    float nCount = 1.0;

    static const int2 CROSS[4] = { int2(-1, 0), int2(1, 0), int2(0, -1), int2(0, 1) };
    for (uint k = 0u; k < 4u; k++)
    {
        int nx = clamp(ip.x + CROSS[k].x, 0, int(w) - 1);
        int ny = clamp(ip.y + CROSS[k].y, 0, int(h) - 1);
        uint2 nId = curIds.Load(int3(nx, ny, 0));
        if (nId.x != cId.x || nId.y != cId.y)
            continue;
        float3 nD = curDirect.Load(int3(nx, ny, 0)).rgb;
        float3 nI = hasIndirect ? curIndirect.Load(int3(nx, ny, 0)).rgb : float3(0.0);
        float3 nS = curSpec.Load(int3(nx, ny, 0)).rgb;
        dirLo = min(dirLo, nD); dirHi = max(dirHi, nD);
        if (hasIndirect)
        {
            indLo = min(indLo, nI); indHi = max(indHi, nI);
        }
        spcLo = min(spcLo, nS); spcHi = max(spcHi, nS);
        float ll = lum(nD + nI + nS);
        lM1 += ll;
        lM2 += ll * ll;
        nCount += 1.0;
    }
    float invN = 1.0 / nCount;
    float spatialVar = max(lM2 * invN - (lM1 * invN) * (lM1 * invN), 0.0);

    if (!valid)
    {
        outDirect[tid.xy] = cDir;
        outIndirect[tid.xy] = cInd;
        outSpec[tid.xy] = cSpc;
        outMoments[tid.xy] = float4(curL, curL * curL, 1.0, spatialVar);
        return;
    }

    // Per-lobe neighborhood clamping:
    // - Direct: crisp clamping to prevent shadow ghosting.
    // - Indirect GI: generous band so 1-spp GI/GTAO converges cleanly without dropping history.
    // - Specular: tight clamping + velocity boost so reflections never leave trails after rapid camera swings.
    float3 dirPad = (dirHi - dirLo) * 0.55 + max(dirHi * 0.08, float3(0.03));
    float3 dirClamped = clamp(hDir.rgb, max(dirLo - dirPad, float3(0.0)), dirHi + dirPad);
    float dirDelta = length(hDir.rgb - dirClamped) / max(lum(dirHi) + 0.25, 0.25);
    hDir.rgb = dirClamped;

    float indDelta = 0.0;
    if (hasIndirect)
    {
        float3 indPad = (indHi - indLo) * 1.15 + max(indHi * 0.18, float3(0.08));
        float3 indClamped = clamp(hInd.rgb, max(indLo - indPad, float3(0.0)), indHi + indPad);
        indDelta = length(hInd.rgb - indClamped) / max(lum(indHi) + 0.25, 0.25);
        hInd.rgb = indClamped;
    }

    float3 spcPad = (spcHi - spcLo) * 0.20 + max(spcHi * 0.04, float3(0.015));
    float3 spcClamped = clamp(hSpc.rgb, max(spcLo - spcPad, float3(0.0)), spcHi + spcPad);
    float spcDelta = length(hSpc.rgb - spcClamped) / max(lum(spcHi) + 0.25, 0.25);
    hSpc.rgb = spcClamped;

    // Decay effective history length under fast motion so stopping never retains stale trails.
    float motionCap = motionSpeed > 1.0 ? max(2.0, float(maxHistory) / (1.0 + motionSpeed * 0.45)) : float(maxHistory);
    float newLen = min(hMom.z + 1.0, motionCap);
    float minAlpha = 1.0 / float(maxHistory);
    float baseAlpha = max(1.0 / max(newLen, 1.0), minAlpha);

    float dirAlpha = clamp(baseAlpha + min(dirDelta * 0.50, 0.55), minAlpha, 0.85);
    float indAlpha = clamp(baseAlpha + min(indDelta * 0.25, 0.35), minAlpha, 0.75);
    float motionBoost = clamp((motionSpeed - 0.75) * 0.14, 0.0, 0.65);
    float spcAlpha = clamp(baseAlpha + min(spcDelta * 0.65 + motionBoost, 0.78), minAlpha, 0.92);

    float4 bDir = lerp(hDir, cDir, dirAlpha);
    float4 bInd = hasIndirect ? lerp(hInd, cInd, indAlpha) : float4(0.0);
    float4 bSpc = lerp(hSpc, cSpc, spcAlpha);
    float momAlpha = max(dirAlpha, indAlpha);
    float newM1 = lerp(hMom.x, curL, momAlpha);
    float newM2 = lerp(hMom.y, curL * curL, momAlpha);
    float var = newLen < 6.0 ? max(spatialVar, max(newM2 - newM1 * newM1, 0.0)) : max(newM2 - newM1 * newM1, 0.0);

    outDirect[tid.xy] = bDir;
    outIndirect[tid.xy] = bInd;
    outSpec[tid.xy] = bSpc;
    outMoments[tid.xy] = float4(newM1, newM2, newLen, var);
}
