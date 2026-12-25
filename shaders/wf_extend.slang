// Wavefront stage 2: closest hit for every live path of the depth, keeping exact hardware barycentrics.
#include "include/wf_state.slang"

[shader("compute")]
[numthreads(64, 1, 1)]
void wf_extend(uint3 tid : SV_DispatchThreadID)
{
    uint d = params[30];
    uint i = tid.x;
    if (i >= counts[d])
        return;
    uint p = queuedPath(i, d);
    float3 org, dir;
    if (d == 0)
    {
        PathState s = generatePath(p % params[0], p / params[0]);
        org = s.org;
        dir = s.dir;
    }
    else
    {
        org = get3(0, p);
        dir = get3(3, p);
    }
    Hit h = (d == 0) ? tracePrimary(org, dir) : traceBounce(org, dir, state[10 * pathCount() + p] & 3u);
    uint o = WF_HIT_WORDS * p;
    hits[o] = h.hit ? h.inst : WF_HIT_MISS;
    hits[o + 1] = h.prim;
    hits[o + 2] = asuint(h.t);
    hits[o + 3] = asuint(h.bary.x);
    hits[o + 4] = asuint(h.bary.y);
}
