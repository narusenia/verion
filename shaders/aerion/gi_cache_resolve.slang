// Aerion A4 World-Space Spatial Hash Grid Radiance Cache Resolve & Temporal Decay pass.
// Decodes per-frame fixed-point atomic deposits into floating-point multi-bounce incident
// hemisphere radiance (`E_indirect / PI`), applies temporal EMA decay, and evicts stale cells.

static const float FIXED_SCALE = 1024.0;

// Params (8 words):
// 0 capacity, 1 frame_index, 2 decay [f32], 3 clear_all, 4..7 pad.
StructuredBuffer<uint> params;
RWStructuredBuffer<uint> hashKeys;
RWStructuredBuffer<uint> hashAccum;    // 4 uints/cell: fixed-point sumR, sumG, sumB, sampleCount
RWStructuredBuffer<float> hashRadiance; // 4 floats/cell: radR, radG, radB, weight

[shader("compute")]
[numthreads(256, 1, 1)]
void gi_cache_resolve(uint3 tid : SV_DispatchThreadID)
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
        return;
    }

    uint rFix = hashAccum[base];
    uint gFix = hashAccum[base + 1u];
    uint bFix = hashAccum[base + 2u];
    uint count = hashAccum[base + 3u];
    // Reset accumulator for next frame's atomic deposits.
    if (count > 0u)
    {
        hashAccum[base] = 0u;
        hashAccum[base + 1u] = 0u;
        hashAccum[base + 2u] = 0u;
        hashAccum[base + 3u] = 0u;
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
        }
        else
        {
            hashRadiance[base + 3u] = nextW;
        }
    }
}
