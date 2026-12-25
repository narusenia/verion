// Wavefront path state (REQ-GPU-005): the path core plus the queues and the structure-of-arrays
// state that carry paths between the select, extend, shade, and deferred shadow kernels. Mirrored
// in `crates/verion-gpu/src/wavefront.rs`.
//
// params[30] is the bounce depth a dispatch works on, params[31] the path count N (one path per pixel).
// Path state word f of path p is at state[f * N + p]; WF_BASE words, then WF_SPLIT more when the
// lighting AOVs are on (params[28]).
//
// Adaptive sampling (params[32], REQ-ACC-007): before each sample, wf_select puts only the pixels
// that have not converged into the depth-0 queue (counts[0]); the other pixels take no more samples.

#include "pt_core.slang"

RWStructuredBuffer<uint> state;       // 20: path state, see above
RWStructuredBuffer<uint> hits;        // 21: 5 words per path: inst (0xFFFFFFFF=miss), prim, t, b1, b2
StructuredBuffer<uint> queueIn;       // 22: path ids live at this depth
RWStructuredBuffer<uint> queueOut;    // 23: path ids that go on to the next depth
RWStructuredBuffer<uint> counts;      // 24: live paths per depth + shadow count at slot 33
RWStructuredBuffer<uint> args;        // 25: indirect dispatch args, 3 words per depth + shadow args at word 96
RWStructuredBuffer<uint> shadowQueue; // 26: 12 words per deferred NEE shadow ray

static const uint WF_GROUP = 64;
static const uint WF_BASE = 20;
static const uint WF_SPLIT = 17;
static const uint WF_HIT_WORDS = 5;
static const uint WF_HIT_MISS = 0xFFFFFFFFu;
static const uint WF_MAX_DEPTH_CAP = 32;
static const uint WF_SHADOW_COUNT_SLOT = WF_MAX_DEPTH_CAP + 1;
static const uint WF_SHADOW_ARGS_BASE = 3 * WF_MAX_DEPTH_CAP;
static const uint WF_SHADOW_WORDS = 12;

uint pathCount() { return params[31]; }

void putF(uint f, uint p, float v) { state[f * pathCount() + p] = asuint(v); }
float getF(uint f, uint p) { return asfloat(state[f * pathCount() + p]); }
void put3(uint f, uint p, float3 v) { putF(f, p, v.x); putF(f + 1, p, v.y); putF(f + 2, p, v.z); }
float3 get3(uint f, uint p) { return float3(getF(f, p), getF(f + 1, p), getF(f + 2, p)); }

// Words: 0 org, 3 dir, 6 throughput, 9 rng, 10 flags (cls in bits 0-1, misPrev in bit 4, restir in
// bit 5, gi in bit 6, prevTransmissive in bit 7, prevInst in bits 8 and up), 11 pathLen, 12 qPrev,
// 13 radiance total, 16 lambda, 17 prevN (oct16), 18 packed (prevPTree, prevPEnv);
// with the lighting AOVs WF_BASE the five parts, WF_BASE+15 visLit, WF_BASE+16 visTotal. Depth 0 keeps
// no state: its camera path is generated again from the pixel.
void storePath(PathState s, uint p)
{
    uint n = pathCount();
    put3(0, p, s.org);
    put3(3, p, s.dir);
    put3(6, p, s.thr);
    state[9 * n + p] = s.rng;
    state[10 * n + p] = s.cls
        | (s.misPrev ? 16u : 0u)
        | (s.restir ? 32u : 0u)
        | (s.gi ? 64u : 0u)
        | (s.prevTransmissive ? 128u : 0u)
        | (s.prevInst << 8);
    putF(11, p, s.pathLen);
    putF(12, p, s.qPrev);
    put3(13, p, s.parts.total);
    putF(16, p, s.lambda);
    state[17 * n + p] = s.prevN;
    putF(18, p, s.prevPTree);
    putF(19, p, s.prevPEnv);
    if (lightingCompiled && params[28] != 0)
    {
        put3(WF_BASE, p, s.parts.directDiffuse);
        put3(WF_BASE + 3, p, s.parts.indirectDiffuse);
        put3(WF_BASE + 6, p, s.parts.specular);
        put3(WF_BASE + 9, p, s.parts.transmission);
        put3(WF_BASE + 12, p, s.parts.emission);
        putF(WF_BASE + 15, p, s.visLit);
        putF(WF_BASE + 16, p, s.visTotal);
    }
}

PathState loadPath(uint p, uint depth)
{
    if (depth == 0)
        return generatePath(p % params[0], p / params[0]);
    uint n = pathCount();
    PathState s;
    s.org = get3(0, p);
    s.dir = get3(3, p);
    s.thr = get3(6, p);
    s.rng = state[9 * n + p];
    uint flags = state[10 * n + p];
    s.cls = flags & 3u;
    s.lambda = getF(16, p);
    s.misPrev = (flags & 16u) != 0;
    s.restir = (flags & 32u) != 0;
    s.gi = (flags & 64u) != 0;
    s.prevTransmissive = (flags & 128u) != 0;
    s.prevInst = flags >> 8;
    s.pathLen = getF(11, p);
    s.qPrev = getF(12, p);
    s.prevN = state[17 * n + p];
    s.prevPTree = getF(18, p);
    s.prevPEnv = getF(19, p);
    s.parts = (Parts)0;
    s.parts.total = get3(13, p);
    s.visLit = 0.0;
    s.visTotal = 0.0;
    if (lightingCompiled && params[28] != 0)
    {
        s.parts.directDiffuse = get3(WF_BASE, p);
        s.parts.indirectDiffuse = get3(WF_BASE + 3, p);
        s.parts.specular = get3(WF_BASE + 6, p);
        s.parts.transmission = get3(WF_BASE + 9, p);
        s.parts.emission = get3(WF_BASE + 12, p);
        s.visLit = getF(WF_BASE + 15, p);
        s.visTotal = getF(WF_BASE + 16, p);
    }
    return s;
}

// The path a thread of the depth's queue works on. Depth 0 takes every pixel in order with no queue,
// unless adaptive sampling chose the pixels (wf_select).
uint queuedPath(uint i, uint depth) { return depth == 0 && params[32] == 0 ? i : queueIn[i]; }
