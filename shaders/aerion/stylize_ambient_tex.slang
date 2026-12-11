// Aerion fast texture-based ambient GI reduction for HybridSurface::gi.
// Reads low-res RGBA16F `lowIndirect` + `lowIds` + `lowAlbedoDepth` instead of strided 65-float
// `hiLighting`, eliminating the 540 MB native lighting buffer dependency when `HybridSurface::gi > 0`.

// Params (4 words): 0 lowW, 1 lowH, 2 matCount, 3 hasIndirect.
StructuredBuffer<uint> params;
Texture2D<float4> lowIndirect;
Texture2D<uint2> lowIds;
StructuredBuffer<float> lowAlbedoDepth;
RWStructuredBuffer<uint> ambientSums;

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
    if (matId == 0u || matId > matCount)
        return;
    uint base = ((bank * matCount) + (matId - 1u)) * 6u;
    atomicAddF32(base + 0u, ind.x);
    atomicAddF32(base + 1u, ind.y);
    atomicAddF32(base + 2u, ind.z);
    atomicAddF32(base + 3u, alb.x);
    atomicAddF32(base + 4u, alb.y);
    atomicAddF32(base + 5u, alb.z);
}

[shader("compute")]
[numthreads(64, 1, 1)]
void stylize_ambient_tex(uint3 tid : SV_DispatchThreadID)
{
    uint w = params[0u];
    uint h = params[1u];
    uint pixels = w * h;
    uint start = tid.x * 64u;
    if (start >= pixels)
        return;
    uint end = min(start + 64u, pixels);
    uint matCount = params[2u];
    bool hasIndirect = params[3u] != 0u;
    uint bank = tid.x & 7u;

    uint curMat = 0u;
    float3 accInd = float3(0.0);
    float3 accAlb = float3(0.0);

    for (uint i = start; i < end; i++)
    {
        uint x = i % w;
        uint y = i / w;
        uint id = lowIds.Load(int3(int(x), int(y), 0)).y;
        if (id == 0u)
            continue;
        float3 ind = hasIndirect ? lowIndirect.Load(int3(int(x), int(y), 0)).rgb : float3(0.0);
        float3 alb = float3(lowAlbedoDepth[4u * i], lowAlbedoDepth[4u * i + 1u], lowAlbedoDepth[4u * i + 2u]);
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
