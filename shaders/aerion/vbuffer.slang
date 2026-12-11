// Aerion A1 Visibility Buffer pass (Vertex + Fragment).
// Writes `(instanceId, primId)` to an `RG32Uint` render target alongside hardware `Depth32Float`
// depth testing, reading directly from Verion's flat `positions`, `uvs`, `instances`, `materials`
// and `TexHeap` tables with alpha-cutout support.

#include "../include/tex_heap.slang"

struct VBufCamera
{
    float4x4 viewProj;
    uint hasTranslucent;
    uint _pad0;
    uint _pad1;
    uint _pad2;
};

ConstantBuffer<VBufCamera> cam;
StructuredBuffer<float> positions; // xyz per vertex
StructuredBuffer<float> uvs;       // uv per vertex
StructuredBuffer<uint> instances;  // 16 words per instance (vo, io, mat, eb, 12x float row-major 3x4)
StructuredBuffer<float> materials; // 24 words per material (22 = opacity, 23 = opacity tex + 1)

struct VsOut
{
    float4 clipPos : SV_Position;
    nointerpolation uint instanceId : INSTANCE_ID;
    float2 uv : TEXCOORD0;
};

float3 transformPoint(uint base, float3 p)
{
    float3 r;
    for (uint row = 0; row < 3; row++)
    {
        uint o = base + 4u * row;
        r[row] = asfloat(instances[o]) * p.x
            + asfloat(instances[o + 1u]) * p.y
            + asfloat(instances[o + 2u]) * p.z
            + asfloat(instances[o + 3u]);
    }
    return r;
}

[shader("vertex")]
VsOut vsMain(
    uint rawVid : SV_VertexID,
    uint relIid : SV_InstanceID,
    uint baseIid : SV_StartInstanceLocation)
{
    uint iid = baseIid + relIid;
    uint vo = instances[iid * 16u];
    uint vid = rawVid + vo;
    float3 pObj = float3(positions[3u * vid], positions[3u * vid + 1u], positions[3u * vid + 2u]);
    float3 pWorld = transformPoint(iid * 16u + 4u, pObj);

    VsOut o;
    o.clipPos = mul(cam.viewProj, float4(pWorld, 1.0));
    o.instanceId = iid;
    o.uv = float2(uvs[2u * vid], uvs[2u * vid + 1u]);
    return o;
}

[shader("fragment")]
uint2 fsMain(VsOut inp, uint primId : SV_PrimitiveID) : SV_Target0
{
    if (cam.hasTranslucent != 0u)
    {
        uint mi = instances[inp.instanceId * 16u + 2u] * 24u;
        float op = materials[mi + 22u];
        uint tex = uint(materials[mi + 23u]);
        if (tex > 0u && op > 0.0)
        {
            op *= texHeap.textures[NonUniformResourceIndex(tex - 1u)]
                .Sample(texHeap.linearSampler, inp.uv)
                .x;
        }
        if (op < 0.005)
            discard;
    }
    return uint2(inp.instanceId, primId);
}
