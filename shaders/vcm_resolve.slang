// Verion RT (M9, ADR-0031): Stage 3 — Resolve Light Image (t=1 splats) into `accum` and clear
// per-iteration atomic buffers (`vcmLightImage`, `vcmCounters`) for the next VCM iteration.

StructuredBuffer<uint> vcmParams;      // 0: 64-word VCM parameter block
StructuredBuffer<uint> params;         // 1: standard PT params (width in [0], height in [1])
RWStructuredBuffer<uint> vcmLightImage;// 2: atomic FP32 RGB splats (3 u32 words per pixel)
RWStructuredBuffer<float> accum;       // 3: running radiance sum (3 floats per pixel)
RWStructuredBuffer<uint> vcmCounters;  // 4: 16-word atomic counters

[shader("compute")]
[numthreads(8, 8, 1)]
void vcm_resolve(uint3 tid : SV_DispatchThreadID)
{
    uint w = params[0];
    uint h = params[1];
    if (tid.x >= w || tid.y >= h)
        return;

    uint pixel = tid.y * w + tid.x;
    uint o = 3u * pixel;
    float invNLight = asfloat(vcmParams[23]);

    float3 lt = float3(
        asfloat(vcmLightImage[o]),
        asfloat(vcmLightImage[o + 1u]),
        asfloat(vcmLightImage[o + 2u])
    ) * invNLight;

    if (!any(isnan(lt)) && !any(isinf(lt)))
    {
        accum[o] += lt.x;
        accum[o + 1u] += lt.y;
        accum[o + 2u] += lt.z;
    }

    // Clear light image splat buffer for next iteration.
    vcmLightImage[o] = 0u;
    vcmLightImage[o + 1u] = 0u;
    vcmLightImage[o + 2u] = 0u;

    // Reset atomic vertex counters once per dispatch.
    if (pixel == 0u)
    {
        for (uint i = 0u; i < 16u; i++)
            vcmCounters[i] = 0u;
    }
}
