// Aerion RC Pass 4b: World-Space Directional Radiance Cache (WRC) Spatial Filter.
// Indirect-dispatched via `wrcUpdateQueue[0..2]` (8x8 threadgroup per updated world probe).
// Performs visibility-aware parallax-reprojected 6-neighbor spatial filtering across adjacent
// clipmap cells into `wrcProbeAtlasFiltered` while keeping raw temporal history clean in
// `wrcProbeAtlas` (zero recursive spatial blurring across frames, zero thin-wall light leak).

#include "../include/rc_common.slang"

StructuredBuffer<uint> wrcParams;
StructuredBuffer<uint> wrcClipmap;
StructuredBuffer<uint> wrcProbeMeta;
StructuredBuffer<uint> wrcUpdateQueue;
Texture2D<float4> wrcProbeAtlas;

RWTexture2D<float4> wrcProbeAtlasFiltered;

[shader("compute")]
[numthreads(8, 8, 1)]
void rc_world_filter(uint3 gid : SV_GroupID, uint3 ltid : SV_GroupThreadID)
{
    uint qCount = min(wrcUpdateQueue[0u], RC_WRC_POOL_SIZE);
    if (gid.x >= qCount)
        return;

    uint slot = wrcUpdateQueue[4u + gid.x];
    if (slot >= RC_WRC_POOL_SIZE)
        return;

    uint mo = slot * 4u;
    int3 wc = int3(asint(wrcProbeMeta[mo]), asint(wrcProbeMeta[mo + 1u]), asint(wrcProbeMeta[mo + 2u]));
    uint packed = wrcProbeMeta[mo + 3u];
    uint cascade = rcWrcMetaCascade(packed);
    if (cascade >= RC_WRC_CASCADES || rcWrcMetaSampleCount(packed) == 0u)
        return;

    float baseSpacing = asfloat(wrcParams[0u]);
    float cs = rcWrcCellSize(baseSpacing, cascade);
    float3 probePos = rcWrcCellCenter(wc, cs);

    float2 octUv = (float2(ltid.xy) + 0.5) * (1.0 / float(RC_OCT_RES));
    float3 dir = rcOctDecode(octUv);

    uint2 dstCoord = rcWrcAtlasOrigin(slot) + ltid.xy;
    float4 center = wrcProbeAtlas.Load(int3(dstCoord, 0));
    float3 radSum = center.rgb;
    float hitSum = center.a;
    float wSum = 1.0;

    static const int3 NEIGHBORS[6] = {
        int3( 1,  0,  0), int3(-1,  0,  0),
        int3( 0,  1,  0), int3( 0, -1,  0),
        int3( 0,  0,  1), int3( 0,  0, -1)
    };

    for (uint k = 0u; k < 6u; k++)
    {
        int3 nwc = wc + NEIGHBORS[k];
        uint nClip = rcWrcClipIndex(cascade, nwc);
        uint nSlot = wrcClipmap[nClip];
        if (nSlot >= RC_WRC_POOL_SIZE || nSlot == slot)
            continue;

        uint nmo = nSlot * 4u;
        int3 nStored = int3(asint(wrcProbeMeta[nmo]), asint(wrcProbeMeta[nmo + 1u]), asint(wrcProbeMeta[nmo + 2u]));
        uint nPacked = wrcProbeMeta[nmo + 3u];
        if (any(nStored != nwc) || rcWrcMetaCascade(nPacked) != cascade || rcWrcMetaSampleCount(nPacked) == 0u)
            continue;

        float3 nPos = rcWrcCellCenter(nwc, cs);
        uint2 nCoord = rcWrcAtlasOrigin(nSlot) + ltid.xy;
        float4 nVal = wrcProbeAtlas.Load(int3(nCoord, 0));
        float nHitT = nVal.a;

        // Parallax-reprojected visibility gate prevents leaking across thin dividers between cells.
        float wVis = 1.0;
        if (nHitT > 1.0e-3 && nHitT < 1.0e4)
        {
            float3 hitPos = nPos + dir * nHitT;
            float3 toHit = hitPos - probePos;
            float dLen = length(toHit);
            if (dLen > 1.0e-4)
            {
                float cosPar = dot(dir, toHit / dLen);
                wVis = smoothstep(0.78, 0.95, cosPar);
            }
            else
            {
                wVis = 0.0;
            }
            if (center.a > 1.0e-3 && center.a < 1.0e4)
            {
                float ratio = min(center.a, dLen) / max(center.a, dLen);
                wVis *= smoothstep(0.35, 0.80, ratio);
            }
        }
        else if (center.a > 1.0e-3 && center.a < 1.0e4)
        {
            // Sky ray vs geometry hit mismatch -> reject!
            wVis = 0.0;
        }

        float w = wVis * 0.45;
        radSum += nVal.rgb * w;
        hitSum += nHitT * w;
        wSum += w;
    }

    wrcProbeAtlasFiltered[dstCoord] = float4(max(radSum / wSum, float3(0.0)), hitSum / wSum);
}
