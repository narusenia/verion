// GPU Stylization Pass (REQ-STY-007): mirrors `verion-stylization::stylize_image` on the GPU
// directly from the accumulated lighting AOVs and G-Buffer, eliminating 260 bytes/px readback.

StructuredBuffer<uint> stylizeParams;
StructuredBuffer<float> lighting;
StructuredBuffer<float> pixelStats;
StructuredBuffer<float> normals;
StructuredBuffer<float> albedoDepth;
StructuredBuffer<uint> materialIds;
StructuredBuffer<uint> stylizeHeaders;
StructuredBuffer<uint> stylizeLayers;
StructuredBuffer<float> stylizeData;
StructuredBuffer<uint> stylizeTexInfo;
StructuredBuffer<float> stylizeTexels;
StructuredBuffer<uint> ambientSums;
RWStructuredBuffer<float> outColor;
StructuredBuffer<uint> objectIds;
StructuredBuffer<uint> instances;
StructuredBuffer<float> uvSdf;
StructuredBuffer<float> tangents;

#include "include/stylize_core.slang"

[shader("compute")]
[numthreads(8, 8, 1)]
void stylize(uint3 tid : SV_DispatchThreadID)
{
    uint w = stylizeParams[0u];
    uint h = stylizeParams[1u];
    if (tid.x >= w || tid.y >= h)
        return;
    uint pixel = tid.y * w + tid.x;
    uint lo = pixel * LIGHTING_STRIDE;

    float invS = stylizeParams[3u] != 0u
        ? (1.0 / max(pixelStats[3u * pixel], 1.0))
        : (1.0 / float(max(stylizeParams[2u], 1u)));

    float3 directDiffuse = float3(lighting[lo], lighting[lo + 1u], lighting[lo + 2u]) * invS;
    float3 indirectDiffuse = float3(lighting[lo + 3u], lighting[lo + 4u], lighting[lo + 5u]) * invS;
    float3 physSpecular = float3(lighting[lo + 6u], lighting[lo + 7u], lighting[lo + 8u]) * invS;
    float3 transmission = float3(lighting[lo + 9u], lighting[lo + 10u], lighting[lo + 11u]) * invS;
    float3 emission = float3(lighting[lo + 12u], lighting[lo + 13u], lighting[lo + 14u]) * invS;

    uint matId = materialIds[pixel];
    if (matId == 0u || matId > stylizeParams[21u])
    {
        float3 sum = directDiffuse + indirectDiffuse + physSpecular + transmission + emission;
        outColor[3u * pixel] = sum.x;
        outColor[3u * pixel + 1u] = sum.y;
        outColor[3u * pixel + 2u] = sum.z;
        return;
    }

    // Fast path for unstylized materials: skip all 48 light-slot floats and G-buffer loads.
    uint ho = (matId - 1u) * HEADER_WORDS;
    uint layerFlags = stylizeHeaders[ho + 18u];
    if ((layerFlags & FLAG_ACTIVE) == 0u)
    {
        float3 sum = directDiffuse + indirectDiffuse + physSpecular + transmission + emission;
        outColor[3u * pixel] = sum.x;
        outColor[3u * pixel + 1u] = sum.y;
        outColor[3u * pixel + 2u] = sum.z;
        return;
    }

    uint slotWord = stylizeParams[37u];
    uint slotMask = (slotWord & 0x10u) != 0u ? (slotWord & 0xFu) : 0xFu;

    StySlots sl;
    for (uint s = 0u; s < LIGHT_SLOTS; s++)
    {
        sl.u[s] = float3(0.0);
        sl.resp[s] = 0.0;
        sl.s[s] = float3(0.0);
        sl.dir[s] = float3(0.0);
        sl.lit[s] = 0.0;
    }
    if ((layerFlags & FLAG_SLOTS) != 0u)
    {
        for (uint s = 0u; s < LIGHT_SLOTS; s++)
        {
            if ((slotMask & (1u << s)) == 0u)
                continue;
            uint so = lo + 17u + SLOT_WORDS * s;
            sl.u[s] = float3(lighting[so], lighting[so + 1u], lighting[so + 2u]) * invS;
            float lu = lighting[so + 3u];
            sl.resp[s] = lu > 0.0 ? (lighting[so + 4u] / lu) : 0.0;
            float3 sp = float3(lighting[so + 5u], lighting[so + 6u], lighting[so + 7u]);
            sl.s[s] = sp * invS;
            float wd = lu + styLum(sp);
            if (wd > 0.0)
            {
                float invWd = 1.0 / wd;
                sl.dir[s] = float3(lighting[so + 8u], lighting[so + 9u], lighting[so + 10u]) * invWd;
                sl.lit[s] = lighting[so + 11u] * invWd;
            }
        }
    }

    float3 fin = evalStylizePixel(
        tid.xy, w, h, pixel, matId, layerFlags, slotMask,
        directDiffuse, indirectDiffuse, physSpecular, transmission, emission, sl);
    outColor[3u * pixel] = fin.x;
    outColor[3u * pixel + 1u] = fin.y;
    outColor[3u * pixel + 2u] = fin.z;
}
