// Aerion RC Pass 4: World-Space Directional Radiance Cache (WRC) Octahedral Trace.
// Indirect-dispatched via `wrcUpdateQueue[0..2]` (<= 1,024 probes/frame, 8x8 threadgroup per probe).
// Traces 64 world-space octahedral directions via Hardware RayQuery + direct/area lighting +
// SHaRC v2 directional multi-bounce, blending temporally into `wrcProbeAtlas` (512x512 RGBA16F).

#include "../include/tex_heap.slang"
#include "../include/terminator.slang"
#include "../include/rc_common.slang"

static const float PI = 3.14159265358979323846;
static const uint ALBEDO_WORDS = 1024u + 256u + 4608u;
static const uint HASH_CAPACITY = 262144u;
static const uint HASH_MASK = HASH_CAPACITY - 1u;

RaytracingAccelerationStructure scene;
StructuredBuffer<float> positions;
StructuredBuffer<uint> indices;
StructuredBuffer<uint> instances;
StructuredBuffer<float> materials;
StructuredBuffer<uint> lights;
StructuredBuffer<float> emitters;
StructuredBuffer<float> emitCdf;
StructuredBuffer<float> envPixels;
StructuredBuffer<float> uvs;
StructuredBuffer<float> vnormals;
StructuredBuffer<uint> params;    // Aerion 60-word GI/camera params
StructuredBuffer<uint> wrcParams; // 16-word WRC params

StructuredBuffer<uint> wrcUpdateQueue;
RWStructuredBuffer<uint> wrcProbeMeta;

StructuredBuffer<uint> hashKeys;
StructuredBuffer<float> hashRadiance;
StructuredBuffer<float> sharcDir;

RWTexture2D<float4> wrcProbeAtlas;

float pf(uint i) { return asfloat(params[i]); }
float lum(float3 c) { return dot(c, float3(0.2126, 0.7152, 0.0722)); }
float3 vertexPos(uint v) { return float3(positions[3u * v], positions[3u * v + 1u], positions[3u * v + 2u]); }
float3 vertexNormal(uint v) { return float3(vnormals[3u * v], vnormals[3u * v + 1u], vnormals[3u * v + 2u]); }
uint recvMask(uint inst) { return lights[params[5u] * 20u + ALBEDO_WORDS + 2u * inst]; }
float hash01(uint seed) { return float(rcPcg(seed) >> 8u) * (1.0 / 16777216.0); }

struct InstXform { float4 r0; float4 r1; float4 r2; };
struct NormalXform { float3 c0; float3 c1; float3 c2; };

InstXform loadInstXform(uint o)
{
    InstXform x;
    x.r0 = float4(asfloat(instances[o]), asfloat(instances[o + 1u]), asfloat(instances[o + 2u]), asfloat(instances[o + 3u]));
    x.r1 = float4(asfloat(instances[o + 4u]), asfloat(instances[o + 5u]), asfloat(instances[o + 6u]), asfloat(instances[o + 7u]));
    x.r2 = float4(asfloat(instances[o + 8u]), asfloat(instances[o + 9u]), asfloat(instances[o + 10u]), asfloat(instances[o + 11u]));
    return x;
}

float3 xformPoint(InstXform x, float3 v)
{
    return float3(dot(x.r0.xyz, v) + x.r0.w, dot(x.r1.xyz, v) + x.r1.w, dot(x.r2.xyz, v) + x.r2.w);
}

NormalXform makeNormalXform(InstXform x)
{
    float3 r0 = x.r0.xyz;
    float3 r1 = x.r1.xyz;
    float3 r2 = x.r2.xyz;
    float3 c0 = cross(r1, r2);
    float3 c1 = cross(r2, r0);
    float3 c2 = cross(r0, r1);
    float det = dot(r0, c0);
    float invDet = abs(det) > 1.0e-20 ? (1.0 / det) : 1.0;
    NormalXform nx;
    nx.c0 = c0 * invDet;
    nx.c1 = c1 * invDet;
    nx.c2 = c2 * invDet;
    return nx;
}

float3 xformNormal(NormalXform nx, float3 n)
{
    return normalize(nx.c0 * n.x + nx.c1 * n.y + nx.c2 * n.z);
}

float emitterSpreadCos(float packed)
{
    uint grp = uint(floor(max(packed, 0.0) * 0.5)) & 7u;
    return packed - float(grp * 2u);
}

float areaSpreadFactor(float cosl, float packed)
{
    float cosHalf = emitterSpreadCos(packed);
    if (cosHalf <= 1.0e-5)
        return 1.0;
    if (cosl <= cosHalf)
        return 0.0;
    float t = saturate((cosl - cosHalf) / max(1.0 - cosHalf, 1.0e-4));
    float norm = 1.0 / max(1.0 - cosHalf * cosHalf, 1.0e-4);
    return t * t * (3.0 - 2.0 * t) * norm;
}

float3 envRadiance(float3 dir)
{
    uint ew = params[7u];
    uint eh = params[8u];
    if (ew == 0u || eh == 0u)
        return float3(0.0);
    float u = frac(atan2(dir.z, dir.x) / (2.0 * PI) + 0.5);
    float v = acos(clamp(dir.y, -1.0, 1.0)) / PI;
    float fx = u * float(ew) - 0.5;
    float fy = clamp(v * float(eh) - 0.5, 0.0, float(eh - 1u));
    int x0 = int(floor(fx));
    int y0 = int(floor(fy));
    float tx = fx - float(x0);
    float ty = fy - float(y0);
    uint ix0 = uint((x0 % int(ew) + int(ew)) % int(ew));
    uint ix1 = (ix0 + 1u) % ew;
    uint iy0 = uint(clamp(y0, 0, int(eh) - 1));
    uint iy1 = min(iy0 + 1u, eh - 1u);
    uint o00 = (iy0 * ew + ix0) * 3u;
    uint o10 = (iy0 * ew + ix1) * 3u;
    uint o01 = (iy1 * ew + ix0) * 3u;
    uint o11 = (iy1 * ew + ix1) * 3u;
    float3 c00 = float3(envPixels[o00], envPixels[o00 + 1u], envPixels[o00 + 2u]);
    float3 c10 = float3(envPixels[o10], envPixels[o10 + 1u], envPixels[o10 + 2u]);
    float3 c01 = float3(envPixels[o01], envPixels[o01 + 1u], envPixels[o01 + 2u]);
    float3 c11 = float3(envPixels[o11], envPixels[o11 + 1u], envPixels[o11 + 2u]);
    return lerp(lerp(c00, c10, tx), lerp(c01, c11, tx), ty);
}

uint sampleAlias(uint count, float u)
{
    float s = u * float(count);
    uint i = min(uint(s), count - 1u);
    float fracS = s - float(i);
    uint base = 2u * i;
    return fracS < emitCdf[base] ? i : asuint(emitCdf[base + 1u]);
}

uint hashCell(float3 pos, float3 n, float3 camOrg, float baseCell, out uint sig)
{
    float dist = length(pos - camOrg);
    float lodF = floor(log2(max(dist / max(baseCell * 16.0, 0.5), 1.0)));
    uint lod = uint(clamp(lodF, 0.0, 6.0));
    float cell = max(baseCell * exp2(float(lod)), 1.0e-3);
    int3 c = int3(floor(pos / cell));
    float3 an = abs(n);
    uint nq = (an.x >= an.y && an.x >= an.z) ? (n.x >= 0.0 ? 0u : 1u)
            : (an.y >= an.z)                 ? (n.y >= 0.0 ? 2u : 3u)
                                             : (n.z >= 0.0 ? 4u : 5u);
    uint h1 = rcPcg(asuint(c.x) * 73856093u ^ asuint(c.y) * 19349663u ^ asuint(c.z) * 83492791u
        ^ (nq * 2654435761u) ^ (lod * 40503u));
    uint h2 = rcPcg(h1 ^ (asuint(c.x) * 2246822519u + asuint(c.y) * 3266489917u
        + asuint(c.z) * 668265263u + nq * 374761393u + lod * 97u));
    sig = max(h2, 1u);
    return h1 & HASH_MASK;
}

bool sharcQueryDirectional(float3 pos, float3 n, float3 viewDir, float3 camOrg, float baseCell, out float3 outRad)
{
    uint sig;
    uint slot = hashCell(pos, n, camOrg, baseCell, sig);
    for (uint probe = 0u; probe < 4u; probe++)
    {
        uint idx = (slot + probe) & HASH_MASK;
        uint k = hashKeys[idx];
        if (k == sig)
        {
            float w = hashRadiance[4u * idx + 3u];
            if (w > 0.05)
            {
                float3 l0 = float3(hashRadiance[4u * idx], hashRadiance[4u * idx + 1u], hashRadiance[4u * idx + 2u]);
                float4 l1 = float4(sharcDir[4u * idx], sharcDir[4u * idx + 1u], sharcDir[4u * idx + 2u], sharcDir[4u * idx + 3u]);
                outRad = rcEvalSharcDirectional(l0, l1, viewDir);
                return true;
            }
            outRad = float3(0.0);
            return false;
        }
        if (k == 0u)
            break;
    }
    outRad = float3(0.0);
    return false;
}

float iesFactor(uint po, float3 d)
{
    float3 l = float3(
        asfloat(lights[po]) * d.x + asfloat(lights[po + 1u]) * d.y + asfloat(lights[po + 2u]) * d.z,
        asfloat(lights[po + 3u]) * d.x + asfloat(lights[po + 4u]) * d.y + asfloat(lights[po + 5u]) * d.z,
        asfloat(lights[po + 6u]) * d.x + asfloat(lights[po + 7u]) * d.y + asfloat(lights[po + 8u]) * d.z);
    float theta = acos(clamp(-l.z, -1.0, 1.0)) * (180.0 / PI);
    float phi = atan2(l.y, l.x) * (180.0 / PI);
    if (phi < 0.0)
        phi += 360.0;
    uint i = min(uint(theta), 179u);
    uint j = min(uint(phi), 359u);
    float ft = theta - float(i);
    float fp = phi - float(j);
    uint t = po + 9u;
    float a = lerp(asfloat(lights[t + j * 181u + i]), asfloat(lights[t + j * 181u + i + 1u]), ft);
    float b = lerp(asfloat(lights[t + (j + 1u) * 181u + i]), asfloat(lights[t + (j + 1u) * 181u + i + 1u]), ft);
    return lerp(a, b, fp);
}

float opacityAt(uint instIdx, uint prim, float2 bary)
{
    uint inst = instIdx * 16u;
    uint mi = instances[inst + 2u] * 56u;
    float op = materials[mi + 22u];
    uint texOp = uint(materials[mi + 23u]);
    if (texOp == 0u)
        return op;
    uint vo = instances[inst];
    uint tri = instances[inst + 1u] + 3u * prim;
    uint i0 = indices[tri] + vo;
    uint i1 = indices[tri + 1u] + vo;
    uint i2 = indices[tri + 2u] + vo;
    float2 uv0 = float2(uvs[8u * i0], uvs[8u * i0 + 1u]);
    float2 uv1 = float2(uvs[8u * i1], uvs[8u * i1 + 1u]);
    float2 uv2 = float2(uvs[8u * i2], uvs[8u * i2 + 1u]);
    float2 uv = (1.0 - bary.x - bary.y) * uv0 + bary.x * uv1 + bary.y * uv2;
    return op * texHeap.textures[NonUniformResourceIndex(texOp - 1u)]
        .SampleLevel(texHeap.linearSampler, uv, 0.0)
        .r;
}

float shadowSimple(float3 org, float3 dir, float maxT)
{
    if (params[9u] == 0u)
    {
        RayDesc ray;
        ray.Origin = org;
        ray.Direction = dir;
        ray.TMin = 1.0e-4;
        ray.TMax = maxT;
        RayQuery<RAY_FLAG_FORCE_OPAQUE | RAY_FLAG_ACCEPT_FIRST_HIT_AND_END_SEARCH> q;
        q.TraceRayInline(scene, RAY_FLAG_NONE, 0x10u, ray);
        q.Proceed();
        return q.CommittedStatus() == COMMITTED_TRIANGLE_HIT ? 0.0 : 1.0;
    }
    float trans = 1.0;
    float tMin = 1.0e-4;
    for (uint step = 0u; step < 6u; step++)
    {
        if (tMin >= maxT || trans < 0.02)
            break;
        RayDesc ray;
        ray.Origin = org;
        ray.Direction = dir;
        ray.TMin = tMin;
        ray.TMax = maxT;
        RayQuery<RAY_FLAG_FORCE_OPAQUE> q;
        q.TraceRayInline(scene, RAY_FLAG_NONE, 0x10u, ray);
        q.Proceed();
        if (q.CommittedStatus() != COMMITTED_TRIANGLE_HIT)
            break;
        float op = opacityAt(q.CommittedInstanceIndex(), q.CommittedPrimitiveIndex(), q.CommittedTriangleBarycentrics());
        if (op >= 0.99)
            return 0.0;
        trans *= (1.0 - op);
        tMin = q.CommittedRayT() + 1.0e-3;
    }
    return trans;
}

float3 clampFirefly(float3 c, float maxRad)
{
    if (maxRad <= 0.0)
        return c;
    float l = lum(c);
    return l > maxRad ? c * (maxRad / l) : c;
}

[shader("compute")]
[numthreads(8, 8, 1)]
void rc_world_trace(uint3 gid : SV_GroupID, uint3 ltid : SV_GroupThreadID)
{
    uint qCount = min(wrcUpdateQueue[0u], RC_WRC_POOL_SIZE);
    if (gid.x >= qCount)
        return;

    uint slot = wrcUpdateQueue[4u + gid.x];
    if (slot >= RC_WRC_POOL_SIZE)
        return;

    uint mo = slot * 4u;
    int3 wc = int3(asint(wrcProbeMeta[mo]), asint(wrcProbeMeta[mo + 1u]), asint(wrcProbeMeta[mo + 2u]));
    uint packed = wrcProbeMeta[mo + 3u];
    uint cascade = rcWrcMetaCascade(packed);
    uint lastFrame = rcWrcMetaLastFrame(packed);
    uint sampleCount = rcWrcMetaSampleCount(packed);

    float baseSpacing = asfloat(wrcParams[0u]);
    uint frameIdx = wrcParams[2u];
    float maxRad = asfloat(wrcParams[7u]);
    float cs = rcWrcCellSize(baseSpacing, cascade);
    float3 probePos = rcWrcCellCenter(wc, cs);

    uint2 atlasCoord = rcWrcAtlasOrigin(slot) + ltid.xy;
    uint tid = ltid.y * 8u + ltid.x;
    float2 bn = rcBlueNoise2(atlasCoord, frameIdx, 6u);
    float2 octUv = (float2(ltid.xy) + lerp(float2(0.15), float2(0.85), bn)) * (1.0 / float(RC_OCT_RES));
    float3 dir = rcOctDecode(octUv);

    bool hasEnv = (params[7u] > 0u && params[8u] > 0u);
    float3 sky = float3(pf(14u), pf(15u), pf(16u));
    bool useCache = (params[52u] & 4u) != 0u;
    float baseCell = max(pf(53u), 0.05);
    float3 camOrg = float3(pf(24u), pf(28u), pf(32u));
    uint seed = slot * 1973u + tid * 97u + frameIdx * 9277u + 41357u;

    // World probes start at `tMin = cs * 0.15` to skip immediate self-geometry inside the cell,
    // honoring alpha cutouts when `params[9u] != 0` so foliage/fences transmit sky & bounce light.
    bool hitFound = false;
    uint instIdx = 0u;
    uint prim = 0u;
    float2 bary = float2(0.0);
    float hitT = 1.0e5;

    if (params[9u] == 0u)
    {
        RayDesc ray;
        ray.Origin = probePos;
        ray.Direction = dir;
        ray.TMin = max(cs * 0.15, 0.02);
        ray.TMax = 1.0e30;
        RayQuery<RAY_FLAG_FORCE_OPAQUE> q;
        q.TraceRayInline(scene, RAY_FLAG_NONE, 0x02u, ray);
        q.Proceed();
        if (q.CommittedStatus() == COMMITTED_TRIANGLE_HIT)
        {
            hitFound = true;
            instIdx = q.CommittedInstanceIndex();
            prim = q.CommittedPrimitiveIndex();
            bary = q.CommittedTriangleBarycentrics();
            hitT = q.CommittedRayT();
        }
    }
    else
    {
        float tMin = max(cs * 0.15, 0.02);
        for (uint step = 0u; step < 6u; step++)
        {
            RayDesc ray;
            ray.Origin = probePos;
            ray.Direction = dir;
            ray.TMin = tMin;
            ray.TMax = 1.0e30;
            RayQuery<RAY_FLAG_FORCE_OPAQUE> q;
            q.TraceRayInline(scene, RAY_FLAG_NONE, 0x02u, ray);
            q.Proceed();
            if (q.CommittedStatus() != COMMITTED_TRIANGLE_HIT)
                break;
            uint cInst = q.CommittedInstanceIndex();
            uint cPrim = q.CommittedPrimitiveIndex();
            float2 cBary = q.CommittedTriangleBarycentrics();
            float op = opacityAt(cInst, cPrim, cBary);
            if (op >= 0.99 || (op > 0.05 && hash01(seed + 101u + step * 31u) < op))
            {
                hitFound = true;
                instIdx = cInst;
                prim = cPrim;
                bary = cBary;
                hitT = q.CommittedRayT();
                break;
            }
            tMin = q.CommittedRayT() + 1.0e-3;
        }
    }

    float3 rad = float3(0.0);
    if (!hitFound)
    {
        rad = hasEnv ? envRadiance(dir) : sky;
    }
    else
    {
        uint inst = instIdx * 16u;
        uint vo = instances[inst];
        uint tri = instances[inst + 1u] + 3u * prim;
        uint mi = instances[inst + 2u] * 56u;
        uint i0 = indices[tri] + vo;
        uint i1 = indices[tri + 1u] + vo;
        uint i2 = indices[tri + 2u] + vo;
        InstXform xf = loadInstXform(inst + 4u);
        float3 p0 = xformPoint(xf, vertexPos(i0));
        float3 p1 = xformPoint(xf, vertexPos(i1));
        float3 p2 = xformPoint(xf, vertexPos(i2));
        float b1 = bary.x;
        float b2 = bary.y;
        float b0 = 1.0 - b1 - b2;
        float3 hitP = b0 * p0 + b1 * p1 + b2 * p2;

        float3 ng = normalize(cross(p1 - p0, p2 - p0));
        bool outside = dot(ng, dir) <= 0.0;
        float3 nOut = outside ? ng : -ng;
        float3 hitN = nOut;
        float3 vn0 = vertexNormal(i0);
        float3 vn1 = vertexNormal(i1);
        float3 vn2 = vertexNormal(i2);
        float3 nsObj = b0 * vn0 + b1 * vn1 + b2 * vn2;
        if (dot(nsObj, nsObj) > 1.0e-12)
        {
            NormalXform nxf = makeNormalXform(xf);
            float3 wn0 = xformNormal(nxf, vn0);
            float3 wn1 = xformNormal(nxf, vn1);
            float3 wn2 = xformNormal(nxf, vn2);
            float3 ns = normalize(b0 * wn0 + b1 * wn1 + b2 * wn2);
            if (dot(ns, ng) < 0.0) ns = -ns;
            hitN = outside ? ns : -ns;
            if (outside)
                hitP = shadingPointOffset(hitP, p0, p1, p2, wn0, wn1, wn2, b1, b2, nOut);
        }

        float3 hitAlb = float3(materials[mi], materials[mi + 1u], materials[mi + 2u]);
        float hitMetal = materials[mi + 6u];
        uint texBase = uint(materials[mi + 10u]);
        uint texMR = uint(materials[mi + 11u]);
        uint matFlags = asuint(materials[mi + 35u]);
        if ((matFlags & 1u) != 0u)
        {
            float3 c0 = float3(uvs[8u * i0 + 4u], uvs[8u * i0 + 5u], uvs[8u * i0 + 6u]);
            float3 c1 = float3(uvs[8u * i1 + 4u], uvs[8u * i1 + 5u], uvs[8u * i1 + 6u]);
            float3 c2 = float3(uvs[8u * i2 + 4u], uvs[8u * i2 + 5u], uvs[8u * i2 + 6u]);
            hitAlb *= (b0 * c0 + b1 * c1 + b2 * c2);
        }
        if (texBase > 0u || texMR > 0u)
        {
            float2 uv = b0 * float2(uvs[8u * i0], uvs[8u * i0 + 1u])
                      + b1 * float2(uvs[8u * i1], uvs[8u * i1 + 1u])
                      + b2 * float2(uvs[8u * i2], uvs[8u * i2 + 1u]);
            if (texBase > 0u)
            {
                float2 baseUv = uv;
                if ((matFlags & 2u) != 0u)
                {
                    baseUv = b0 * float2(uvs[8u * i0 + 2u], uvs[8u * i0 + 3u])
                           + b1 * float2(uvs[8u * i1 + 2u], uvs[8u * i1 + 3u])
                           + b2 * float2(uvs[8u * i2 + 2u], uvs[8u * i2 + 3u]);
                }
                hitAlb *= texHeap.textures[NonUniformResourceIndex(texBase - 1u)]
                    .SampleLevel(texHeap.linearSampler, baseUv, 3.0)
                    .rgb;
            }
            if (texMR > 0u)
            {
                hitMetal *= texHeap.textures[NonUniformResourceIndex(texMR - 1u)]
                    .SampleLevel(texHeap.linearSampler, uv, 3.0)
                    .b;
            }
        }

        // Direct lighting at distant world-probe hit.
        float3 directIrr = float3(0.0);
        float3 shOrg = hitP + nOut * 1.0e-4;
        uint mask = recvMask(instIdx);
        uint lightCount = params[5u];
        if (lightCount > 8u)
        {
            uint rSeed = seed ^ 0x9E3779B9u;
            uint M = min(lightCount, 8u);
            float wSum = 0.0;
            float selPHat = 0.0;
            float3 selWi = float3(0.0, 1.0, 0.0);
            float selDist = 0.0;
            float3 selContrib = float3(0.0);
            for (uint cand = 0u; cand < M; cand++)
            {
                rSeed = rcPcg(rSeed + cand * 7919u);
                uint li = rSeed % lightCount;
                uint o = li * 20u;
                uint kind = lights[o];
                if (kind == 3u || (lights[o + 14u] & mask) == 0u)
                    continue;
                float3 col = float3(asfloat(lights[o + 1u]), asfloat(lights[o + 2u]), asfloat(lights[o + 3u])) * asfloat(lights[o + 4u]);
                float3 vec = float3(asfloat(lights[o + 5u]), asfloat(lights[o + 6u]), asfloat(lights[o + 7u]));
                float3 wi;
                float dist;
                float3 liRad;
                if (kind == 1u)
                {
                    wi = -normalize(vec);
                    dist = 1.0e30;
                    liRad = col;
                }
                else
                {
                    float3 toL = vec - hitP;
                    float d2 = max(dot(toL, toL), 1.0e-6);
                    dist = sqrt(d2);
                    wi = toL / dist;
                    liRad = col / d2;
                    if (lights[o + 15u] != 0u)
                        liRad *= iesFactor(lights[o + 15u] - 1u, -wi);
                    if (kind == 2u)
                    {
                        float3 axis = float3(asfloat(lights[o + 8u]), asfloat(lights[o + 9u]), asfloat(lights[o + 10u]));
                        float att = saturate(dot(axis, -wi) * asfloat(lights[o + 11u]) + asfloat(lights[o + 12u]));
                        liRad *= att * att;
                    }
                }
                float c = dot(hitN, wi);
                if (c > 0.0)
                {
                    float3 contrib = liRad * (c / PI);
                    float pHat = lum(contrib);
                    float wCand = pHat * float(lightCount);
                    wSum += wCand;
                    rSeed = rcPcg(rSeed);
                    float uSel = float(rSeed >> 8u) * (1.0 / 16777216.0);
                    if (wCand > 0.0 && uSel * wSum < wCand)
                    {
                        selPHat = pHat;
                        selWi = wi;
                        selDist = dist;
                        selContrib = contrib;
                    }
                }
            }
            if (selPHat > 1.0e-7 && wSum > 0.0)
            {
                float tr = shadowSimple(shOrg, selWi, selDist * (1.0 - 1.0e-3));
                if (tr > 0.0)
                    directIrr += selContrib * (tr * wSum / (float(M) * selPHat));
            }
        }
        else
        for (uint li = 0u; li < lightCount; li++)
        {
            uint o = li * 20u;
            uint kind = lights[o];
            if (kind == 3u || (lights[o + 14u] & mask) == 0u)
                continue;
            float3 col = float3(asfloat(lights[o + 1u]), asfloat(lights[o + 2u]), asfloat(lights[o + 3u])) * asfloat(lights[o + 4u]);
            float3 vec = float3(asfloat(lights[o + 5u]), asfloat(lights[o + 6u]), asfloat(lights[o + 7u]));
            float3 wi;
            float dist;
            float3 liRad;
            if (kind == 1u)
            {
                wi = -normalize(vec);
                dist = 1.0e30;
                liRad = col;
            }
            else
            {
                float3 toL = vec - hitP;
                float d2 = max(dot(toL, toL), 1.0e-6);
                dist = sqrt(d2);
                wi = toL / dist;
                liRad = col / d2;
                if (lights[o + 15u] != 0u)
                    liRad *= iesFactor(lights[o + 15u] - 1u, -wi);
                if (kind == 2u)
                {
                    float3 axis = float3(asfloat(lights[o + 8u]), asfloat(lights[o + 9u]), asfloat(lights[o + 10u]));
                    float att = saturate(dot(axis, -wi) * asfloat(lights[o + 11u]) + asfloat(lights[o + 12u]));
                    liRad *= att * att;
                }
            }
            float c = dot(hitN, wi);
            if (c > 0.0)
            {
                float tr = shadowSimple(shOrg, wi, dist * (1.0 - 1.0e-3));
                if (tr > 0.0)
                    directIrr += liRad * (c * tr / PI);
            }
        }

        uint emitterCount = params[6u];
        if (emitterCount > 0u)
        {
            uint loopCnt = emitterCount <= 4u ? emitterCount : 1u;
            for (uint ei = 0u; ei < loopCnt; ei++)
            {
                uint lo = (emitterCount <= 4u) ? ei : sampleAlias(emitterCount, hash01(seed + 11u));
                uint e = lo * 16u;
                float3 a = float3(emitters[e], emitters[e + 1u], emitters[e + 2u]);
                float3 b = float3(emitters[e + 3u], emitters[e + 4u], emitters[e + 5u]);
                float3 cTri = float3(emitters[e + 6u], emitters[e + 7u], emitters[e + 8u]);
                float3 le = float3(emitters[e + 9u], emitters[e + 10u], emitters[e + 11u]);
                float area = emitters[e + 12u];
                float selPdf = (emitterCount <= 4u) ? 1.0 : max(emitters[e + 13u], 1.0e-8);
                float3 en = normalize(cross(b - a, cTri - a));
                float su = sqrt(hash01(seed + 23u + ei * 41u));
                float u2 = hash01(seed + 37u + ei * 53u);
                float3 xl = a * (1.0 - su) + b * (su * (1.0 - u2)) + cTri * (su * u2);
                float3 toL = xl - hitP;
                float d2 = max(dot(toL, toL), 1.0e-6);
                float dist = sqrt(d2);
                float3 wi = toL / dist;
                float cosi = dot(hitN, wi);
                float cosl = abs(dot(en, wi));
                float sp = areaSpreadFactor(cosl, emitters[e + 15u]);
                if (cosi > 0.0 && cosl > 1.0e-5 && sp > 0.0)
                {
                    float tr = shadowSimple(shOrg, wi, dist * (1.0 - 1.0e-3));
                    if (tr > 0.0)
                        directIrr += le * (tr * area * cosi * cosl * sp / (PI * d2 * selPdf));
                }
            }
        }

        float3 cachedInd = float3(0.0);
        if (useCache)
            sharcQueryDirectional(hitP, hitN, -dir, camOrg, baseCell, cachedInd);

        rad = (1.0 - hitMetal) * hitAlb * (directIrr + cachedInd);
    }

    rad = clampFirefly(max(rad, float3(0.0)), maxRad * 2.0);
    float4 prevVal = (sampleCount == 0u) ? float4(rad, hitT) : wrcProbeAtlas[atlasCoord];
    if (any(isnan(prevVal)) || any(isinf(prevVal)))
        prevVal = float4(rad, hitT);
    float alpha = (sampleCount == 0u) ? 1.0 : max(1.0 / float(sampleCount + 1u), 0.15);
    float3 blendedRad = lerp(prevVal.rgb, rad, alpha);
    float blendedHit = lerp(prevVal.a, min(hitT, 65000.0), alpha);
    wrcProbeAtlas[atlasCoord] = float4(blendedRad, blendedHit);

    if (tid == 0u)
    {
        wrcProbeMeta[mo + 3u] = rcWrcPackMeta(cascade, lastFrame, min(sampleCount + 1u, 65535u));
    }
}
