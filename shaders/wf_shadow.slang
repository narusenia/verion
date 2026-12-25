// Wavefront stage 4: ultra-lean deferred NEE shadow ray kernel. Runs with minimal register
// footprint (no BSDF, no light tree, no textures unless alpha-tested) for maximum RT occupancy.
#include "include/wf_state.slang"

[shader("compute")]
[numthreads(64, 1, 1)]
void wf_shadow(uint3 tid : SV_DispatchThreadID)
{
    uint i = tid.x;
    if (i >= counts[WF_SHADOW_COUNT_SLOT])
        return;
    uint so = WF_SHADOW_WORDS * i;
    float3 org = float3(asfloat(shadowQueue[so + 0]), asfloat(shadowQueue[so + 1]), asfloat(shadowQueue[so + 2]));
    float tmax = asfloat(shadowQueue[so + 3]);
    float3 dir = float3(asfloat(shadowQueue[so + 4]), asfloat(shadowQueue[so + 5]), asfloat(shadowQueue[so + 6]));
    uint packed = shadowQueue[so + 7];
    uint p = packed >> 1u;
    bool ended = (packed & 1u) != 0u;
    float3 contrib = float3(asfloat(shadowQueue[so + 8]), asfloat(shadowQueue[so + 9]), asfloat(shadowQueue[so + 10]));

    bool vis = !occluded(org, dir, tmax);
    if (ended)
    {
        float3 total = get3(13, p);
        if (vis)
            total += contrib;
        finishPathTotal(p, total);
    }
    else if (vis)
    {
        put3(13, p, get3(13, p) + contrib);
    }
}
