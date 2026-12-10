// Reduction pass for HybridSurface::gi: sums indirect diffuse and albedo per material across
// the image into 8 banks using CAS float atomics, avoiding any GPU->CPU readback of lighting AOVs.

StructuredBuffer<uint> stylizeParams;
StructuredBuffer<float> lighting;
StructuredBuffer<float> pixelStats;
StructuredBuffer<float> albedoDepth;
StructuredBuffer<uint> materialIds;
RWStructuredBuffer<uint> ambientSums;

static const uint LIGHTING_STRIDE = 65;

void atomicAddF32(uint idx, float val)
{
    if (val == 0.0)
        return;
    uint oldVal = ambientSums[idx];
    while (true)
    {
        uint newVal = asuint(asfloat(oldVal) + val);
        uint prev;
        InterlockedCompareExchange(ambientSums[idx], oldVal, newVal, prev);
        if (prev == oldVal)
            break;
        oldVal = prev;
    }
}

void flushMaterial(uint bank, uint matCount, uint matId, float3 ind, float3 alb)
{
    if (matId == 0 || matId > matCount)
        return;
    uint base = ((bank * matCount) + (matId - 1)) * 6;
    atomicAddF32(base + 0, ind.x);
    atomicAddF32(base + 1, ind.y);
    atomicAddF32(base + 2, ind.z);
    atomicAddF32(base + 3, alb.x);
    atomicAddF32(base + 4, alb.y);
    atomicAddF32(base + 5, alb.z);
}

[shader("compute")]
[numthreads(64, 1, 1)]
void stylize_ambient(uint3 tid : SV_DispatchThreadID)
{
    uint pixels = stylizeParams[0] * stylizeParams[1];
    uint start = tid.x * 64u;
    if (start >= pixels)
        return;
    uint end = min(start + 64u, pixels);
    uint matCount = stylizeParams[21];
    uint bank = tid.x & 7u;
    bool adaptive = stylizeParams[3] != 0;
    float fixedInv = 1.0 / float(max(stylizeParams[2], 1u));

    uint curMat = 0;
    float3 accInd = float3(0.0);
    float3 accAlb = float3(0.0);

    for (uint i = start; i < end; i++)
    {
        uint id = materialIds[i];
        if (id == 0)
            continue;
        float invS = adaptive ? (1.0 / max(pixelStats[3 * i], 1.0)) : fixedInv;
        uint lo = i * LIGHTING_STRIDE;
        float3 ind = float3(lighting[lo + 3], lighting[lo + 4], lighting[lo + 5]) * invS;
        float3 alb = float3(albedoDepth[4 * i], albedoDepth[4 * i + 1], albedoDepth[4 * i + 2]);
        if (id != curMat)
        {
            flushMaterial(bank, matCount, curMat, accInd, accAlb);
            curMat = id;
            accInd = ind;
            accAlb = alb;
        }
        else
        {
            accInd += ind;
            accAlb += alb;
        }
    }
    flushMaterial(bank, matCount, curMat, accInd, accAlb);
}
