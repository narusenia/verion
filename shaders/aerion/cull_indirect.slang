// Aerion A5 GPU-Driven Frustum + Hi-Z Occlusion Culling & Indirect Draw Argument generation.
// Emits 20-byte indexed indirect draw commands matching both Metal
// (`MTLDrawIndexedPrimitivesIndirectArguments`) and Vulkan (`VkDrawIndexedIndirectCommand`).

// Params (48 words):
//  0..23: 6 inward-pointing normalized frustum planes (6 * float4)
// 24..39: prevViewProj column-major 4x4 matrix (4 * float4 columns)
//     40: instanceCount
//     41: enableFrustum (0/1)
//     42: enableHiZ (0/1)
//     43: hizW (mip 0 width)
//     44: hizH (mip 0 height)
//     45: hizMips (number of mip levels in prevHiZ)
//     46: hizBias [f32]
//     47: pad
StructuredBuffer<uint> params;
StructuredBuffer<uint> drawItems;        // 4 words/inst: indexCount, indexOffset, vertexOffset, instanceIndex
StructuredBuffer<float4> instanceBounds; // 2 float4s/inst: min_xyz, max_xyz
Texture2D<float> prevHiZ;
RWStructuredBuffer<uint> indirectArgs;   // 5 words/inst: indexCount, instanceCount, indexStart, baseVertex, baseInstance
RWStructuredBuffer<uint> cullCounters;   // 4 words: total, visible, frustumCulled, hizCulled

float pf(uint i) { return asfloat(params[i]); }

float4 mulColMajor(uint base, float4 v)
{
    float4 c0 = float4(pf(base + 0u), pf(base + 1u), pf(base + 2u), pf(base + 3u));
    float4 c1 = float4(pf(base + 4u), pf(base + 5u), pf(base + 6u), pf(base + 7u));
    float4 c2 = float4(pf(base + 8u), pf(base + 9u), pf(base + 10u), pf(base + 11u));
    float4 c3 = float4(pf(base + 12u), pf(base + 13u), pf(base + 14u), pf(base + 15u));
    return c0 * v.x + c1 * v.y + c2 * v.z + c3 * v.w;
}

bool frustumVisible(float3 bmin, float3 bmax)
{
    for (uint p = 0u; p < 6u; p++)
    {
        uint o = p * 4u;
        float4 pl = float4(pf(o), pf(o + 1u), pf(o + 2u), pf(o + 3u));
        float3 pv = float3(
            pl.x >= 0.0 ? bmax.x : bmin.x,
            pl.y >= 0.0 ? bmax.y : bmin.y,
            pl.z >= 0.0 ? bmax.z : bmin.z);
        if (dot(pl.xyz, pv) + pl.w < 0.0)
            return false;
    }
    return true;
}

bool hizOccluded(float3 bmin, float3 bmax, uint hizW, uint hizH, uint hizMips, float bias)
{
    float2 uvMin = float2(1.0, 1.0);
    float2 uvMax = float2(0.0, 0.0);
    float minZ = 1.0;

    for (uint i = 0u; i < 8u; i++)
    {
        float3 corner = float3(
            (i & 1u) != 0u ? bmax.x : bmin.x,
            (i & 2u) != 0u ? bmax.y : bmin.y,
            (i & 4u) != 0u ? bmax.z : bmin.z);
        float4 clip = mulColMajor(24u, float4(corner, 1.0));
        if (clip.w <= 1.0e-4)
            return false; // Crossing or behind near plane: keep conservatively visible.
        float3 ndc = clip.xyz / clip.w;
        float2 uv = float2(0.5 * (ndc.x + 1.0), 0.5 * (1.0 - ndc.y));
        uvMin = min(uvMin, uv);
        uvMax = max(uvMax, uv);
        minZ = min(minZ, ndc.z);
    }

    if (minZ <= 0.0)
        return false;
    // If the AABB projects outside the previous screen (e.g. newly panning into view), keep visible.
    if (uvMin.x < 0.0 || uvMin.y < 0.0 || uvMax.x > 1.0 || uvMax.y > 1.0)
        return false;

    uvMin = saturate(uvMin);
    uvMax = saturate(uvMax);
    float spanX = max((uvMax.x - uvMin.x) * float(hizW), 1.0);
    float spanY = max((uvMax.y - uvMin.y) * float(hizH), 1.0);
    float maxSpan = max(spanX, spanY);
    uint mip = uint(clamp(ceil(log2(maxSpan)), 0.0, float(max(hizMips, 1u) - 1u)));

    uint mw = max(hizW >> mip, 1u);
    uint mh = max(hizH >> mip, 1u);
    int x0 = clamp(int(floor(uvMin.x * float(mw))), 0, int(mw) - 1);
    int y0 = clamp(int(floor(uvMin.y * float(mh))), 0, int(mh) - 1);
    int x1 = clamp(int(floor(uvMax.x * float(mw))), 0, int(mw) - 1);
    int y1 = clamp(int(floor(uvMax.y * float(mh))), 0, int(mh) - 1);

    float d00 = prevHiZ.Load(int3(x0, y0, int(mip)));
    float d10 = prevHiZ.Load(int3(x1, y0, int(mip)));
    float d01 = prevHiZ.Load(int3(x0, y1, int(mip)));
    float d11 = prevHiZ.Load(int3(x1, y1, int(mip)));
    float hizMax = max(max(d00, d10), max(d01, d11));
    return minZ > hizMax + bias;
}

[shader("compute")]
[numthreads(64, 1, 1)]
void cull_indirect(uint3 tid : SV_DispatchThreadID)
{
    uint idx = tid.x;
    uint count = params[40u];
    if (idx >= count)
        return;

    uint dBase = idx * 4u;
    uint indexCount = drawItems[dBase];
    uint indexOffset = drawItems[dBase + 1u];
    uint instanceIndex = drawItems[dBase + 3u];

    uint dummy;
    InterlockedAdd(cullCounters[0u], 1u, dummy);

    bool visible = (indexCount > 0u);
    if (visible)
    {
        float3 bmin = instanceBounds[2u * idx].xyz;
        float3 bmax = instanceBounds[2u * idx + 1u].xyz;
        if (params[41u] != 0u && !frustumVisible(bmin, bmax))
        {
            visible = false;
            InterlockedAdd(cullCounters[2u], 1u, dummy);
        }
        else if (params[42u] != 0u && hizOccluded(bmin, bmax, params[43u], params[44u], params[45u], pf(46u)))
        {
            visible = false;
            InterlockedAdd(cullCounters[3u], 1u, dummy);
        }
    }

    if (visible)
        InterlockedAdd(cullCounters[1u], 1u, dummy);

    uint aBase = idx * 5u;
    indirectArgs[aBase] = indexCount;
    indirectArgs[aBase + 1u] = visible ? 1u : 0u;
    indirectArgs[aBase + 2u] = indexOffset;
    indirectArgs[aBase + 3u] = 0u;
    indirectArgs[aBase + 4u] = instanceIndex;
}
