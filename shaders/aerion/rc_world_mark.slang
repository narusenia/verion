// Aerion RC Pass 3: World-Space Directional Radiance Cache (WRC) Probe Marking & Allocation.
// Marks the 2x2x2 toroidal clipmap cells surrounding each active Screen Probe, allocates
// sparse pool slots (up to 4,096 world probes), and queues up to `probeBudget` probes/frame
// into `wrcUpdateQueue` for indirect octahedral tracing in `rc_world_trace`.

#include "../include/rc_common.slang"

StructuredBuffer<uint> rcParams;
StructuredBuffer<uint> rcProbeHeaders;
StructuredBuffer<uint> rcIndirectArgs; // [totalScreenProbes, 1, 1, adaptiveAdded]
StructuredBuffer<uint> wrcParams;

RWStructuredBuffer<uint> wrcClipmap;     // 4 * 4096 uint pool slot indices
RWStructuredBuffer<uint> wrcProbeMeta;   // 4096 * 4 uints: cell.xyz + packed(cascade, lastFrame, sampleCount)
RWStructuredBuffer<uint> wrcUpdateQueue; // [0..2] indirect args, [3] allocCursor, [4..] queued pool slots

void markWorldCell(uint cascade, int3 wc, uint frameTag, uint budget)
{
    uint clipIdx = rcWrcClipIndex(cascade, wc);
    uint slot = wrcClipmap[clipIdx];

    bool needsAlloc = true;
    if (slot < RC_WRC_POOL_SIZE)
    {
        uint mo = slot * 4u;
        int3 stored = int3(asint(wrcProbeMeta[mo]), asint(wrcProbeMeta[mo + 1u]), asint(wrcProbeMeta[mo + 2u]));
        uint packed = wrcProbeMeta[mo + 3u];
        if (all(stored == wc) && rcWrcMetaCascade(packed) == cascade)
        {
            needsAlloc = false;
        }
    }

    if (needsAlloc)
    {
        // Claim an exclusive pool slot via lock-free ring cursor, initialize its metadata
        // BEFORE publishing into `wrcClipmap` so no concurrent thread can ever observe
        // uninitialized metadata or stale sampleCount!
        uint raw;
        InterlockedAdd(wrcUpdateQueue[3u], 1u, raw);
        uint newSlot = raw & (RC_WRC_POOL_SIZE - 1u);
        uint nmo = newSlot * 4u;
        wrcProbeMeta[nmo + 0u] = asuint(wc.x);
        wrcProbeMeta[nmo + 1u] = asuint(wc.y);
        wrcProbeMeta[nmo + 2u] = asuint(wc.z);
        // Set lastFrame to (frameTag + 1) so this frame enqueues it immediately with sampleCount = 0.
        wrcProbeMeta[nmo + 3u] = rcWrcPackMeta(cascade, (frameTag + 1u) & 0x1FFFu, 0u);
        DeviceMemoryBarrier();

        uint prevClip;
        InterlockedCompareExchange(wrcClipmap[clipIdx], slot, newSlot, prevClip);
        slot = (prevClip == slot) ? newSlot : prevClip;
    }

    if (slot >= RC_WRC_POOL_SIZE)
        return;

    uint mo = slot * 4u;
    uint curPacked = wrcProbeMeta[mo + 3u];
    if (rcWrcMetaCascade(curPacked) != cascade)
        return;

    uint lastF = rcWrcMetaLastFrame(curPacked);
    uint samples = rcWrcMetaSampleCount(curPacked);
    if (lastF == frameTag)
        return; // Already queued this frame.

    // Round-robin refresh for converged probes so budget prioritizes newly uncovered cells.
    if (samples >= 6u && ((slot + frameTag) & 3u) != 0u)
        return;

    uint nextPacked = rcWrcPackMeta(cascade, frameTag, samples);
    uint oldPacked;
    InterlockedCompareExchange(wrcProbeMeta[mo + 3u], curPacked, nextPacked, oldPacked);
    if (oldPacked == curPacked)
    {
        uint qIdx;
        InterlockedAdd(wrcUpdateQueue[0u], 1u, qIdx);
        if (qIdx < budget)
        {
            wrcUpdateQueue[4u + qIdx] = slot;
        }
        else
        {
            InterlockedMin(wrcUpdateQueue[0u], budget);
        }
    }
}

[shader("compute")]
[numthreads(64, 1, 1)]
void rc_world_mark(uint3 tid : SV_DispatchThreadID)
{
    uint idx = tid.x;
    uint clearAll = wrcParams[3u];

    // Fast 1-pass flush when lighting or geometry changed (clears all 16,384 clipmap entries).
    if (clearAll != 0u)
    {
        uint totalClip = RC_WRC_CASCADES * RC_WRC_CELLS_PER_CASCADE;
        uint stride = max(wrcParams[8u], 64u);
        for (uint c = idx; c < totalClip; c += stride)
        {
            wrcClipmap[c] = RC_INVALID_PROBE;
        }
        for (uint p = idx; p < RC_WRC_POOL_SIZE; p += stride)
        {
            uint pmo = p * 4u;
            wrcProbeMeta[pmo + 0u] = 0u;
            wrcProbeMeta[pmo + 1u] = 0u;
            wrcProbeMeta[pmo + 2u] = 0u;
            wrcProbeMeta[pmo + 3u] = 0u;
        }
        return;
    }

    uint totalScreenProbes = min(rcIndirectArgs[0u], rcParams[6u]);
    if (idx >= totalScreenProbes)
        return;

    RcProbeHeader h = rcLoadProbeHeader(rcProbeHeaders, idx);
    if ((h.flags & 1u) == 0u)
        return;

    float baseSpacing = asfloat(wrcParams[0u]);
    uint budget = min(wrcParams[1u], RC_WRC_POOL_SIZE);
    uint frameTag = wrcParams[2u] & 0x1FFFu;
    float3 camPos = float3(asfloat(wrcParams[4u]), asfloat(wrcParams[5u]), asfloat(wrcParams[6u]));

    uint cascade = rcWrcSelectCascade(h.worldPos, camPos, baseSpacing);
    if (cascade >= RC_WRC_CASCADES)
        return;

    float cs = rcWrcCellSize(baseSpacing, cascade);
    // Offset slightly along surface normal so world probes sit on the visible air side.
    float3 sampleP = h.worldPos + h.normal * (cs * 0.25);
    int3 baseCell = int3(floor(sampleP / cs - 0.5));

    // Mark the 2x2x2 trilinear neighborhood around this Screen Probe.
    for (uint corner = 0u; corner < 8u; corner++)
    {
        int3 off = int3(int(corner & 1u), int((corner >> 1u) & 1u), int((corner >> 2u) & 1u));
        markWorldCell(cascade, baseCell + off, frameTag, budget);
    }

    // Also mark 1 probe in the next coarser cascade for far-field Radiance-Cascades misses.
    if (cascade + 1u < RC_WRC_CASCADES && ((idx + frameTag) & 3u) == 0u)
    {
        uint nextC = cascade + 1u;
        float ncs = rcWrcCellSize(baseSpacing, nextC);
        int3 nwc = int3(floor(sampleP / ncs));
        markWorldCell(nextC, nwc, frameTag, budget);
    }
}
