// Aerion Fused Joint-Bilateral Upsample + GPU Stylization pass.
// Eliminates the 540 MB 1080p `hiLighting` write/read roundtrip in Stylized mode: bilaterally lifts
// denoised RGBA16F Direct / Indirect / Specular / Emissive lobes directly into registers, skips
// all lighting-slot reads on unstylized pixels, and samples only active light slots from low-res
// `lowLighting` (L2-resident) for stylized pixels using the exact `stylize_core.slang` evaluator.

// upParams (8 words):
// 0 outW, 1 outH, 2 lowW, 3 lowH, 4 slotMask, 5 flags (bit 0: hasIndirect, bit 1: hasEmitters), 6..7 pad.
StructuredBuffer<uint> upParams;
StructuredBuffer<uint> stylizeParams;
StructuredBuffer<float> lowLighting;
StructuredBuffer<float> normals;
StructuredBuffer<float> albedoDepth;
StructuredBuffer<uint> materialIds;
StructuredBuffer<uint> stylizeHeaders;
StructuredBuffer<uint> stylizeLayers;
StructuredBuffer<float> stylizeData;
StructuredBuffer<uint> stylizeTexInfo;
StructuredBuffer<float> stylizeTexels;
StructuredBuffer<uint> ambientSums;
RWStructuredBuffer<float> outColor;
StructuredBuffer<uint> objectIds;
StructuredBuffer<uint> instances;
StructuredBuffer<float> uvSdf;
StructuredBuffer<float> tangents;

Texture2D<float4> lowDirect;
Texture2D<float4> lowIndirect;
Texture2D<float4> lowSpec;
Texture2D<float4> lowEmissive;
Texture2D<float4> lowGuide;
Texture2D<uint2> lowIds;
Texture2D<float4> hiGuide;
Texture2D<uint2> hiIds;
Texture2D<float4> rcStylizeGuide; // (SH9 L1 dominant indirect dir.xyz, probe Bent Normal AO)

#include "../include/stylize_core.slang"

void loadLowSlots(uint lo, float visAlpha, uint slotMask, out StySlots sl)
{
    for (uint s = 0u; s < LIGHT_SLOTS; s++)
    {
        sl.u[s] = float3(0.0);
        sl.resp[s] = 0.0;
        sl.s[s] = float3(0.0);
        sl.dir[s] = float3(0.0);
        sl.lit[s] = 0.0;
    }
    float visTot = lowLighting[lo + 16u];
    float rawVisLit = lowLighting[lo + 15u];
    float rawRatio = visTot > 1.0e-6 ? clamp(rawVisLit / visTot, 0.0, 1.0) : 1.0;
    bool rescale = rawRatio > 1.0e-4;
    float visScale = rescale ? clamp(visAlpha / rawRatio, 0.0, 4.0) : 1.0;

    for (uint s = 0u; s < LIGHT_SLOTS; s++)
    {
        if ((slotMask & (1u << s)) == 0u)
            continue;
        uint so = lo + 17u + SLOT_WORDS * s;
        sl.u[s] = float3(lowLighting[so], lowLighting[so + 1u], lowLighting[so + 2u]);
        float lu = lowLighting[so + 3u];
        float s4 = lowLighting[so + 4u];
        if (rescale)
            s4 = clamp(s4 * visScale, 0.0, lu);
        sl.resp[s] = lu > 0.0 ? (s4 / lu) : 0.0;
        float3 sp = float3(lowLighting[so + 5u], lowLighting[so + 6u], lowLighting[so + 7u]);
        sl.s[s] = sp;
        float wd = lu + styLum(sp);
        if (wd > 0.0)
        {
            float invWd = 1.0 / wd;
            sl.dir[s] = float3(lowLighting[so + 8u], lowLighting[so + 9u], lowLighting[so + 10u]) * invWd;
            float s11 = lowLighting[so + 11u];
            if (rescale)
                s11 *= visScale;
            sl.lit[s] = s11 * invWd;
        }
    }
}

[shader("compute")]
[numthreads(8, 8, 1)]
void upsample_stylize(uint3 tid : SV_DispatchThreadID)
{
    uint outW = upParams[0u];
    uint outH = upParams[1u];
    if (tid.x >= outW || tid.y >= outH)
        return;

    uint lowW = upParams[2u];
    uint lowH = upParams[3u];
    uint slotMask = upParams[4u];
    bool hasIndirect = (upParams[5u] & 1u) != 0u;
    bool hasEmitters = (upParams[5u] & 2u) != 0u;
    uint hiPx = tid.y * outW + tid.x;
    int2 hip = int2(tid.xy);

    float4 fDir;
    float4 fInd;
    float4 fSpc;
    float3 em;
    uint loIdx;

    if (outW == lowW && outH == lowH)
    {
        fDir = lowDirect.Load(int3(hip, 0));
        fInd = hasIndirect ? lowIndirect.Load(int3(hip, 0)) : float4(0.0);
        fSpc = lowSpec.Load(int3(hip, 0));
        em = lowEmissive.Load(int3(hip, 0)).rgb;
        loIdx = hiPx;
    }
    else
    {
        uint2 hiId = hiIds.Load(int3(hip, 0));
        if (hiId.x == 0u)
        {
            int2 lc = int2(
                min((tid.x * lowW) / outW, lowW - 1u),
                min((tid.y * lowH) / outH, lowH - 1u));
            float3 skyEm = lowEmissive.Load(int3(lc, 0)).rgb;
            outColor[3u * hiPx] = skyEm.x;
            outColor[3u * hiPx + 1u] = skyEm.y;
            outColor[3u * hiPx + 2u] = skyEm.z;
            return;
        }

        float4 hiG = hiGuide.Load(int3(hip, 0));
        float3 hiN = hiG.xyz;
        float hiZ = hiG.w;

        float2 lowCoord = float2(
            (float(tid.x) + 0.5) * float(lowW) / float(outW) - 0.5,
            (float(tid.y) + 0.5) * float(lowH) / float(outH) - 0.5);
        int x0 = int(floor(lowCoord.x));
        int y0 = int(floor(lowCoord.y));
        float fx = saturate(lowCoord.x - float(x0));
        float fy = saturate(lowCoord.y - float(y0));

        float bw[4] = {
            (1.0 - fx) * (1.0 - fy),
            fx * (1.0 - fy),
            (1.0 - fx) * fy,
            fx * fy
        };
        int2 off[4] = { int2(0, 0), int2(1, 0), int2(0, 1), int2(1, 1) };

        float4 sumDir = float4(0.0);
        float4 sumInd = float4(0.0);
        float4 sumSpc = float4(0.0);
        float3 sumEm = float3(0.0);
        float wSum = 0.0;

        int2 bestCoord = int2(
            clamp(int(round(lowCoord.x)), 0, int(lowW) - 1),
            clamp(int(round(lowCoord.y)), 0, int(lowH) - 1));
        float bestScore = -1.0;

        static const float LOG2_E = 1.44269504;
        float invDepth = LOG2_E / max(0.05 * hiZ, 1.0e-3);
        float invZNorm = 1.0 / max(hiZ, 1.0);

        for (uint t = 0u; t < 4u; t++)
        {
            int lx = clamp(x0 + off[t].x, 0, int(lowW) - 1);
            int ly = clamp(y0 + off[t].y, 0, int(lowH) - 1);
            int2 lc = int2(lx, ly);
            uint2 loId = lowIds.Load(int3(lc, 0));
            float4 loG = lowGuide.Load(int3(lc, 0));
            float nd = max(dot(hiN, loG.xyz), 0.0);

            float wt = 0.0;
            if (loId.x == hiId.x && loId.y == hiId.y)
            {
                float nd2 = nd * nd;
                float nd4 = nd2 * nd2;
                float nd8 = nd4 * nd4;
                float nd16 = nd8 * nd8;
                float wN = nd16 * nd16;
                float wZ = exp2(-abs(hiZ - loG.w) * invDepth);
                wt = bw[t] * wN * wZ;
            }
            if (wt > 1.0e-6)
            {
                wSum += wt;
                sumDir += wt * lowDirect.Load(int3(lc, 0));
                if (hasIndirect)
                    sumInd += wt * lowIndirect.Load(int3(lc, 0));
                sumSpc += wt * lowSpec.Load(int3(lc, 0));
                if (hasEmitters)
                    sumEm += wt * lowEmissive.Load(int3(lc, 0)).rgb;
            }

            float score = (loId.x == hiId.x ? 2.0 : 0.0)
                + (loId.y == hiId.y ? 1.0 : 0.0)
                + nd * 0.5
                - abs(hiZ - loG.w) * invZNorm;
            if (score > bestScore)
            {
                bestScore = score;
                bestCoord = lc;
            }
        }

        if (wSum > 1.0e-5)
        {
            float invW = 1.0 / wSum;
            fDir = sumDir * invW;
            fInd = hasIndirect ? (sumInd * invW) : float4(0.0);
            fSpc = sumSpc * invW;
            em = sumEm * invW;
        }
        else
        {
            fDir = lowDirect.Load(int3(bestCoord, 0));
            fInd = hasIndirect ? lowIndirect.Load(int3(bestCoord, 0)) : float4(0.0);
            fSpc = lowSpec.Load(int3(bestCoord, 0));
            em = hasEmitters ? lowEmissive.Load(int3(bestCoord, 0)).rgb : float3(0.0);
        }
        loIdx = uint(bestCoord.y) * lowW + uint(bestCoord.x);
    }

    uint matId = materialIds[hiPx];
    if (matId == 0u || matId > stylizeParams[21u])
    {
        float3 tot = fDir.rgb + fInd.rgb + fSpc.rgb + em;
        outColor[3u * hiPx] = tot.x;
        outColor[3u * hiPx + 1u] = tot.y;
        outColor[3u * hiPx + 2u] = tot.z;
        return;
    }

    uint ho = (matId - 1u) * HEADER_WORDS;
    uint layerFlags = stylizeHeaders[ho + 18u];
    if ((layerFlags & FLAG_ACTIVE) == 0u)
    {
        float3 tot = fDir.rgb + fInd.rgb + fSpc.rgb + em;
        outColor[3u * hiPx] = tot.x;
        outColor[3u * hiPx + 1u] = tot.y;
        outColor[3u * hiPx + 2u] = tot.z;
        return;
    }

    StySlots sl;
    if ((layerFlags & FLAG_SLOTS) != 0u)
    {
        loadLowSlots(loIdx * LIGHTING_STRIDE, fDir.a, slotMask, sl);
    }
    else
    {
        for (uint s = 0u; s < LIGHT_SLOTS; s++)
        {
            sl.u[s] = float3(0.0);
            sl.resp[s] = 0.0;
            sl.s[s] = float3(0.0);
            sl.dir[s] = float3(0.0);
            sl.lit[s] = 0.0;
        }
    }

    bool hasRcGuide = (upParams[5u] & 4u) != 0u;
    int2 bestCoordForGuide = int2(
        clamp(int(floor((float(tid.x) + 0.5) * float(lowW) / float(outW))), 0, int(lowW) - 1),
        clamp(int(floor((float(tid.y) + 0.5) * float(lowH) / float(outH))), 0, int(lowH) - 1));
    float4 rcDomDirBent = hasRcGuide
        ? rcStylizeGuide.Load(int3(bestCoordForGuide, 0))
        : float4(0.0, 0.0, 0.0, 1.0);

    float3 fin = evalStylizePixel(
        tid.xy, outW, outH, hiPx, matId, layerFlags, slotMask,
        fDir.rgb, fInd.rgb, fSpc.rgb, float3(0.0), em, sl, rcDomDirBent);
    outColor[3u * hiPx] = fin.x;
    outColor[3u * hiPx + 1u] = fin.y;
    outColor[3u * hiPx + 2u] = fin.z;
}
