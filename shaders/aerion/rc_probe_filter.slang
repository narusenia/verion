// Aerion RC Pass 8: Visibility-Aware 3x3 Spatial Probe Filter + Temporal Probe Reuse.
// One threadgroup [8, 8, 1] per active probe (indirect dispatch). Each thread filters one
// octahedral direction across 3x3 neighboring probes with hit-point parallax reprojection
// to prevent thin-wall and corner light leaking, then blends reprojected previous-frame
// probe radiance for flicker-free convergence.

#include "../include/rc_common.slang"

StructuredBuffer<uint> rcParams;
StructuredBuffer<uint> rcProbeHeaders;
Texture2D<uint> rcTileAdaptive;
Texture2D<float4> rcProbeRadiance;       // current raw octahedral radiance + hitT

StructuredBuffer<uint> rcPrevProbeHeaders;
Texture2D<uint> rcPrevTileAdaptive;
Texture2D<float4> rcPrevProbeFiltered;   // previous filtered octahedral radiance + hitT
StructuredBuffer<float> curMotion;       // screen-space motion (prev_px - cur_px)

RWTexture2D<float4> rcProbeFilteredOut;  // filtered octahedral radiance + hitT

groupshared float3 gsRad[64];
groupshared float gsHit[64];
groupshared float3 gsSumR[64];
groupshared float gsSumW[64];

[shader("compute")]
[numthreads(8, 8, 1)]
void rc_probe_filter(uint3 gid : SV_GroupID, uint3 ltid : SV_GroupThreadID)
{
    uint probeIdx = gid.x;
    uint maxProbes = rcParams[6u];
    if (probeIdx >= maxProbes)
        return;

    uint tid = ltid.y * 8u + ltid.x;
    uint atlasCols = rcParams[5u];
    uint2 dstCoord = rcProbeAtlasOrigin(probeIdx, atlasCols) + ltid.xy;

    RcProbeHeader h = rcLoadProbeHeader(rcProbeHeaders, probeIdx);
    if ((h.flags & 1u) == 0u)
    {
        rcProbeFilteredOut[dstCoord] = float4(0.0);
        return;
    }

    float2 octUv = (float2(ltid.xy) + 0.5) * (1.0 / float(RC_OCT_RES));
    float3 dir = rcOctDecode(octUv);
    float nd = dot(dir, h.normal);
    bool isUpper = (nd >= -0.10);

    float3 filteredRad = float3(0.0);
    float filteredHit = 0.0;
    if (isUpper)
    {
    float4 center = rcProbeRadiance[dstCoord];
    float3 radSum = center.rgb;
    float3 radSqSum = center.rgb * center.rgb;
    float hitSum = center.a;
    float wSum = 1.0;

    uint gridW = rcParams[2u];
    uint gridH = rcParams[3u];
    uint tileSize = rcParams[4u];
    uint rcFlags = rcParams[8u];
    bool hasPrev = (rcFlags & 16u) != 0u;
    bool clearCache = (rcFlags & 32u) != 0u;
    uint lowW = rcParams[0u];
    uint lowH = rcParams[1u];

    int2 baseTile = int2(h.pixel / tileSize);
    float planeTol = max(0.08 * h.depth, 0.08);

    // 3x3 spatial neighbor probe gathering with visibility-aware hit-point parallax rejection.
    for (int dy = -1; dy <= 1; dy++)
    {
        for (int dx = -1; dx <= 1; dx++)
        {
            if (dx == 0 && dy == 0)
                continue;
            int2 nt = baseTile + int2(dx, dy);
            if (nt.x < 0 || nt.y < 0 || nt.x >= int(gridW) || nt.y >= int(gridH))
                continue;

            uint nIdx = uint(nt.y) * gridW + uint(nt.x);
            if (nIdx == probeIdx)
                continue;
            RcProbeHeader nh = rcLoadProbeHeader(rcProbeHeaders, nIdx);
            if ((nh.flags & 1u) == 0u)
                continue;

            // Plane distance + normal similarity gate.
            float pDist = abs(dot(h.normal, nh.worldPos - h.worldPos));
            float nDot = dot(h.normal, nh.normal);
            if (pDist > planeTol || nDot < 0.50)
                continue;

            float wSpatial = exp(-pDist / max(planeTol * 0.45, 1.0e-3)) * saturate((nDot - 0.50) * 2.0);
            if (wSpatial < 0.02)
                continue;

            uint2 nCoord = rcProbeAtlasOrigin(nIdx, atlasCols) + ltid.xy;
            float4 nVal = rcProbeRadiance[nCoord];

            // Skip untraced back-hemisphere cells on neighboring probes (nHitT == 0 -> black!).
            float nHitT = nVal.a;
            if (dot(dir, nh.normal) <= 0.02 || nHitT <= 1.0e-5)
                continue;

            // Hit-point parallax reprojection: reject neighbor rays whose hit lies too close
            // to the probe plane (prevents light leaking around corners and thin walls).
            float wVis = 1.0;
            if (nHitT > 1.0e-3 && nHitT < 1.0e4)
            {
                float3 hitPos = nh.worldPos + dir * nHitT;
                float3 toHit = hitPos - h.worldPos;
                float dLen = length(toHit);
                if (dLen > 1.0e-4)
                {
                    float cosParallax = dot(dir, toHit / dLen);
                    wVis = smoothstep(0.80, 0.96, cosParallax);
                }
                else
                {
                    wVis = 0.0;
                }
                // Reject strong depth mismatch against center hit (occluder boundary).
                if (center.a > 1.0e-3 && center.a < 1.0e4)
                {
                    float ratio = min(center.a, dLen) / max(center.a, dLen);
                    wVis *= smoothstep(0.35, 0.80, ratio);
                }
            }

            float w = wSpatial * wVis * 0.75;
            radSum += nVal.rgb * w;
            radSqSum += (nVal.rgb * nVal.rgb) * w;
            hitSum += nHitT * w;
            wSum += w;
        }
    }

    filteredRad = radSum / wSum;
    float3 m2 = radSqSum / wSum;
    float3 sigma = sqrt(max(m2 - filteredRad * filteredRad, float3(0.0)));
    filteredHit = hitSum / wSum;

    // Temporal probe radiance accumulation via screen-space motion reprojection.
    if (hasPrev && !clearCache && h.pixel.x < lowW && h.pixel.y < lowH)
    {
        uint pidx = h.pixel.y * lowW + h.pixel.x;
        float2 mv = float2(curMotion[2u * pidx], curMotion[2u * pidx + 1u]);
        float2 prevPx = float2(h.pixel) + 0.5 + mv;
        if (prevPx.x >= 0.0 && prevPx.x < float(lowW) && prevPx.y >= 0.0 && prevPx.y < float(lowH))
        {
            uint prevGridW = rcParams[12u];
            uint prevGridH = rcParams[13u];
            uint prevAtlasCols = rcParams[14u];
            uint2 prevSub = uint2(prevPx) / max(tileSize / 2u, 1u);
            prevSub = min(prevSub, uint2(prevGridW * 2u - 1u, prevGridH * 2u - 1u));
            uint prevIdx = rcPrevTileAdaptive[prevSub];
            if (prevIdx == RC_INVALID_PROBE)
            {
                uint2 pTile = min(uint2(prevPx) / tileSize, uint2(prevGridW - 1u, prevGridH - 1u));
                prevIdx = pTile.y * prevGridW + pTile.x;
            }
            if (prevIdx < maxProbes)
            {
                RcProbeHeader ph = rcLoadProbeHeader(rcPrevProbeHeaders, prevIdx);
                if ((ph.flags & 1u) != 0u)
                {
                    float posDiff = length(ph.worldPos - h.worldPos);
                    float pTol = max(0.06 * h.depth, 0.06);
                    float nSim = dot(ph.normal, h.normal);
                    if (posDiff < pTol && nSim > 0.85)
                    {
                        uint2 pCoord = rcProbeAtlasOrigin(prevIdx, prevAtlasCols) + ltid.xy;
                        float4 prevVal = rcPrevProbeFiltered[pCoord];
                        // Unbiased 3x3 mean +/- 2.5*sigma variance clamp (ghost-free without dark tail bias).
                        float3 spread = max(sigma * 2.5, filteredRad * 0.45 + float3(0.06));
                        float3 lo = max(filteredRad - spread, float3(0.0));
                        float3 hi = filteredRad + spread;
                        float3 clampedPrev = clamp(prevVal.rgb, lo, hi);
                        float alpha = 0.35;
                        filteredRad = lerp(clampedPrev, filteredRad, alpha);
                        filteredHit = lerp(prevVal.a, filteredHit, alpha);
                    }
                }
            }
        }
    }
    } // if (isUpper)

    // Extrapolate cosine-weighted upper-hemisphere average into lower-hemisphere texels so
    // bilinear rough-specular GGX cone lookups on curved silhouettes never sample untraced black.
    float dOmega = rcOctCellSolidAngle(octUv);
    float wUp = (nd > 0.0) ? (nd * dOmega) : 0.0;
    gsRad[tid] = max(filteredRad, float3(0.0));
    gsHit[tid] = filteredHit;
    gsSumR[tid] = gsRad[tid] * wUp;
    gsSumW[tid] = wUp;
    GroupMemoryBarrierWithGroupSync();

    for (uint s = 32u; s > 0u; s >>= 1u)
    {
        if (tid < s)
        {
            gsSumR[tid] += gsSumR[tid + s];
            gsSumW[tid] += gsSumW[tid + s];
        }
        GroupMemoryBarrierWithGroupSync();
    }

    float3 hemiAvg = gsSumR[0] / max(gsSumW[0], 1.0e-5);
    float3 outRad = isUpper ? gsRad[tid] : hemiAvg;
    rcProbeFilteredOut[dstCoord] = float4(outRad, isUpper ? gsHit[tid] : 0.0);
}
