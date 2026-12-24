// Aerion A3 Lightweight Native-Resolution G-Buffer Resolve (no RayQuery / no BSDF).
// Decodes native V-Buffer `(instanceId, primId)` into Verion-compatible G-Buffer buffers at high
// occupancy so decoupled upscaling keeps native-resolution normals, depth, albedo, UV, FaceSDF,
// tangent, and outlines crisp.

#include "../include/tex_heap.slang"

static const uint INVALID_VIS = 0xFFFFFFFFu;

Texture2D<uint2> vbuffer;
StructuredBuffer<float> positions;
StructuredBuffer<float> prevPositions;
StructuredBuffer<uint> indices;
StructuredBuffer<uint> instances;
StructuredBuffer<float> prevInstances;
StructuredBuffer<float> materials;
StructuredBuffer<float> uvs;
StructuredBuffer<float> vnormals;
StructuredBuffer<float> vfaceSdf;
// Reuses the same 52-word params layout as resolve_direct.slang.
StructuredBuffer<uint> params;

RWStructuredBuffer<float> normalsOut;
RWStructuredBuffer<float> albedoDepth;
RWStructuredBuffer<uint> objectIds;
RWStructuredBuffer<uint> materialIds;
RWStructuredBuffer<float> coverage;
RWStructuredBuffer<float> motionOut;
RWStructuredBuffer<float> uvSdfOut;
RWStructuredBuffer<float> tangentOut;
RWTexture2D<float4> texGuideOut;
RWTexture2D<uint2> texIdsOut;

float pf(uint i) { return asfloat(params[i]); }
float3 vertexPos(uint v) { return float3(positions[3u * v], positions[3u * v + 1u], positions[3u * v + 2u]); }
float3 prevVertexPos(uint v) { return float3(prevPositions[3u * v], prevPositions[3u * v + 1u], prevPositions[3u * v + 2u]); }
float3 vertexNormal(uint v) { return float3(vnormals[3u * v], vnormals[3u * v + 1u], vnormals[3u * v + 2u]); }

struct InstXform
{
    float4 r0;
    float4 r1;
    float4 r2;
};

InstXform loadInstXform(uint base)
{
    InstXform xf;
    xf.r0 = float4(asfloat(instances[base]), asfloat(instances[base + 1u]), asfloat(instances[base + 2u]), asfloat(instances[base + 3u]));
    xf.r1 = float4(asfloat(instances[base + 4u]), asfloat(instances[base + 5u]), asfloat(instances[base + 6u]), asfloat(instances[base + 7u]));
    xf.r2 = float4(asfloat(instances[base + 8u]), asfloat(instances[base + 9u]), asfloat(instances[base + 10u]), asfloat(instances[base + 11u]));
    return xf;
}

float3 xformPoint(InstXform xf, float3 p)
{
    return float3(
        dot(xf.r0.xyz, p) + xf.r0.w,
        dot(xf.r1.xyz, p) + xf.r1.w,
        dot(xf.r2.xyz, p) + xf.r2.w);
}

float3 xformNormal(InstXform xf, float3 n)
{
    float3 c0 = cross(xf.r1.xyz, xf.r2.xyz);
    float s = dot(xf.r0.xyz, c0) < 0.0 ? -1.0 : 1.0;
    return s * float3(dot(c0, n), dot(cross(xf.r2.xyz, xf.r0.xyz), n), dot(cross(xf.r0.xyz, xf.r1.xyz), n));
}

float3 pixelRay(float2 px, uint w, uint h, float t, float aspect, bool isOrtho, out float3 org, out float3 camDir)
{
    float u = (2.0 * px.x / float(w) - 1.0 + pf(17u)) * aspect * t;
    float v = (1.0 - 2.0 * px.y / float(h) + pf(18u)) * t;
    camDir = isOrtho ? float3(0.0, 0.0, -1.0) : normalize(float3(u, v, -1.0));
    float3 localOrg = isOrtho ? float3(u, v, 0.0) : float3(0.0);
    float3 worldDir;
    for (uint r = 0u; r < 3u; r++)
    {
        uint o = 21u + 4u * r;
        worldDir[r] = pf(o) * camDir.x + pf(o + 1u) * camDir.y + pf(o + 2u) * camDir.z;
        org[r] = pf(o) * localOrg.x + pf(o + 1u) * localOrg.y + pf(o + 2u) * localOrg.z + pf(o + 3u);
    }
    return normalize(worldDir);
}

float2 projectPrevPoint(float3 pPrevWorld, float w, float h, float aspect, float2 curPx)
{
    bool prevOrtho = (params[58u] & 2u) != 0u;
    float3 pc;
    for (uint r = 0u; r < 3u; r++)
    {
        uint o = 33u + 4u * r;
        pc[r] = pf(o) * pPrevWorld.x + pf(o + 1u) * pPrevWorld.y + pf(o + 2u) * pPrevWorld.z + pf(o + 3u);
    }
    if (pc.z >= -1.0e-6)
        return float2(0.0, 0.0);
    float prevTan = pf(13u);
    float u = prevOrtho ? pc.x : (pc.x / (-pc.z));
    float v = prevOrtho ? pc.y : (pc.y / (-pc.z));
    float ndcX = u / (aspect * prevTan) - pf(19u);
    float ndcY = v / prevTan - pf(20u);
    return float2(0.5 * (ndcX + 1.0) * w, 0.5 * (1.0 - ndcY) * h) - curPx;
}

float2 projectPrevDir(float3 worldDir, float w, float h, float aspect, float2 curPx)
{
    if ((params[58u] & 2u) != 0u)
        return float2(0.0, 0.0);
    float3 pc;
    for (uint r = 0u; r < 3u; r++)
    {
        uint o = 33u + 4u * r;
        pc[r] = pf(o) * worldDir.x + pf(o + 1u) * worldDir.y + pf(o + 2u) * worldDir.z;
    }
    if (pc.z >= -1.0e-6)
        return float2(0.0, 0.0);
    float prevTan = pf(13u);
    float u = pc.x / (-pc.z);
    float v = pc.y / (-pc.z);
    float ndcX = u / (aspect * prevTan) - pf(19u);
    float ndcY = v / prevTan - pf(20u);
    return float2(0.5 * (ndcX + 1.0) * w, 0.5 * (1.0 - ndcY) * h) - curPx;
}

bool intersectTriPlane(float3 org, float3 dir, float3 p0, float3 e1, float3 e2, out float t, out float2 bary)
{
    float3 h = cross(dir, e2);
    float a = dot(e1, h);
    if (abs(a) < 1.0e-12)
    {
        t = 0.0;
        bary = float2(1.0 / 3.0, 1.0 / 3.0);
        return false;
    }
    float f = 1.0 / a;
    float3 s = org - p0;
    float u = f * dot(s, h);
    float3 q = cross(s, e1);
    float v = f * dot(dir, q);
    t = f * dot(e2, q);
    bary = float2(u, v);
    return true;
}

float2 clampBary(float2 b)
{
    float b1 = max(b.x, 0.0);
    float b2 = max(b.y, 0.0);
    float sum = b1 + b2;
    if (sum > 1.0)
    {
        b1 /= sum;
        b2 /= sum;
    }
    return float2(b1, b2);
}

[shader("compute")]
[numthreads(8, 8, 1)]
void resolve_gbuffer(uint3 tid : SV_DispatchThreadID)
{
    uint w = params[0u];
    uint h = params[1u];
    if (tid.x >= w || tid.y >= h)
        return;

    uint pixel = tid.y * w + tid.x;
    bool needExtra = (params[47u] & 2u) != 0u;
    uint2 vis = vbuffer.Load(int3(tid.xy, 0));
    if (vis.x == INVALID_VIS)
    {
        normalsOut[3u * pixel] = 0.0;
        normalsOut[3u * pixel + 1u] = 0.0;
        normalsOut[3u * pixel + 2u] = 0.0;
        albedoDepth[4u * pixel] = 0.0;
        albedoDepth[4u * pixel + 1u] = 0.0;
        albedoDepth[4u * pixel + 2u] = 0.0;
        albedoDepth[4u * pixel + 3u] = 0.0;
        objectIds[pixel] = 0u;
        materialIds[pixel] = 0u;
        coverage[pixel] = 0.0;
        if (needExtra)
        {
            uvSdfOut[3u * pixel] = 0.0;
            uvSdfOut[3u * pixel + 1u] = 0.0;
            uvSdfOut[3u * pixel + 2u] = -1.0;
            tangentOut[3u * pixel] = 0.0;
            tangentOut[3u * pixel + 1u] = 0.0;
            tangentOut[3u * pixel + 2u] = 0.0;
        }
        texGuideOut[tid.xy] = float4(0.0, 0.0, 0.0, 0.0);
        texIdsOut[tid.xy] = uint2(0u, 0u);
        return;
    }

    float tanHalf = pf(2u);
    bool isOrtho = (params[58u] & 1u) != 0u;
    float pixelAspect = pf(59u) > 0.0 ? pf(59u) : 1.0;
    float aspect = (float(w) / float(h)) * pixelAspect;
    float2 jitter = float2(pf(50u), pf(51u));
    float2 pxRay = float2(float(tid.x) + 0.5 - jitter.x, float(tid.y) + 0.5 - jitter.y);
    float3 org, camDir;
    float3 rayDir = pixelRay(pxRay, w, h, tanHalf, aspect, isOrtho, org, camDir);

    uint instance = vis.x;
    uint prim = vis.y;
    uint inst = instance * 16u;
    if (((instances[inst + 3u] >> 24u) & 0x20u) != 0u)
    {
        normalsOut[3u * pixel] = 0.0;
        normalsOut[3u * pixel + 1u] = 0.0;
        normalsOut[3u * pixel + 2u] = 0.0;
        albedoDepth[4u * pixel] = 0.0;
        albedoDepth[4u * pixel + 1u] = 0.0;
        albedoDepth[4u * pixel + 2u] = 0.0;
        albedoDepth[4u * pixel + 3u] = 0.0;
        objectIds[pixel] = 0u;
        materialIds[pixel] = 0u;
        coverage[pixel] = 0.0;
        texGuideOut[tid.xy] = float4(0.0, 0.0, 0.0, 0.0);
        texIdsOut[tid.xy] = uint2(0u, 0u);
        return;
    }
    uint vo = instances[inst];
    uint tri = instances[inst + 1u] + 3u * prim;
    uint matIdx = instances[inst + 2u];
    uint mi = matIdx * 44u;

    uint i0 = indices[tri] + vo;
    uint i1 = indices[tri + 1u] + vo;
    uint i2 = indices[tri + 2u] + vo;

    InstXform xf = loadInstXform(inst + 4u);
    float3 p0 = xformPoint(xf, vertexPos(i0));
    float3 p1 = xformPoint(xf, vertexPos(i1));
    float3 p2 = xformPoint(xf, vertexPos(i2));
    float3 e1 = p1 - p0;
    float3 e2 = p2 - p0;

    float hitT;
    float2 rawBary;
    intersectTriPlane(org, rayDir, p0, e1, e2, hitT, rawBary);
    float2 bary = clampBary(rawBary);
    float b1 = bary.x;
    float b2 = bary.y;
    float b0 = 1.0 - b1 - b2;
    float depth = max(hitT, 0.0) * (-camDir.z);

    float3 ng = normalize(cross(e1, e2));
    bool outside = dot(ng, rayDir) <= 0.0;
    float3 ns = ng;
    float3 nsObj = b0 * vertexNormal(i0) + b1 * vertexNormal(i1) + b2 * vertexNormal(i2);
    if (dot(nsObj, nsObj) > 1.0e-12)
    {
        ns = normalize(xformNormal(xf, nsObj));
        if (dot(ns, ng) < 0.0)
            ns = -ns;
    }
    float3 gbufNormal = outside ? ns : -ns;

    uint matFlags = asuint(materials[mi + 35u]);
    float3 albedo = float3(materials[mi], materials[mi + 1u], materials[mi + 2u]);
    if ((matFlags & 1u) != 0u)
    {
        float3 vc0 = float3(uvs[8u * i0 + 4u], uvs[8u * i0 + 5u], uvs[8u * i0 + 6u]);
        float3 vc1 = float3(uvs[8u * i1 + 4u], uvs[8u * i1 + 5u], uvs[8u * i1 + 6u]);
        float3 vc2 = float3(uvs[8u * i2 + 4u], uvs[8u * i2 + 5u], uvs[8u * i2 + 6u]);
        albedo *= b0 * vc0 + b1 * vc1 + b2 * vc2;
    }
    uint texBase = uint(materials[mi + 10u]);
    uint texNm = uint(materials[mi + 13u]);
    float2 uv0 = float2(0.0);
    float2 d1 = float2(0.0);
    float2 d2 = float2(0.0);
    float2 uv = float2(0.0);
    if (texBase > 0u || texNm > 0u || needExtra)
    {
        uv0 = float2(uvs[8u * i0], uvs[8u * i0 + 1u]);
        float2 uv1 = float2(uvs[8u * i1], uvs[8u * i1 + 1u]);
        float2 uv2 = float2(uvs[8u * i2], uvs[8u * i2 + 1u]);
        d1 = uv1 - uv0;
        d2 = uv2 - uv0;
        uv = uv0 + b1 * d1 + b2 * d2;
    }
    if (texBase > 0u || texNm > 0u)
    {
        float3 orgX, orgY, camDirX, camDirY;
        float3 rayDirX = pixelRay(pxRay + float2(1.0, 0.0), w, h, tanHalf, aspect, isOrtho, orgX, camDirX);
        float3 rayDirY = pixelRay(pxRay + float2(0.0, 1.0), w, h, tanHalf, aspect, isOrtho, orgY, camDirY);
        float tX, tY;
        float2 baryX, baryY;
        bool okX = intersectTriPlane(orgX, rayDirX, p0, e1, e2, tX, baryX);
        bool okY = intersectTriPlane(orgY, rayDirY, p0, e1, e2, tY, baryY);
        float2 dUVdx = okX ? ((uv0 + baryX.x * d1 + baryX.y * d2) - uv) : float2(0.0);
        float2 dUVdy = okY ? ((uv0 + baryY.x * d1 + baryY.y * d2) - uv) : float2(0.0);
        float lx = length(dUVdx);
        if (lx > 0.5) dUVdx *= (0.5 / lx);
        float ly = length(dUVdy);
        if (ly > 0.5) dUVdy *= (0.5 / ly);
        if (texBase > 0u)
        {
            albedo *= texHeap.textures[NonUniformResourceIndex(texBase - 1u)]
                .SampleGrad(texHeap.linearSampler, uv, dUVdx, dUVdy)
                .rgb;
        }
        if (texNm > 0u)
        {
            float det = d1.x * d2.y - d2.x * d1.y;
            float3 dPdu = (e1 * d2.y - e2 * d1.y) / det;
            float3 dPdv = (e2 * d1.x - e1 * d2.x) / det;
            float3 tg = dPdu - ns * dot(ns, dPdu);
            if (abs(det) > 1.0e-20 && dot(tg, tg) > 1.0e-20)
            {
                tg = normalize(tg);
                float3 bt = cross(ns, tg);
                if (dot(bt, dPdv) > 0.0)
                    bt = -bt;
                float3 nt = texHeap.textures[NonUniformResourceIndex(texNm - 1u)]
                    .SampleGrad(texHeap.linearSampler, uv, dUVdx, dUVdy)
                    .rgb * 2.0 - 1.0;
                ns = normalize(nt.x * materials[mi + 14u] * tg + nt.y * materials[mi + 14u] * bt + nt.z * ns);
                gbufNormal = outside ? ns : -ns;
            }
        }
    }

    normalsOut[3u * pixel] = gbufNormal.x;
    normalsOut[3u * pixel + 1u] = gbufNormal.y;
    normalsOut[3u * pixel + 2u] = gbufNormal.z;
    albedoDepth[4u * pixel] = albedo.x;
    albedoDepth[4u * pixel + 1u] = albedo.y;
    albedoDepth[4u * pixel + 2u] = albedo.z;
    albedoDepth[4u * pixel + 3u] = depth;
    objectIds[pixel] = instance + 1u;
    materialIds[pixel] = matIdx + 1u;
    coverage[pixel] = 1.0;
    texGuideOut[tid.xy] = float4(gbufNormal, depth);
    texIdsOut[tid.xy] = uint2(instance + 1u, matIdx + 1u);

    if (needExtra)
    {
        float faceSdf = -1.0;
        float s0 = vfaceSdf[i0];
        float s1 = vfaceSdf[i1];
        float s2 = vfaceSdf[i2];
        if (s0 >= 0.0 && s1 >= 0.0 && s2 >= 0.0)
            faceSdf = b0 * s0 + b1 * s1 + b2 * s2;

        float detT = d1.x * d2.y - d1.y * d2.x;
        float3 tCand = float3(0.0);
        if (abs(detT) > 1.0e-12)
            tCand = (d1.x * e2 - d2.x * e1) / detT;
        tCand = tCand - gbufNormal * dot(tCand, gbufNormal);
        if (dot(tCand, tCand) <= 1.0e-12)
        {
            float3 fb = abs(gbufNormal.y) < 0.9 ? float3(0.0, 1.0, 0.0) : float3(1.0, 0.0, 0.0);
            tCand = fb - gbufNormal * dot(fb, gbufNormal);
        }
        float3 strandTangent = normalize(tCand);

        uvSdfOut[3u * pixel] = uv.x;
        uvSdfOut[3u * pixel + 1u] = uv.y;
        uvSdfOut[3u * pixel + 2u] = faceSdf;
        tangentOut[3u * pixel] = strandTangent.x;
        tangentOut[3u * pixel + 1u] = strandTangent.y;
        tangentOut[3u * pixel + 2u] = strandTangent.z;
    }
}
