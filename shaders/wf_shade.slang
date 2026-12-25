// Wavefront stage 3: shade the hit (emitting deferred shadow rays to `shadowQueue` when
// `deferredShadowCompiled` is true so this kernel carries zero RayQuery register overhead),
// then either append the path to the next depth's queue (compaction) or finish it.
#define HAS_GUIDE_GRID 1
#define HAS_SCENE_EXT 1
#include "include/wf_state.slang"

RWStructuredBuffer<uint> guideGrid; // 27 (Metal) / 26 (Vulkan): online spatial-hash path guiding table
StructuredBuffer<uint> sceneExt;    // 28 (Metal) / 27 (Vulkan): heterogeneous volumes & procedural shader graphs

[shader("compute")]
[numthreads(64, 1, 1)]
void wf_shade(uint3 tid : SV_DispatchThreadID)
{
    uint d = params[30];
    uint i = tid.x;
    if (i >= counts[d])
        return;
    uint p = queuedPath(i, d);
    PathState st = loadPath(p, d);
    uint ho = WF_HIT_WORDS * p;
    uint inst = hits[ho];
    Hit h;
    h.hit = inst != WF_HIT_MISS;
    h.inst = h.hit ? inst : 0u;
    h.prim = hits[ho + 1];
    h.t = asfloat(hits[ho + 2]);
    h.bary = float2(asfloat(hits[ho + 3]), asfloat(hits[ho + 4]));
    h.hasBary = true;

    ShadowRay shadow;
    bool cont = shadePathCoreGuided(st, h, d, p, params[6], shadow, guideGrid, sceneExt) && (d + 1 < params[7]);
    if (cont)
    {
        storePath(st, p);
        uint slot;
        InterlockedAdd(counts[d + 1], 1u, slot); // compaction: live paths pack the next queue
        queueOut[slot] = p;
        if (deferredShadowCompiled && shadow.valid)
        {
            uint sSlot;
            InterlockedAdd(counts[WF_SHADOW_COUNT_SLOT], 1u, sSlot);
            uint so = WF_SHADOW_WORDS * sSlot;
            shadowQueue[so + 0] = asuint(shadow.org.x);
            shadowQueue[so + 1] = asuint(shadow.org.y);
            shadowQueue[so + 2] = asuint(shadow.org.z);
            shadowQueue[so + 3] = asuint(shadow.tmax);
            shadowQueue[so + 4] = asuint(shadow.dir.x);
            shadowQueue[so + 5] = asuint(shadow.dir.y);
            shadowQueue[so + 6] = asuint(shadow.dir.z);
            shadowQueue[so + 7] = p << 1u; // bit 0 = 0 (path continues)
            shadowQueue[so + 8] = asuint(shadow.contrib.x);
            shadowQueue[so + 9] = asuint(shadow.contrib.y);
            shadowQueue[so + 10] = asuint(shadow.contrib.z);
            shadowQueue[so + 11] = 0u;
        }
    }
    else if (deferredShadowCompiled && shadow.valid)
    {
        // Path ended with a pending deferred shadow ray: stash accumulated total so `wf_shadow`
        // adds `shadow.contrib` (if unoccluded) and finalizes the pixel in one race-free write.
        put3(13, p, st.parts.total);
        uint sSlot;
        InterlockedAdd(counts[WF_SHADOW_COUNT_SLOT], 1u, sSlot);
        uint so = WF_SHADOW_WORDS * sSlot;
        shadowQueue[so + 0] = asuint(shadow.org.x);
        shadowQueue[so + 1] = asuint(shadow.org.y);
        shadowQueue[so + 2] = asuint(shadow.org.z);
        shadowQueue[so + 3] = asuint(shadow.tmax);
        shadowQueue[so + 4] = asuint(shadow.dir.x);
        shadowQueue[so + 5] = asuint(shadow.dir.y);
        shadowQueue[so + 6] = asuint(shadow.dir.z);
        shadowQueue[so + 7] = (p << 1u) | 1u; // bit 0 = 1 (path ended)
        shadowQueue[so + 8] = asuint(shadow.contrib.x);
        shadowQueue[so + 9] = asuint(shadow.contrib.y);
        shadowQueue[so + 10] = asuint(shadow.contrib.z);
        shadowQueue[so + 11] = 0u;
    }
    else
    {
        finishPath(st, p);
    }
}
