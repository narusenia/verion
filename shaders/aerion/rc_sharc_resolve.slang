// Aerion RC Pass 11: SHaRC v2 Directional Spatial Hash Cache Resolve & Temporal Decay.
// Resolves both L0 incoming hemisphere irradiance (`hashRadiance`: rgb + weight) and L1
// luminance-weighted dominant incident direction (`sharcDir`: dir.xyz + weight) from
// fixed-point atomic deposits, with instant clear on lighting/geometry revisions.

#include "../include/rc_common.slang"

static const float FIXED_SCALE = 1024.0;
static const uint DIR_BIAS = 32768u; // signed offset per sample so InterlockedAdd handles [-1, 1]

// Params (8 words):
// 0 capacity, 1 frame_index, 2 decay [f32], 3 clear_all, 4..7 pad.
StructuredBuffer<uint> params;
RWStructuredBuffer<uint> hashKeys;
RWStructuredBuffer<uint> hashAccum;    // 4 uints/cell: fixed-point sumR, sumG, sumB, sampleCount
RWStructuredBuffer<float> hashRadiance; // 4 floats/cell: radR, radG, radB, weight
RWStructuredBuffer<uint> sharcDirAccum; // 4 uints/cell: biased sumDirX, sumDirY, sumDirZ, dirCount
RWStructuredBuffer<float> sharcDir;     // 4 floats/cell: dirL1.x, dirL1.y, dirL1.z, dirWeight

[shader("compute")]
[numthreads(256, 1, 1)]
void rc_sharc_resolve(uint3 tid : SV_DispatchThreadID)
{
    uint cap = params[0u];
    uint idx = tid.x;
    if (idx >= cap)
        return;

    uint base = idx * 4u;
    if (params[3u] != 0u)
    {
        hashKeys[idx] = 0u;
        hashAccum[base] = 0u;
        hashAccum[base + 1u] = 0u;
        hashAccum[base + 2u] = 0u;
        hashAccum[base + 3u] = 0u;
        hashRadiance[base] = 0.0;
        hashRadiance[base + 1u] = 0.0;
        hashRadiance[base + 2u] = 0.0;
        hashRadiance[base + 3u] = 0.0;
        sharcDirAccum[base] = 0u;
        sharcDirAccum[base + 1u] = 0u;
        sharcDirAccum[base + 2u] = 0u;
        sharcDirAccum[base + 3u] = 0u;
        sharcDir[base] = 0.0;
        sharcDir[base + 1u] = 0.0;
        sharcDir[base + 2u] = 0.0;
        sharcDir[base + 3u] = 0.0;
        return;
    }

    uint rFix = hashAccum[base];
    uint gFix = hashAccum[base + 1u];
    uint bFix = hashAccum[base + 2u];
    uint count = hashAccum[base + 3u];
    if (count > 0u)
    {
        hashAccum[base] = 0u;
        hashAccum[base + 1u] = 0u;
        hashAccum[base + 2u] = 0u;
        hashAccum[base + 3u] = 0u;
    }

    uint dxFix = sharcDirAccum[base];
    uint dyFix = sharcDirAccum[base + 1u];
    uint dzFix = sharcDirAccum[base + 2u];
    uint dCount = sharcDirAccum[base + 3u];
    if (dCount > 0u)
    {
        sharcDirAccum[base] = 0u;
        sharcDirAccum[base + 1u] = 0u;
        sharcDirAccum[base + 2u] = 0u;
        sharcDirAccum[base + 3u] = 0u;
    }

    float decay = clamp(asfloat(params[2u]), 0.0, 0.98);
    float3 prevRad = float3(hashRadiance[base], hashRadiance[base + 1u], hashRadiance[base + 2u]);
    float prevW = hashRadiance[base + 3u];

    if (count > 0u)
    {
        float inv = 1.0 / (float(count) * FIXED_SCALE);
        float3 fresh = float3(float(rFix), float(gFix), float(bFix)) * inv;
        float decW = prevW * decay;
        float nextW = min(decW + float(count), 64.0);
        float alpha = (prevW <= 0.01) ? 1.0 : clamp(max(1.0 - decay, float(count) / max(decW + float(count), 1.0)), 0.05, 1.0);
        float3 nextRad = lerp(prevRad, fresh, alpha);
        hashRadiance[base] = nextRad.x;
        hashRadiance[base + 1u] = nextRad.y;
        hashRadiance[base + 2u] = nextRad.z;
        hashRadiance[base + 3u] = nextW;
    }
    else if (prevW > 0.0)
    {
        float nextW = prevW * decay;
        if (nextW < 0.05)
        {
            hashKeys[idx] = 0u;
            hashRadiance[base] = 0.0;
            hashRadiance[base + 1u] = 0.0;
            hashRadiance[base + 2u] = 0.0;
            hashRadiance[base + 3u] = 0.0;
            sharcDir[base] = 0.0;
            sharcDir[base + 1u] = 0.0;
            sharcDir[base + 2u] = 0.0;
            sharcDir[base + 3u] = 0.0;
            return;
        }
        else
        {
            hashRadiance[base + 3u] = nextW;
        }
    }

    // Resolve L1 luminance-weighted dominant direction vector.
    float3 prevDir = float3(sharcDir[base], sharcDir[base + 1u], sharcDir[base + 2u]);
    float prevDW = sharcDir[base + 3u];
    if (dCount > 0u)
    {
        float fBias = float(dCount) * float(DIR_BIAS);
        float invD = 1.0 / (float(dCount) * RC_SHARC_DIR_SCALE);
        float3 freshDir = float3(float(dxFix) - fBias, float(dyFix) - fBias, float(dzFix) - fBias) * invD;
        freshDir = clamp(freshDir, float3(-1.0), float3(1.0));
        float decDW = prevDW * decay;
        float nextDW = min(decDW + float(dCount), 32.0);
        float alphaD = (prevDW <= 0.01) ? 1.0 : clamp(max(1.0 - decay, float(dCount) / max(decDW + float(dCount), 1.0)), 0.08, 1.0);
        float3 nextDir = lerp(prevDir, freshDir, alphaD);
        sharcDir[base] = nextDir.x;
        sharcDir[base + 1u] = nextDir.y;
        sharcDir[base + 2u] = nextDir.z;
        sharcDir[base + 3u] = nextDW;
    }
    else if (prevDW > 0.0)
    {
        float nextDW = prevDW * decay;
        if (nextDW < 0.05)
        {
            sharcDir[base] = 0.0;
            sharcDir[base + 1u] = 0.0;
            sharcDir[base + 2u] = 0.0;
            sharcDir[base + 3u] = 0.0;
        }
        else
        {
            sharcDir[base + 3u] = nextDW;
        }
    }
}
