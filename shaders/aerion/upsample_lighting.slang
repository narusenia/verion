// Aerion A3 Joint-Bilateral Lighting Upsample & Merge pass.
// Reads filtered 2D RGBA16Float Direct / Indirect / Specular + Emissive textures at internal
// resolution, bilaterally lifts them onto native resolution using native G-Buffer guides, and
// writes native beauty + (when stylized) Verion-compatible 65-float LightingAovs.

static const uint LIGHTING_STRIDE = 65u;

// Params (8 words):
// 0 outW, 1 outH, 2 lowW, 3 lowH, 4 write_lighting, 5 active_slot_mask, 6 skip_beauty,
// 7 flags (bit 0: has_indirect, bit 1: has_emitters).
StructuredBuffer<uint> params;
StructuredBuffer<float> lowLighting;
StructuredBuffer<float> lowAlbedoDepth;
StructuredBuffer<float> hiAlbedoDepth;

Texture2D<float4> lowDirect;
Texture2D<float4> lowIndirect;
Texture2D<float4> lowSpec;
Texture2D<float4> lowEmissive;
Texture2D<float4> lowGuide;
Texture2D<uint2> lowIds;

Texture2D<float4> hiGuide;
Texture2D<uint2> hiIds;

RWStructuredBuffer<float> hiBeauty;
RWStructuredBuffer<float> hiLighting;

[shader("compute")]
[numthreads(8, 8, 1)]
void upsample_lighting(uint3 tid : SV_DispatchThreadID)
{
    uint outW = params[0u];
    uint outH = params[1u];
    if (tid.x >= outW || tid.y >= outH)
        return;

    uint lowW = params[2u];
    uint lowH = params[3u];
    bool writeLighting = (params[4u] != 0u);
    uint slotMask = params[5u];
    bool writeBeauty = (params[6u] == 0u);
    bool hasIndirect = (params[7u] & 1u) != 0u;
    bool hasEmitters = (params[7u] & 2u) != 0u;
    uint hiPx = tid.y * outW + tid.x;
    int2 hip = int2(tid.xy);

    // Fast path: 1:1 native resolution — patch denoised radiance in-place into hiLighting
    // (which aliases lowLighting), avoiding a 540 MB full-table copy.
    if (outW == lowW && outH == lowH)
    {
        float4 fDir = lowDirect.Load(int3(hip, 0));
        float4 fInd = hasIndirect ? lowIndirect.Load(int3(hip, 0)) : float4(0.0);
        float4 fSpc = lowSpec.Load(int3(hip, 0));
        float3 em = lowEmissive.Load(int3(hip, 0)).rgb;
        float3 tot = fDir.rgb + fInd.rgb + fSpc.rgb + em;
        if (writeBeauty)
        {
            hiBeauty[3u * hiPx] = tot.x;
            hiBeauty[3u * hiPx + 1u] = tot.y;
            hiBeauty[3u * hiPx + 2u] = tot.z;
        }
        if (writeLighting && hiIds.Load(int3(hip, 0)).x != 0u)
        {
            uint lo = LIGHTING_STRIDE * hiPx;
            hiLighting[lo] = fDir.x;
            hiLighting[lo + 1u] = fDir.y;
            hiLighting[lo + 2u] = fDir.z;
            hiLighting[lo + 3u] = fInd.x;
            hiLighting[lo + 4u] = fInd.y;
            hiLighting[lo + 5u] = fInd.z;
            hiLighting[lo + 6u] = fSpc.x;
            hiLighting[lo + 7u] = fSpc.y;
            hiLighting[lo + 8u] = fSpc.z;
            float visTot = hiLighting[lo + 16u];
            float rawVisLit = hiLighting[lo + 15u];
            float rawRatio = visTot > 1.0e-6 ? clamp(rawVisLit / visTot, 0.0, 1.0) : 1.0;
            float visScale = rawRatio > 1.0e-4 ? clamp(fDir.a / rawRatio, 0.0, 4.0) : 1.0;
            hiLighting[lo + 15u] = fDir.a * visTot;
            if (rawRatio > 1.0e-4)
            {
                for (uint s = 0u; s < 4u; s++)
                {
                    if ((slotMask & (1u << s)) == 0u)
                        continue;
                    uint so = lo + 17u + 12u * s;
                    hiLighting[so + 4u] = clamp(hiLighting[so + 4u] * visScale, 0.0, hiLighting[so + 3u]);
                    hiLighting[so + 11u] *= visScale;
                }
            }
        }
        return;
    }

    // Joint-Bilateral 2x2 upsample from internal (lowW, lowH) -> native (outW, outH).
    uint2 hiId = hiIds.Load(int3(hip, 0));
    if (hiId.x == 0u)
    {
        int2 lc = int2(
            min((tid.x * lowW) / outW, lowW - 1u),
            min((tid.y * lowH) / outH, lowH - 1u));
        float3 em = lowEmissive.Load(int3(lc, 0)).rgb;
        if (writeBeauty)
        {
            hiBeauty[3u * hiPx] = em.x;
            hiBeauty[3u * hiPx + 1u] = em.y;
            hiBeauty[3u * hiPx + 2u] = em.z;
        }
            if (writeLighting)
            {
                uint ho = LIGHTING_STRIDE * hiPx;
                hiLighting[ho + 12u] = em.x;
                hiLighting[ho + 13u] = em.y;
                hiLighting[ho + 14u] = em.z;
            }
            return;
    }

    float4 hiG = hiGuide.Load(int3(hip, 0));
    float3 hiN = hiG.xyz;
    float hiZ = hiG.w;
    float3 hiAlb = writeBeauty
        ? float3(hiAlbedoDepth[4u * hiPx], hiAlbedoDepth[4u * hiPx + 1u], hiAlbedoDepth[4u * hiPx + 2u])
        : float3(1.0);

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
    float3 sumAlb = float3(0.0);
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
            if (writeBeauty)
            {
                uint lIdx = uint(ly) * lowW + uint(lx);
                sumAlb += wt * float3(lowAlbedoDepth[4u * lIdx], lowAlbedoDepth[4u * lIdx + 1u], lowAlbedoDepth[4u * lIdx + 2u]);
            }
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

    float4 fDir;
    float4 fInd;
    float4 fSpc;
    float3 em;
    float3 loAlb;
    if (wSum > 1.0e-5)
    {
        float invW = 1.0 / wSum;
        fDir = sumDir * invW;
        fInd = hasIndirect ? (sumInd * invW) : float4(0.0);
        fSpc = sumSpc * invW;
        em = sumEm * invW;
        loAlb = sumAlb * invW;
    }
    else
    {
        fDir = lowDirect.Load(int3(bestCoord, 0));
        fInd = hasIndirect ? lowIndirect.Load(int3(bestCoord, 0)) : float4(0.0);
        fSpc = lowSpec.Load(int3(bestCoord, 0));
        em = hasEmitters ? lowEmissive.Load(int3(bestCoord, 0)).rgb : float3(0.0);
        if (writeBeauty)
        {
            uint bIdx = uint(bestCoord.y) * lowW + uint(bestCoord.x);
            loAlb = float3(lowAlbedoDepth[4u * bIdx], lowAlbedoDepth[4u * bIdx + 1u], lowAlbedoDepth[4u * bIdx + 2u]);
        }
        else
        {
            loAlb = float3(1.0);
        }
    }

    // Preserve native texture detail on diffuse lobes via safe albedo demod/remod (physical mode).
    // Guard by matching material ID so transparent overlays (e.g. white birds/foam over teal water)
    // are never demodulated by a completely different background material's albedo.
    if (writeBeauty && hiId.x != 0u && (loAlb.x > 0.02 || loAlb.y > 0.02 || loAlb.z > 0.02))
    {
        uint2 bestId = lowIds.Load(int3(bestCoord, 0));
        if (bestId.y == hiId.y)
        {
            float3 ratio = clamp(hiAlb / max(loAlb, float3(0.02)), float3(0.25), float3(4.0));
            fDir.rgb *= ratio;
            fInd.rgb *= ratio;
        }
    }

    float3 tot = fDir.rgb + fInd.rgb + fSpc.rgb + em;
    if (writeBeauty)
    {
        hiBeauty[3u * hiPx] = tot.x;
        hiBeauty[3u * hiPx + 1u] = tot.y;
        hiBeauty[3u * hiPx + 2u] = tot.z;
    }

    if (writeLighting)
    {
        uint ho = LIGHTING_STRIDE * hiPx;
        uint bIdx = uint(bestCoord.y) * lowW + uint(bestCoord.x);
        uint lo = LIGHTING_STRIDE * bIdx;
        hiLighting[ho] = fDir.x;
        hiLighting[ho + 1u] = fDir.y;
        hiLighting[ho + 2u] = fDir.z;
        hiLighting[ho + 3u] = fInd.x;
        hiLighting[ho + 4u] = fInd.y;
        hiLighting[ho + 5u] = fInd.z;
        hiLighting[ho + 6u] = fSpc.x;
        hiLighting[ho + 7u] = fSpc.y;
        hiLighting[ho + 8u] = fSpc.z;
        hiLighting[ho + 12u] = em.x;
        hiLighting[ho + 13u] = em.y;
        hiLighting[ho + 14u] = em.z;
        float visTot = lowLighting[lo + 16u];
        float rawVisLit = lowLighting[lo + 15u];
        float rawRatio = visTot > 1.0e-6 ? clamp(rawVisLit / visTot, 0.0, 1.0) : 1.0;
        float visScale = rawRatio > 1.0e-4 ? clamp(fDir.a / rawRatio, 0.0, 4.0) : 1.0;
        hiLighting[ho + 15u] = fDir.a * visTot;
        hiLighting[ho + 16u] = visTot;
        for (uint s = 0u; s < 4u; s++)
        {
            if ((slotMask & (1u << s)) == 0u)
                continue;
            uint so = 17u + 12u * s;
            float s3 = lowLighting[lo + so + 3u];
            float s4 = lowLighting[lo + so + 4u];
            float s11 = lowLighting[lo + so + 11u];
            hiLighting[ho + so] = lowLighting[lo + so];
            hiLighting[ho + so + 1u] = lowLighting[lo + so + 1u];
            hiLighting[ho + so + 2u] = lowLighting[lo + so + 2u];
            hiLighting[ho + so + 3u] = s3;
            hiLighting[ho + so + 4u] = rawRatio > 1.0e-4 ? clamp(s4 * visScale, 0.0, s3) : s4;
            hiLighting[ho + so + 5u] = lowLighting[lo + so + 5u];
            hiLighting[ho + so + 6u] = lowLighting[lo + so + 6u];
            hiLighting[ho + so + 7u] = lowLighting[lo + so + 7u];
            hiLighting[ho + so + 8u] = lowLighting[lo + so + 8u];
            hiLighting[ho + so + 9u] = lowLighting[lo + so + 9u];
            hiLighting[ho + so + 10u] = lowLighting[lo + so + 10u];
            hiLighting[ho + so + 11u] = rawRatio > 1.0e-4 ? (s11 * visScale) : s11;
        }
    }
}
