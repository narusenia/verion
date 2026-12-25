// Aerion RC Pass 5: Radiance-Guided Importance PDF for Screen Probes.
// One threadgroup [8, 8, 1] per active probe (indirect dispatch via rcIndirectArgs).
// Evaluates BRDF * (World Radiance Cache + reprojected previous-frame probe radiance)
// per octahedral direction, adds a defensive uniform floor so newly lit apertures are
// never starved, and writes the normalized cell importance weight `imp` (mean = 1.0)
// into `rcProbePdfOut` so `rc_probe_trace` concentrates 2x-4x stratified rays onto
// bright narrow windows, doorways, and strong bounce walls.

#include "../include/rc_common.slang"

StructuredBuffer<uint> rcParams;
StructuredBuffer<uint> rcProbeHeaders;
StructuredBuffer<uint> rcPrevProbeHeaders;
Texture2D<uint> rcPrevTileAdaptive;
Texture2D<float4> rcPrevProbeFiltered;
StructuredBuffer<float> curMotion;

StructuredBuffer<uint> wrcParams;
StructuredBuffer<uint> wrcClipmap;
StructuredBuffer<uint> wrcProbeMeta;
Texture2D<float4> wrcProbeAtlas;

RWTexture2D<float> rcProbePdfOut;

float lumPdf(float3 c) { return dot(c, float3(0.2126, 0.7152, 0.0722)); }

groupshared float gsImp[64];
groupshared uint gsPrevIdx;

[shader("compute")]
[numthreads(8, 8, 1)]
void rc_probe_pdf(uint3 gid : SV_GroupID, uint3 ltid : SV_GroupThreadID)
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
        rcProbePdfOut[dstCoord] = 1.0;
        return;
    }

    uint rcFlags = rcParams[8u];
    bool useIs = (rcFlags & 4u) != 0u;
    if (!useIs)
    {
        rcProbePdfOut[dstCoord] = 1.0;
        return;
    }

    // Thread 0 locates matching previous-frame probe via screen-space motion vector.
    if (tid == 0u)
    {
        uint found = RC_INVALID_PROBE;
        bool hasPrev = (rcFlags & 16u) != 0u;
        bool clearCache = (rcFlags & 32u) != 0u;
        uint lowW = rcParams[0u];
        uint lowH = rcParams[1u];
        uint tileSize = rcParams[4u];
        if (hasPrev && !clearCache && h.pixel.x < lowW && h.pixel.y < lowH)
        {
            uint pidx = h.pixel.y * lowW + h.pixel.x;
            float2 mv = float2(curMotion[2u * pidx], curMotion[2u * pidx + 1u]);
            float2 prevPx = float2(h.pixel) + 0.5 + mv;
            if (prevPx.x >= 0.0 && prevPx.x < float(lowW) && prevPx.y >= 0.0 && prevPx.y < float(lowH))
            {
                uint prevGridW = rcParams[12u];
                uint prevGridH = rcParams[13u];
                uint2 prevSub = min(uint2(prevPx) / max(tileSize / 2u, 1u), uint2(prevGridW * 2u - 1u, prevGridH * 2u - 1u));
                uint pIdx = rcPrevTileAdaptive[prevSub];
                if (pIdx == RC_INVALID_PROBE)
                {
                    uint2 pTile = min(uint2(prevPx) / tileSize, uint2(prevGridW - 1u, prevGridH - 1u));
                    pIdx = pTile.y * prevGridW + pTile.x;
                }
                if (pIdx < maxProbes)
                {
                    RcProbeHeader ph = rcLoadProbeHeader(rcPrevProbeHeaders, pIdx);
                    if ((ph.flags & 1u) != 0u)
                    {
                        float pTol = max(0.08 * h.depth, 0.08);
                        if (length(ph.worldPos - h.worldPos) < pTol && dot(ph.normal, h.normal) > 0.80)
                            found = pIdx;
                    }
                }
            }
        }
        gsPrevIdx = found;
    }
    GroupMemoryBarrierWithGroupSync();

    float2 octUv = (float2(ltid.xy) + 0.5) * (1.0 / float(RC_OCT_RES));
    float3 dir = rcOctDecode(octUv);
    float nd = dot(dir, h.normal);

    float rawPdf = 0.0;
    if (nd > -0.05)
    {
        float radPrior = 0.0;
        float priorW = 0.0;

        // 1. Previous-frame filtered probe radiance prior (captures exact aperture silhouettes!).
        if (gsPrevIdx != RC_INVALID_PROBE)
        {
            uint prevAtlasCols = rcParams[14u];
            uint2 pCoord = rcProbeAtlasOrigin(gsPrevIdx, prevAtlasCols) + ltid.xy;
            float3 prevRad = rcPrevProbeFiltered[pCoord].rgb;
            radPrior += lumPdf(prevRad) * 0.70;
            priorW += 0.70;
        }

        // 2. World-Space Directional Radiance Cache prior (instant frame-1 guidance on disocclusion!).
        bool useWrc = ((rcFlags & 2u) != 0u) && (wrcParams[3u] == 0u);
        if (useWrc)
        {
            float baseSpacing = asfloat(wrcParams[0u]);
            float3 wrcRad;
            float wrcHit;
            if (rcSampleWorldRadianceCache(
                    h.worldPos + h.normal * (baseSpacing * 0.25),
                    dir,
                    wrcParams,
                    wrcClipmap,
                    wrcProbeMeta,
                    wrcProbeAtlas,
                    wrcRad,
                    wrcHit))
            {
                radPrior += lumPdf(wrcRad) * 0.30;
                priorW += 0.30;
            }
        }

        // Pure radiance contrast importance (decoupled from smooth cosine falloff so uniform rooms
        // stay at 1.0x ray budget while sharp bright windows/doorways spike to 3x-8x).
        float estLum = (priorW > 1.0e-4) ? (radPrior / priorW) : 0.0;
        rawPdf = (estLum + 0.02) * saturate(nd * 2.5 + 0.15);
    }

    gsImp[tid] = rawPdf;
    GroupMemoryBarrierWithGroupSync();

    // Reduce sum across all 64 octahedral cells to normalize to mean = 1.0 over active hemisphere.
    for (uint s = 32u; s > 0u; s >>= 1u)
    {
        if (tid < s)
            gsImp[tid] += gsImp[tid + s];
        GroupMemoryBarrierWithGroupSync();
    }
    float sumPdf = gsImp[0];

    // Normalized relative importance over the ~32 upper-hemisphere cells, with 15% defensive floor.
    float normImp = 1.0;
    if (nd > -0.05 && sumPdf > 1.0e-5)
    {
        float meanCell = sumPdf * (1.0 / 32.0);
        normImp = lerp(1.0, clamp(rawPdf / max(meanCell, 1.0e-5), 0.15, 8.0), 0.85);
    }

    rcProbePdfOut[dstCoord] = normImp;
}
