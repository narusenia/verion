// Aerion RC Pass 1: Adaptive Screen-Space Probe Placement (16x16 base + adaptive 8x8 edges).
// One threadgroup [16, 16, 1] runs per base screen tile. Places one base probe per tile and
// atomically allocates up to 4 adaptive sub-probes on depth/normal discontinuities while
// updating `rcIndirectArgs[0]` directly for downstream indirect dispatches.

#include "../include/rc_common.slang"

Texture2D<float4> curGuide;        // (normal.xyz, fp16 depth)
Texture2D<uint2> curIds;           // (objectId, materialId)
StructuredBuffer<float> albedoDepth; // FP32 depth in word 3
StructuredBuffer<uint> giParams;   // Aerion 60-word GI/camera params
StructuredBuffer<uint> rcParams;   // 16-word RC params

RWStructuredBuffer<uint> rcProbeHeaders;
RWTexture2D<uint> rcTileAdaptive;  // (gridW*2, gridH*2) -> probe index for each 8x8 sub-tile
RWStructuredBuffer<uint> rcIndirectArgs; // [totalProbes, 1, 1, adaptiveAdded]

float gpf(uint i) { return asfloat(giParams[i]); }

float3 reconstructWorldPos(uint2 px, uint w, uint h, float linZ)
{
    float tanHalf = gpf(2u);
    float pixelAspect = max(gpf(59u), 1.0e-4);
    float aspect = (float(w) / float(h)) * pixelAspect;
    bool isOrtho = (giParams[58u] & 1u) != 0u;
    float2 pxc = float2(px) + 0.5;
    float u = (2.0 * pxc.x / float(w) - 1.0 + gpf(17u)) * aspect * tanHalf;
    float v = (1.0 - 2.0 * pxc.y / float(h) + gpf(18u)) * tanHalf;
    float3 camDir = isOrtho ? float3(0.0, 0.0, -1.0) : normalize(float3(u, v, -1.0));
    float3 localOrg = isOrtho ? float3(u, v, 0.0) : float3(0.0);
    float3 camOrg;
    float3 worldDir;
    for (uint r = 0u; r < 3u; r++)
    {
        uint o = 21u + 4u * r;
        worldDir[r] = gpf(o) * camDir.x + gpf(o + 1u) * camDir.y + gpf(o + 2u) * camDir.z;
        camOrg[r] = gpf(o) * localOrg.x + gpf(o + 1u) * localOrg.y + gpf(o + 2u) * localOrg.z + gpf(o + 3u);
    }
    worldDir = normalize(worldDir);
    float rayT = linZ / max(-camDir.z, 1.0e-4);
    return camOrg + worldDir * rayT;
}

groupshared uint gsBestDist;
groupshared uint gsBestPacked;
groupshared uint gsBaseValid;
groupshared float3 gsBasePos;
groupshared float3 gsBaseNormal;
groupshared float gsBaseDepth;
groupshared uint gsBaseInst;

[shader("compute")]
[numthreads(16, 16, 1)]
void rc_probe_place(uint3 gid : SV_GroupID, uint3 ltid : SV_GroupThreadID)
{
    uint w = rcParams[0u];
    uint h = rcParams[1u];
    uint gridW = rcParams[2u];
    uint gridH = rcParams[3u];
    uint tileSize = rcParams[4u];
    uint maxProbes = rcParams[6u];
    uint frameIdx = rcParams[7u];
    uint rcFlags = rcParams[8u];
    bool adaptiveOn = (rcFlags & 1u) != 0u;
    bool staticFrame = (rcFlags & 64u) != 0u;

    uint tx = gid.x;
    uint ty = gid.y;
    if (tx >= gridW || ty >= gridH)
        return;

    uint baseIdx = ty * gridW + tx;

    if (ltid.x == 0u && ltid.y == 0u)
    {
        gsBestDist = 0xFFFFFFFFu;
        gsBestPacked = 0u;
        gsBaseValid = 0u;
    }
    GroupMemoryBarrierWithGroupSync();

    // 4-frame sub-tile jitter (centered at tile midpoint on static frames for exact bilinear alignment).
    uint jPhase = staticFrame ? 4u : (frameIdx & 3u);
    uint2 jOff = (jPhase == 4u)
        ? uint2(tileSize / 2u, tileSize / 2u)
        : uint2(
            (jPhase == 0u || jPhase == 3u) ? 6u : 10u,
            (jPhase == 0u || jPhase == 2u) ? 6u : 10u);
    if (tileSize == 8u)
        jOff = uint2(4u, 4u);

    bool inTile = (ltid.x < tileSize && ltid.y < tileSize);
    uint2 px = uint2(tx * tileSize + ltid.x, ty * tileSize + ltid.y);
    bool inBounds = inTile && (px.x < w && px.y < h);

    float depth = 0.0;
    float3 normal = float3(0.0, 1.0, 0.0);
    uint2 ids = uint2(0u, 0u);
    bool validPx = false;

    if (inBounds)
    {
        float4 g = curGuide[px];
        uint pidx = px.y * w + px.x;
        depth = albedoDepth[4u * pidx + 3u];
        ids = curIds[px];
        float nLen = dot(g.xyz, g.xyz);
        if (depth > 0.0 && ids.x > 0u && nLen > 1.0e-4)
        {
            normal = normalize(g.xyz);
            validPx = true;
            int dx = int(ltid.x) - int(jOff.x);
            int dy = int(ltid.y) - int(jOff.y);
            uint dist2 = uint(dx * dx + dy * dy);
            uint packed = (dist2 << 16u) | ((ltid.y & 0xFFu) << 8u) | (ltid.x & 0xFFu);
            InterlockedMin(gsBestDist, packed);
        }
    }
    GroupMemoryBarrierWithGroupSync();

    // Thread 0 writes the base probe header for this tile.
    if (ltid.x == 0u && ltid.y == 0u)
    {
        RcProbeHeader hdr;
        hdr.worldPos = float3(0.0);
        hdr.depth = 0.0;
        hdr.normal = float3(0.0, 1.0, 0.0);
        hdr.pixel = uint2(0u, 0u);
        hdr.instId = 0u;
        hdr.matId = 0u;
        hdr.flags = 0u;

        if (gsBestDist != 0xFFFFFFFFu)
        {
            uint lx = gsBestDist & 0xFFu;
            uint ly = (gsBestDist >> 8u) & 0xFFu;
            uint2 bpx = uint2(tx * tileSize + lx, ty * tileSize + ly);
            uint pidx = bpx.y * w + bpx.x;
            float bd = albedoDepth[4u * pidx + 3u];
            float3 bn = normalize(curGuide[bpx].xyz);
            uint2 bids = curIds[bpx];
            float3 bp = reconstructWorldPos(bpx, w, h, bd);

            hdr.worldPos = bp;
            hdr.depth = bd;
            hdr.normal = bn;
            hdr.pixel = bpx;
            hdr.instId = bids.x;
            hdr.matId = bids.y;
            hdr.flags = 1u; // valid base probe

            gsBaseValid = 1u;
            gsBasePos = bp;
            gsBaseNormal = bn;
            gsBaseDepth = bd;
            gsBaseInst = bids.x;
        }
        rcStoreProbeHeader(rcProbeHeaders, baseIdx, hdr);
    }
    GroupMemoryBarrierWithGroupSync();

    // Adaptive 8x8 quadrant sub-probe placement (4 threads: ltid.y == 0 && ltid.x < 4).
    if (ltid.y == 0u && ltid.x < 4u)
    {
        uint qx = ltid.x & 1u;
        uint qy = ltid.x >> 1u;
        uint2 subTile = uint2(tx * 2u + qx, ty * 2u + qy);

        if (gsBaseValid == 0u)
        {
            rcTileAdaptive[subTile] = RC_INVALID_PROBE;
            return;
        }
        if (!adaptiveOn || tileSize < 16u)
        {
            rcTileAdaptive[subTile] = baseIdx;
            return;
        }

        // Probe the center of this 8x8 quadrant for geometric discontinuity against the base probe.
        uint2 qpx = min(uint2(tx * 16u + qx * 8u + 4u, ty * 16u + qy * 8u + 4u), uint2(w - 1u, h - 1u));
        uint qpidx = qpx.y * w + qpx.x;
        float qd = albedoDepth[4u * qpidx + 3u];
        float4 qg = curGuide[qpx];
        uint2 qids = curIds[qpx];

        uint assigned = baseIdx;
        if (qd > 0.0 && qids.x > 0u && dot(qg.xyz, qg.xyz) > 1.0e-4)
        {
            float3 qn = normalize(qg.xyz);
            float3 qp = reconstructWorldPos(qpx, w, h, qd);
            float planeDist = abs(dot(gsBaseNormal, qp - gsBasePos));
            float planeTol = max(0.03 * qd, 0.025);
            bool discont = (planeDist > planeTol) || (dot(qn, gsBaseNormal) < 0.72);
            if (discont)
            {
                uint slot;
                InterlockedAdd(rcIndirectArgs[0u], 1u, slot);
                if (slot < maxProbes)
                {
                    InterlockedAdd(rcIndirectArgs[3u], 1u);
                    RcProbeHeader ah;
                    ah.worldPos = qp;
                    ah.depth = qd;
                    ah.normal = qn;
                    ah.pixel = qpx;
                    ah.instId = qids.x;
                    ah.matId = qids.y;
                    ah.flags = 3u; // valid + adaptive
                    rcStoreProbeHeader(rcProbeHeaders, slot, ah);
                    assigned = slot;
                }
                else
                {
                    // Keep indirect dispatch count clamped to maxProbes.
                    InterlockedMin(rcIndirectArgs[0u], maxProbes);
                }
            }
        }
        rcTileAdaptive[subTile] = assigned;
    }
}
