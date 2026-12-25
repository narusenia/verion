// Verion RT (M9, ADR-0031): Phase 2 — Overflow-Free GPU Counting-Sort Spatial Hash Grid
// 2-level Blelloch exclusive prefix sum over 262,144 cells + online guiding histogram finalize.
//
// `vcmGridCounts` layout:
//   [0 .. 262144)         : cell counts (from vcm_light_trace) -> reused as atomic scatter cursor
//   [262144 .. 524288]    : exclusive prefix sums (262,145 words; [524288] = total vertex count)
//   [524289 .. 524801)    : 512 per-block sums
//
// Modes in `vcmParams[27]`:
//   0: Local Blelloch scan of 512 blocks × 512 cells (256 threads/group), writes block sums,
//      and zeros `counts[0..262144]` so scatter can atomically increment it.
//   1: Single-group scan of the 512 block sums (1 group × 256 threads), writes total to offsets[262144].
//   2: Add scanned block sums back into `offsets[0..262144]` (512 groups × 256 threads).
//   3: End-of-iteration maintenance: zero `counts[0..262144]` (for next iteration's light trace)
//      and finalize the write-half of `vcmGuideHist` (compute 16 slot totals, clear next write-half).

StructuredBuffer<uint> vcmParams;        // 0: 64-word VCM params (mode in [27])
RWStructuredBuffer<uint> vcmGridCounts;  // 1: counts + exclusive offsets + block sums
RWStructuredBuffer<uint> vcmGuideHist;   // 2: double-buffered online guiding histogram

static const uint GRID_SIZE = 262144u;
static const uint OFFSETS_BASE = 262144u;
static const uint BLOCKS_BASE = 524289u;
static const uint GUIDE_SLOTS = 16u;
static const uint GUIDE_BINS = 256u;
static const uint GUIDE_HALF = GUIDE_SLOTS * GUIDE_BINS + GUIDE_SLOTS; // 4112

groupshared uint sdata[512];

void blellochScan512(uint lid, out uint total)
{
    uint offset = 1u;
    for (uint d = 256u; d > 0u; d >>= 1u)
    {
        GroupMemoryBarrierWithGroupSync();
        if (lid < d)
        {
            uint ai = offset * (2u * lid + 1u) - 1u;
            uint bi = offset * (2u * lid + 2u) - 1u;
            sdata[bi] += sdata[ai];
        }
        offset <<= 1u;
    }
    GroupMemoryBarrierWithGroupSync();
    total = sdata[511];
    if (lid == 0u)
        sdata[511] = 0u;
    for (uint d = 1u; d < 512u; d <<= 1u)
    {
        offset >>= 1u;
        GroupMemoryBarrierWithGroupSync();
        if (lid < d)
        {
            uint ai = offset * (2u * lid + 1u) - 1u;
            uint bi = offset * (2u * lid + 2u) - 1u;
            uint t = sdata[ai];
            sdata[ai] = sdata[bi];
            sdata[bi] += t;
        }
    }
    GroupMemoryBarrierWithGroupSync();
}

[shader("compute")]
[numthreads(256, 1, 1)]
void vcm_grid_prefix(uint3 gid : SV_GroupID, uint3 ltid : SV_GroupThreadID)
{
    uint mode = vcmParams[27];
    uint lid = ltid.x;
    uint grp = gid.x;

    if (mode == 0u)
    {
        // Local scan of 512 cells per group; also reset counts[i] = 0 for scatter pass.
        uint base = grp * 512u;
        uint i0 = base + 2u * lid;
        uint i1 = i0 + 1u;
        sdata[2u * lid] = vcmGridCounts[i0];
        sdata[2u * lid + 1u] = vcmGridCounts[i1];
        vcmGridCounts[i0] = 0u;
        vcmGridCounts[i1] = 0u;

        uint blockTotal;
        blellochScan512(lid, blockTotal);

        vcmGridCounts[OFFSETS_BASE + i0] = sdata[2u * lid];
        vcmGridCounts[OFFSETS_BASE + i1] = sdata[2u * lid + 1u];
        if (lid == 0u)
            vcmGridCounts[BLOCKS_BASE + grp] = blockTotal;
    }
    else if (mode == 1u)
    {
        // Single-group scan of the 512 block totals.
        sdata[2u * lid] = vcmGridCounts[BLOCKS_BASE + 2u * lid];
        sdata[2u * lid + 1u] = vcmGridCounts[BLOCKS_BASE + 2u * lid + 1u];

        uint grandTotal;
        blellochScan512(lid, grandTotal);

        vcmGridCounts[BLOCKS_BASE + 2u * lid] = sdata[2u * lid];
        vcmGridCounts[BLOCKS_BASE + 2u * lid + 1u] = sdata[2u * lid + 1u];
        if (lid == 0u)
            vcmGridCounts[OFFSETS_BASE + GRID_SIZE] = grandTotal;
    }
    else if (mode == 2u)
    {
        // Propagate block offsets into every cell offset.
        uint blockOff = vcmGridCounts[BLOCKS_BASE + grp];
        if (blockOff > 0u)
        {
            uint base = grp * 512u;
            uint i0 = base + 2u * lid;
            uint i1 = i0 + 1u;
            vcmGridCounts[OFFSETS_BASE + i0] += blockOff;
            vcmGridCounts[OFFSETS_BASE + i1] += blockOff;
        }
    }
    else if (mode == 3u)
    {
        // End-of-iteration cleanup: zero cell counts for next iteration's light trace,
        // and finalize the online guiding histogram write-half into readable totals.
        uint base = grp * 512u;
        uint i0 = base + 2u * lid;
        uint i1 = i0 + 1u;
        vcmGridCounts[i0] = 0u;
        vcmGridCounts[i1] = 0u;

        // Groups 0..15 each reduce one light slot's 256 online guiding bins and decay/merge
        // into the next read half (accumulates smoothly across iterations without resetting!).
        if (grp < GUIDE_SLOTS)
        {
            uint iter = vcmParams[2];
            uint readBase = (iter & 1u) * GUIDE_HALF;
            uint writeBase = ((iter + 1u) & 1u) * GUIDE_HALF;
            // Combine previous read half (decayed 0.85x so early iterations warm-start and adapt)
            // with this iteration's new feedback in writeBase, then sum into writeBase totals.
            uint prevVal = vcmGuideHist[readBase + grp * GUIDE_BINS + lid];
            uint newVal = vcmGuideHist[writeBase + grp * GUIDE_BINS + lid];
            // Freeze converged guiding distribution after 32 warmup iterations so camera_trace
            // skips global histogram atomics during long renders without decaying the learned map.
            uint merged = (iter >= 32u) ? prevVal : ((prevVal * 7u) / 8u + newVal);
            // Cap per-bin weight to prevent u32 overflow over thousands of iterations.
            merged = min(merged, 0x003FFFFFu);
            vcmGuideHist[writeBase + grp * GUIDE_BINS + lid] = merged;
            // Clear readBase (which becomes next iteration's writeBase) so next iter writes fresh feedback.
            vcmGuideHist[readBase + grp * GUIDE_BINS + lid] = 0u;

            sdata[lid] = merged;
            for (uint s = 128u; s > 0u; s >>= 1u)
            {
                GroupMemoryBarrierWithGroupSync();
                if (lid < s)
                    sdata[lid] += sdata[lid + s];
            }
            GroupMemoryBarrierWithGroupSync();
            if (lid == 0u)
            {
                vcmGuideHist[writeBase + GUIDE_SLOTS * GUIDE_BINS + grp] = sdata[0];
                vcmGuideHist[readBase + GUIDE_SLOTS * GUIDE_BINS + grp] = 0u;
            }
        }
    }
}
