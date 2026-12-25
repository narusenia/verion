// Aerion RC Pass 9: Probe L2 Spherical Harmonics (SH9) + Bent Normal Convolution.
// One threadgroup [8, 8, 1] per active probe (indirect dispatch). Uses hemisphere-mean
// lower-hemisphere extrapolation so L2 SH projection has zero Gibbs darkening on uniform
// sky lighting (exact 1.000 white-furnace conservation) while preserving directional bounce
// gradients, and outputs a physically grounded Bent Normal for directional AO/specular occlusion.

#include "../include/rc_common.slang"

StructuredBuffer<uint> rcParams;
StructuredBuffer<uint> rcProbeHeaders;
Texture2D<float4> rcProbeFiltered;
StructuredBuffer<uint> giParams;

RWStructuredBuffer<float> rcProbeShOut; // RC_SH_WORDS (32 floats) per probe

groupshared float3 gsRad[64];
groupshared float gsHit[64];
groupshared float gsNd[64];
groupshared float3 gsSumR[64];
groupshared float gsSumW[64];
groupshared float3 gsSh[9];
groupshared float3 gsBent;
groupshared float gsSky;
groupshared float gsAvgHit;

float gpf(uint i) { return asfloat(giParams[i]); }

[shader("compute")]
[numthreads(8, 8, 1)]
void rc_probe_sh(uint3 gid : SV_GroupID, uint3 ltid : SV_GroupThreadID)
{
    uint probeIdx = gid.x;
    uint maxProbes = rcParams[6u];
    if (probeIdx >= maxProbes)
        return;

    uint tid = ltid.y * 8u + ltid.x;
    uint atlasCols = rcParams[5u];

    RcProbeHeader h = rcLoadProbeHeader(rcProbeHeaders, probeIdx);
    if ((h.flags & 1u) == 0u)
    {
        if (tid < RC_SH_WORDS)
            rcProbeShOut[probeIdx * RC_SH_WORDS + tid] = 0.0;
        return;
    }

    float2 octUv = (float2(ltid.xy) + 0.5) * (1.0 / float(RC_OCT_RES));
    float3 dir = rcOctDecode(octUv);
    float dOmega = rcOctCellSolidAngle(octUv);
    uint2 coord = rcProbeAtlasOrigin(probeIdx, atlasCols) + ltid.xy;
    float4 sampleVal = rcProbeFiltered[coord];

    float nd = dot(dir, h.normal);
    gsRad[tid] = sampleVal.rgb;
    gsHit[tid] = sampleVal.a;
    gsNd[tid] = nd;

    // 1. Reduce solid-angle cosine-weighted upper-hemisphere average radiance for lower-hemisphere fill.
    float wUp = max(nd, 0.0) * dOmega;
    gsSumR[tid] = sampleVal.rgb * wUp;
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
    float3 rad = (nd > 0.0) ? gsRad[tid] : hemiAvg;

    // 2. Project full sphere with exact solid-angle Jacobian dOmega onto 9 real L2 SH coefficients.
    gsRad[tid] = rad;
    GroupMemoryBarrierWithGroupSync();

    if (tid < 9u)
    {
        float3 acc = float3(0.0);
        for (uint i = 0u; i < 64u; i++)
        {
            uint ox = i & 7u;
            uint oy = i >> 3u;
            float2 cuv = (float2(ox, oy) + 0.5) * (1.0 / float(RC_OCT_RES));
            float3 d = rcOctDecode(cuv);
            float cw = rcOctCellSolidAngle(cuv);
            float by[9];
            rcSh9Basis(d, by);
            acc += gsRad[i] * (by[tid] * cw);
        }
        gsSh[tid] = acc;
    }
    else if (tid == 9u)
    {
        // Compute Bent Normal, sky visibility, and average hit distance over upper hemisphere.
        float aoRad = max(gpf(56u), 0.25);
        float3 bent = float3(0.0);
        float bentW = 0.0;
        float skySum = 0.0;
        float hitSum = 0.0;
        float upCnt = 0.0;
        for (uint i = 0u; i < 64u; i++)
        {
            float cnd = gsNd[i];
            if (cnd > 0.0)
            {
                uint ox = i & 7u;
                uint oy = i >> 3u;
                float3 d = rcOctDecode((float2(ox, oy) + 0.5) * (1.0 / float(RC_OCT_RES)));
                float ht = gsHit[i];
                float vis = (ht <= 0.0 || ht >= 1.0e4) ? 1.0 : smoothstep(0.0, aoRad, ht);
                bent += d * (cnd * vis);
                bentW += cnd;
                if (ht >= 1.0e4)
                    skySum += cnd;
                hitSum += min(ht, 100.0);
                upCnt += 1.0;
            }
        }
        // Length of `bent` encodes directional hemisphere visibility in [0, 1].
        gsBent = (bentW > 1.0e-5) ? (bent / bentW) : h.normal;
        gsSky = (bentW > 1.0e-5) ? (skySum / bentW) : 0.0;
        gsAvgHit = (upCnt > 0.0) ? (hitSum / upCnt) : 100.0;
    }
    GroupMemoryBarrierWithGroupSync();

    // Coalesced write of all 32 floats (threads 0..31 write 1 float each).
    if (tid < 27u)
    {
        uint k = tid / 3u;
        uint c = tid - k * 3u;
        rcProbeShOut[probeIdx * RC_SH_WORDS + tid] = gsSh[k][c];
    }
    else if (tid < 30u)
    {
        rcProbeShOut[probeIdx * RC_SH_WORDS + tid] = gsBent[tid - 27u];
    }
    else if (tid == 30u)
    {
        rcProbeShOut[probeIdx * RC_SH_WORDS + 30u] = gsSky;
    }
    else if (tid == 31u)
    {
        rcProbeShOut[probeIdx * RC_SH_WORDS + 31u] = gsAvgHit;
    }
}
