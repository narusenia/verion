// Aerion A3 SVGF Temporal Reprojection & Log-Radiance Variance Clamping (2D Texture Edition).
// Operates exclusively on 2D tiled RGBA16Float / RGBA32Float / RG32Uint textures so Apple Silicon
// L1 texture caches and lossless compression run at full speed (< 0.5 ms @ 720p).

// Params (8 words):
// 0 width, 1 height, 2 has_history, 3 max_history, 4..7 pad.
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
float3 toLog(float3 c) { return log(1.0 + max(c, float3(0.0))); }
float3 fromLog(float3 y) { return max(exp(y) - 1.0, float3(0.0)); }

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

    float4 cDir = curDirect.Load(int3(ip, 0));
    float4 cInd = curIndirect.Load(int3(ip, 0));
    float4 cSpc = curSpec.Load(int3(ip, 0));
    float4 cGuide = curGuide.Load(int3(ip, 0));
    uint2 cId = curIds.Load(int3(ip, 0));

    float3 curTotal = cDir.rgb + cInd.rgb + cSpc.rgb;
    float curL = lum(curTotal);

    if (cId.x == 0u)
    {
        outDirect[tid.xy] = cDir;
        outIndirect[tid.xy] = cInd;
        outSpec[tid.xy] = cSpc;
        outMoments[tid.xy] = float4(curL, curL * curL, 1.0, 0.0);
        return;
    }

    // 3x3 same-object/material neighborhood moments in log-radiance space.
    float3 logM1 = float3(0.0);
    float3 logM2 = float3(0.0);
    float lM1 = 0.0;
    float lM2 = 0.0;
    float nCount = 0.0;
    for (int dy = -1; dy <= 1; dy++)
    {
        int ny = clamp(ip.y + dy, 0, int(h) - 1);
        for (int dx = -1; dx <= 1; dx++)
        {
            int nx = clamp(ip.x + dx, 0, int(w) - 1);
            uint2 nId = curIds.Load(int3(nx, ny, 0));
            if (nId.x != cId.x || nId.y != cId.y)
                continue;
            float3 d = curDirect.Load(int3(nx, ny, 0)).rgb
                + curIndirect.Load(int3(nx, ny, 0)).rgb
                + curSpec.Load(int3(nx, ny, 0)).rgb;
            float3 lc = toLog(d);
            float ll = lum(d);
            logM1 += lc;
            logM2 += lc * lc;
            lM1 += ll;
            lM2 += ll * ll;
            nCount += 1.0;
        }
    }
    nCount = max(nCount, 1.0);
    float3 logMean = logM1 / nCount;
    float3 logStd = sqrt(max(logM2 / nCount - logMean * logMean, float3(0.0)));
    float spatialVar = max(lM2 / nCount - (lM1 / nCount) * (lM1 / nCount), 0.0);

    bool valid = false;
    float4 hDir = cDir;
    float4 hInd = cInd;
    float4 hSpc = cSpc;
    float4 hMom = float4(curL, curL * curL, 0.0, 0.0);

    if (hasHistory)
    {
        float2 motion = float2(curMotion[2u * pixel], curMotion[2u * pixel + 1u]);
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
        float3 curN = cGuide.xyz;
        float curZ = cGuide.w;

        for (uint t = 0u; t < 4u; t++)
        {
            int px = x0 + off[t].x;
            int py = y0 + off[t].y;
            if (px < 0 || px >= int(w) || py < 0 || py >= int(h))
                continue;
            uint2 pId = prevIds.Load(int3(px, py, 0));
            if (pId.x != cId.x || pId.y != cId.y)
                continue;
            float4 pG = prevGuide.Load(int3(px, py, 0));
            if (dot(pG.xyz, curN) < 0.90)
                continue;
            if (abs(pG.w - curZ) > max(0.05 * curZ, 0.02))
                continue;
            float wt = bw[t];
            wSum += wt;
            accDir += wt * prevDirect.Load(int3(px, py, 0));
            accInd += wt * prevIndirect.Load(int3(px, py, 0));
            accSpc += wt * prevSpec.Load(int3(px, py, 0));
            accMom += wt * prevMoments.Load(int3(px, py, 0));
        }
        if (wSum > 1.0e-4)
        {
            float invW = 1.0 / wSum;
            hDir = accDir * invW;
            hInd = accInd * invW;
            hSpc = accSpc * invW;
            hMom = accMom * invW;
            valid = true;
        }
    }

    if (!valid)
    {
        outDirect[tid.xy] = cDir;
        outIndirect[tid.xy] = cInd;
        outSpec[tid.xy] = cSpc;
        outMoments[tid.xy] = float4(curL, curL * curL, 1.0, spatialVar);
        return;
    }

    // Clamp history total radiance in log-radiance space and scale lobes proportionally.
    float3 histTotal = hDir.rgb + hInd.rgb + hSpc.rgb;
    float3 logHist = toLog(histTotal);
    float3 pad = max(logStd * 1.75, float3(0.04));
    float3 clampedLog = clamp(logHist, logMean - pad, logMean + pad);
    float clampDelta = length(logHist - clampedLog);
    float3 clampedTotal = fromLog(clampedLog);
    float3 scale = clampedTotal / max(histTotal, float3(1.0e-5));
    if (histTotal.x <= 1.0e-5) scale.x = 1.0;
    if (histTotal.y <= 1.0e-5) scale.y = 1.0;
    if (histTotal.z <= 1.0e-5) scale.z = 1.0;
    hDir.rgb *= scale;
    hInd.rgb *= scale;
    hSpc.rgb *= scale;

    float newLen = min(hMom.z + 1.0, float(maxHistory));
    float minAlpha = 1.0 / float(maxHistory);
    float baseAlpha = max(1.0 / newLen, minAlpha);
    float alpha = clamp(baseAlpha + min(clampDelta * 0.65, 0.5), minAlpha, 0.85);

    float4 bDir = lerp(hDir, cDir, alpha);
    float4 bInd = lerp(hInd, cInd, alpha);
    float4 bSpc = lerp(hSpc, cSpc, alpha);
    float newM1 = lerp(hMom.x, curL, alpha);
    float newM2 = lerp(hMom.y, curL * curL, alpha);
    float var = newLen < 4.0 ? max(spatialVar, max(newM2 - newM1 * newM1, 0.0)) : max(newM2 - newM1 * newM1, 0.0);

    outDirect[tid.xy] = bDir;
    outIndirect[tid.xy] = bInd;
    outSpec[tid.xy] = bSpc;
    outMoments[tid.xy] = float4(newM1, newM2, newLen, var);
}
