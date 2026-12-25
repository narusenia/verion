// Primary-ray G-Buffer (M8/optimization): computes normal, albedo, depth, object id, material id
// and 4x4 stratified coverage in a single dispatch, replacing separate normals + aov passes.
// Bindings 0..9 match inputs; 10..14 hold the outputs.

#include "include/tex_heap.slang"

RaytracingAccelerationStructure scene;
StructuredBuffer<float> positions;     // xyz per vertex, all meshes concatenated
StructuredBuffer<uint> indices;        // triangle vertex indices, all meshes concatenated
StructuredBuffer<uint> instances;      // 16 words each: vertex offset, index offset, material, emitter base, 12 floats (row-major 3x4)
StructuredBuffer<float> camera;        // 0..18 current camera; 18 has_prev, 19 prev_tan, 20..32 prev_w2c (3x4), 32..34 prev_shift
StructuredBuffer<float> materials;     // 24 words each
StructuredBuffer<float> uvs;           // uv per vertex (zero when a mesh has none)
StructuredBuffer<float> vnormals;      // xyz per vertex, all meshes concatenated (zero when a mesh has none)
RWStructuredBuffer<float> normalsOut;  // xyz world-space normal per pixel
RWStructuredBuffer<float> albedoDepth; // rgb albedo then depth (distance along the camera's forward axis), per pixel
RWStructuredBuffer<uint> objectIds;    // instance index + 1 per pixel, 0 where the ray misses
RWStructuredBuffer<uint> materialIds;  // material index + 1 per pixel, 0 where the ray misses
RWStructuredBuffer<float> coverage;    // fraction of 16 stratified rays through the pixel that hit something
StructuredBuffer<float> prevPositions; // xyz per vertex of the previous frame (aliases positions when undeformed)
StructuredBuffer<float> prevInstances; // 12 floats per instance (previous row-major 3x4 object-to-world)
RWStructuredBuffer<float> motionOut;   // xy motion vector (prev_px - cur_px) in pixels
StructuredBuffer<float> vfaceSdf;      // per-vertex Face SDF scalar (-1 when absent)
RWStructuredBuffer<float> uvSdfOut;    // (u, v, face_sdf) per pixel (0, 0, -1 on miss)
RWStructuredBuffer<float> tangentOut;  // world-space unit strand tangent (UV +V) per pixel (0 on miss)

float3 vertex(uint v) { return float3(positions[3 * v], positions[3 * v + 1], positions[3 * v + 2]); }

float3 prevVertex(uint v) { return float3(prevPositions[3 * v], prevPositions[3 * v + 1], prevPositions[3 * v + 2]); }

float3 prevTransformPoint(uint instIdx, float3 p)
{
    uint base = instIdx * 12;
    float3 r;
    for (uint row = 0; row < 3; row++)
    {
        uint o = base + 4 * row;
        r[row] = prevInstances[o] * p.x + prevInstances[o + 1] * p.y + prevInstances[o + 2] * p.z + prevInstances[o + 3];
    }
    return r;
}

float2 projectPrev(float3 pPrevWorld, float w, float h, float aspect, float2 curPx, bool prevOrtho)
{
    float3 pc;
    for (uint r = 0; r < 3; r++)
    {
        uint o = 20 + 4 * r;
        pc[r] = camera[o] * pPrevWorld.x + camera[o + 1] * pPrevWorld.y + camera[o + 2] * pPrevWorld.z + camera[o + 3];
    }
    if (pc.z >= -1.0e-6)
        return float2(0.0, 0.0);
    float prevTan = camera[19];
    float u = prevOrtho ? pc.x : (pc.x / (-pc.z));
    float v = prevOrtho ? pc.y : (pc.y / (-pc.z));
    float ndcX = u / (aspect * prevTan) - camera[32];
    float ndcY = v / prevTan - camera[33];
    float2 prevPx = float2(0.5 * (ndcX + 1.0) * w, 0.5 * (1.0 - ndcY) * h);
    return prevPx - curPx;
}

float2 projectPrevDir(float3 worldDir, float w, float h, float aspect, float2 curPx, bool prevOrtho)
{
    if (prevOrtho)
        return float2(0.0, 0.0);
    float3 pc;
    for (uint r = 0; r < 3; r++)
    {
        uint o = 20 + 4 * r;
        pc[r] = camera[o] * worldDir.x + camera[o + 1] * worldDir.y + camera[o + 2] * worldDir.z;
    }
    if (pc.z >= -1.0e-6)
        return float2(0.0, 0.0);
    float prevTan = camera[19];
    float u = pc.x / (-pc.z);
    float v = pc.y / (-pc.z);
    float ndcX = u / (aspect * prevTan) - camera[32];
    float ndcY = v / prevTan - camera[33];
    float2 prevPx = float2(0.5 * (ndcX + 1.0) * w, 0.5 * (1.0 - ndcY) * h);
    return prevPx - curPx;
}

float3 vertexNormal(uint v) { return float3(vnormals[3 * v], vnormals[3 * v + 1], vnormals[3 * v + 2]); }

float3 transformPoint(uint base, float3 p)
{
    float3 r;
    for (uint row = 0; row < 3; row++)
    {
        uint o = base + 4 * row;
        r[row] = asfloat(instances[o]) * p.x + asfloat(instances[o + 1]) * p.y + asfloat(instances[o + 2]) * p.z + asfloat(instances[o + 3]);
    }
    return r;
}

float3 transformNormal(uint base, float3 n)
{
    float3 r0 = float3(asfloat(instances[base]), asfloat(instances[base + 1]), asfloat(instances[base + 2]));
    float3 r1 = float3(asfloat(instances[base + 4]), asfloat(instances[base + 5]), asfloat(instances[base + 6]));
    float3 r2 = float3(asfloat(instances[base + 8]), asfloat(instances[base + 9]), asfloat(instances[base + 10]));
    float3 c0 = cross(r1, r2);
    float s = dot(r0, c0) < 0.0 ? -1.0 : 1.0;
    return s * float3(dot(c0, n), dot(cross(r2, r0), n), dot(cross(r0, r1), n));
}

float opacityAt(uint instIdx, uint prim, float2 bary)
{
    uint mi = instances[instIdx * 16 + 2] * 48;
    float op = materials[mi + 22];
    uint tex = uint(materials[mi + 23]);
    if (tex > 0 && op > 0.0)
    {
        uint tri = instances[instIdx * 16 + 1] + 3 * prim;
        uint vo = instances[instIdx * 16];
        float2 uv0 = float2(uvs[8 * (indices[tri] + vo)], uvs[8 * (indices[tri] + vo) + 1]);
        float2 uv1 = float2(uvs[8 * (indices[tri + 1] + vo)], uvs[8 * (indices[tri + 1] + vo) + 1]);
        float2 uv2 = float2(uvs[8 * (indices[tri + 2] + vo)], uvs[8 * (indices[tri + 2] + vo) + 1]);
        float2 uv = uv0 + bary.x * (uv1 - uv0) + bary.y * (uv2 - uv0);
        op *= texHeap.textures[NonUniformResourceIndex(tex - 1u)].SampleLevel(texHeap.linearSampler, uv, 0.0).x;
    }
    return op;
}

float3 pixelRay(float2 px, float fullW, float fullH, float t, float aspect, bool isOrtho, out float3 org, out float3 dir)
{
    float u = (2.0 * px.x / fullW - 1.0 + camera[16]) * aspect * t;
    float v = (1.0 - 2.0 * px.y / fullH + camera[17]) * t;
    float3 d = isOrtho ? float3(0.0, 0.0, -1.0) : normalize(float3(u, v, -1.0));
    float3 localOrg = isOrtho ? float3(u, v, 0.0) : float3(0.0);
    for (uint r = 0; r < 3; r++)
    {
        dir[r] = camera[4 + 4 * r] * d.x + camera[5 + 4 * r] * d.y + camera[6 + 4 * r] * d.z;
        org[r] = camera[4 + 4 * r] * localOrg.x + camera[5 + 4 * r] * localOrg.y + camera[6 + 4 * r] * localOrg.z + camera[7 + 4 * r];
    }
    dir = normalize(dir);
    return d;
}

[shader("compute")]
[numthreads(8, 8, 1)]
void gbuffer(uint3 tid : SV_DispatchThreadID)
{
    uint w = (uint)camera[0];
    uint h = (uint)camera[1];
    if (tid.x >= w || tid.y >= h)
        return;

    float t = camera[2];
    bool isOrtho = camera[34] != 0.0;
    float clipNear = camera[35];
    float clipFar = camera[36];
    float pixelAspect = camera[37] > 0.0 ? camera[37] : 1.0;
    float regX = camera[38];
    float regY = camera[39];
    float fullW = camera[40] > 0.0 ? camera[40] : camera[0];
    float fullH = camera[41] > 0.0 ? camera[41] : camera[1];
    bool prevOrtho = camera[42] != 0.0;
    float aspect = (fullW / fullH) * pixelAspect;
    float2 px = float2(tid.x + regX + 0.5, tid.y + regY + 0.5);
    float3 dir, org;
    float3 d = pixelRay(px, fullW, fullH, t, aspect, isOrtho, org, dir);
    float cosFwd = max(-d.z, 1.0e-5);
    RayDesc ray;
    ray.Origin = org;
    ray.Direction = dir;
    ray.TMin = clipNear > 0.0 ? (clipNear / cosFwd) : 0.0;
    ray.TMax = clipFar > 0.0 ? (clipFar / cosFwd) : 1.0e30;

    RayQuery<RAY_FLAG_FORCE_OPAQUE> q;
    q.TraceRayInline(scene, 0, 0x01, ray);
    while (q.Proceed()) { }

    float3 n = float3(0.0);
    float3 albedo = float3(0.0);
    float depth = 0.0;
    uint id = 0;
    uint matId = 0;
    bool hasPrev = camera[18] != 0.0;
    float2 motion = float2(0.0, 0.0);
    float2 uv = float2(0.0, 0.0);
    float faceSdf = -1.0;
    float3 tangent = float3(0.0);
    if (q.CommittedStatus() == COMMITTED_TRIANGLE_HIT)
    {
        uint instance = q.CommittedInstanceIndex();
        uint inst = instance * 16;
        uint tri = instances[inst + 1] + 3 * q.CommittedPrimitiveIndex();
        uint vo = instances[inst];
        id = instance + 1;
        matId = instances[inst + 2] + 1;
        depth = q.CommittedRayT() * -d.z;

        uint i0 = indices[tri] + vo;
        uint i1 = indices[tri + 1] + vo;
        uint i2 = indices[tri + 2] + vo;
        float3 p0 = transformPoint(inst + 4, vertex(i0));
        float3 p1 = transformPoint(inst + 4, vertex(i1));
        float3 p2 = transformPoint(inst + 4, vertex(i2));
        float3 ng = normalize(cross(p1 - p0, p2 - p0));
        n = ng;

        float3 e1 = p1 - p0;
        float3 e2 = p2 - p0;
        float3 e3 = org + ray.Direction * q.CommittedRayT() - p0;
        float d11 = dot(e1, e1);
        float d12 = dot(e1, e2);
        float d22 = dot(e2, e2);
        float den = max(d11 * d22 - d12 * d12, 1.0e-20);
        float b1 = (d22 * dot(e3, e1) - d12 * dot(e3, e2)) / den;
        float b2 = (d11 * dot(e3, e2) - d12 * dot(e3, e1)) / den;

        if (hasPrev)
        {
            float3 pObjPrev = (1.0 - b1 - b2) * prevVertex(i0) + b1 * prevVertex(i1) + b2 * prevVertex(i2);
            float3 pWorldPrev = prevTransformPoint(instance, pObjPrev);
            motion = projectPrev(pWorldPrev, fullW, fullH, aspect, px, prevOrtho);
        }

        float3 nsObj = (1.0 - b1 - b2) * vertexNormal(i0) + b1 * vertexNormal(i1) + b2 * vertexNormal(i2);
        if (dot(nsObj, nsObj) > 1.0e-12)
        {
            n = normalize(transformNormal(inst + 4, nsObj));
            if (dot(n, ng) < 0.0)
                n = -n;
        }
        if (dot(ng, ray.Direction) > 0.0)
            n = -n;

        uint mi = instances[inst + 2] * 48;
        uint matFlags = asuint(materials[mi + 35]);
        albedo = float3(materials[mi], materials[mi + 1], materials[mi + 2]);
        if ((matFlags & 1u) != 0u)
        {
            float3 c0 = float3(uvs[8 * i0 + 4], uvs[8 * i0 + 5], uvs[8 * i0 + 6]);
            float3 c1 = float3(uvs[8 * i1 + 4], uvs[8 * i1 + 5], uvs[8 * i1 + 6]);
            float3 c2 = float3(uvs[8 * i2 + 4], uvs[8 * i2 + 5], uvs[8 * i2 + 6]);
            albedo *= (1.0 - b1 - b2) * c0 + b1 * c1 + b2 * c2;
        }
        float2 uv0 = float2(uvs[8 * i0], uvs[8 * i0 + 1]);
        float2 uv1 = float2(uvs[8 * i1], uvs[8 * i1 + 1]);
        float2 uv2 = float2(uvs[8 * i2], uvs[8 * i2 + 1]);
        uv = uv0 + b1 * (uv1 - uv0) + b2 * (uv2 - uv0);
        uint texBase = uint(materials[mi + 10]);
        if (texBase > 0)
        {
            float2 baseUv = uv;
            if ((matFlags & 2u) != 0u)
            {
                float2 u10 = float2(uvs[8 * i0 + 2], uvs[8 * i0 + 3]);
                float2 u11 = float2(uvs[8 * i1 + 2], uvs[8 * i1 + 3]);
                float2 u12 = float2(uvs[8 * i2 + 2], uvs[8 * i2 + 3]);
                baseUv = u10 + b1 * (u11 - u10) + b2 * (u12 - u10);
            }
            albedo *= texHeap.textures[NonUniformResourceIndex(texBase - 1u)].SampleLevel(texHeap.linearSampler, baseUv, 0.0).rgb;
        }

        // Apply tangent-space normal map so OIDN denoising and stylization receive true micro-relief normals
        // (matching `pt_core.slang` and Aerion's `resolve_gbuffer.slang`).
        float2 duv1 = uv1 - uv0;
        float2 duv2 = uv2 - uv0;
        float det = duv1.x * duv2.y - duv1.y * duv2.x;
        uint texNm = uint(materials[mi + 13]);
        if (texNm > 0 && abs(det) > 1.0e-20)
        {
            float3 dPdu = (e1 * duv2.y - e2 * duv1.y) / det;
            float3 dPdv = (e2 * duv1.x - e1 * duv2.x) / det;
            float3 tg = dPdu - n * dot(n, dPdu);
            if (dot(tg, tg) > 1.0e-20)
            {
                tg = normalize(tg);
                float3 bt = cross(n, tg);
                if (dot(bt, dPdv) > 0.0)
                    bt = -bt;
                float3 nt = texHeap.textures[NonUniformResourceIndex(texNm - 1u)].SampleLevel(texHeap.linearSampler, uv, 0.0).rgb * 2.0 - 1.0;
                float sc = materials[mi + 14];
                n = normalize(nt.x * sc * tg + nt.y * sc * bt + nt.z * n);
            }
        }

        float s0 = vfaceSdf[i0];
        float s1 = vfaceSdf[i1];
        float s2 = vfaceSdf[i2];
        if (s0 >= 0.0 && s1 >= 0.0 && s2 >= 0.0)
        {
            faceSdf = (1.0 - b1 - b2) * s0 + b1 * s1 + b2 * s2;
        }

        // Derive world-space hair strand tangent along UV +V (dP/dv), orthogonalized against shading normal.
        float3 tCand = float3(0.0);
        if (abs(det) > 1.0e-12)
        {
            tCand = (duv1.x * e2 - duv2.x * e1) / det;
        }
        tCand = tCand - n * dot(tCand, n);
        if (dot(tCand, tCand) <= 1.0e-12)
        {
            float3 fb = abs(n.y) < 0.9 ? float3(0.0, 1.0, 0.0) : float3(1.0, 0.0, 0.0);
            tCand = fb - n * dot(fb, n);
        }
        tangent = normalize(tCand);
    }
    else if (hasPrev)
    {
        motion = projectPrevDir(ray.Direction, fullW, fullH, aspect, px, prevOrtho);
    }

    float cover = 0.0;
    bool hasTranslucent = camera[3] != 0.0;
    for (uint k = 0; k < 16; k++)
    {
        float2 sp = float2(tid.x + regX + (k % 4 + 0.5) / 4.0, tid.y + regY + (k / 4 + 0.5) / 4.0);
        float3 sorg, sdir;
        float3 sd = pixelRay(sp, fullW, fullH, t, aspect, isOrtho, sorg, sdir);
        float scos = max(-sd.z, 1.0e-5);
        RayDesc sr;
        sr.Origin = sorg;
        sr.Direction = sdir;
        sr.TMin = clipNear > 0.0 ? (clipNear / scos) : 0.0;
        sr.TMax = clipFar > 0.0 ? (clipFar / scos) : 1.0e30;
        float seen = 0.0;
        float through = 1.0;
        for (uint layer = 0; layer < 8 && through > 0.0; layer++)
        {
            if (sr.TMax <= sr.TMin)
                break;
            RayQuery<RAY_FLAG_FORCE_OPAQUE> sq;
            sq.TraceRayInline(scene, 0, 0x01, sr);
            while (sq.Proceed()) { }
            if (sq.CommittedStatus() != COMMITTED_TRIANGLE_HIT)
                break;
            if (((instances[sq.CommittedInstanceIndex() * 16 + 3] >> 24u) & 0x20u) != 0u)
                break; // Holdout punches transparent alpha cutout
            if (!hasTranslucent)
            {
                seen = 1.0;
                break;
            }
            float op = opacityAt(sq.CommittedInstanceIndex(), sq.CommittedPrimitiveIndex(), sq.CommittedTriangleBarycentrics());
            seen += through * op;
            through *= 1.0 - op;
            float step = sq.CommittedRayT() + 1.0e-4;
            sr.Origin = sr.Origin + sr.Direction * step;
            sr.TMin = 0.0;
            if (clipFar > 0.0)
                sr.TMax = max(sr.TMax - step, 0.0);
        }
        cover += seen;
    }

    uint pixel = tid.y * w + tid.x;
    normalsOut[3 * pixel] = n.x;
    normalsOut[3 * pixel + 1] = n.y;
    normalsOut[3 * pixel + 2] = n.z;
    coverage[pixel] = cover / 16.0;
    albedoDepth[4 * pixel] = albedo.x;
    albedoDepth[4 * pixel + 1] = albedo.y;
    albedoDepth[4 * pixel + 2] = albedo.z;
    albedoDepth[4 * pixel + 3] = depth;
    objectIds[pixel] = id;
    materialIds[pixel] = matId;
    motionOut[2 * pixel] = motion.x;
    motionOut[2 * pixel + 1] = motion.y;
    uvSdfOut[3 * pixel] = uv.x;
    uvSdfOut[3 * pixel + 1] = uv.y;
    uvSdfOut[3 * pixel + 2] = faceSdf;
    tangentOut[3 * pixel] = tangent.x;
    tangentOut[3 * pixel + 1] = tangent.y;
    tangentOut[3 * pixel + 2] = tangent.z;
}
