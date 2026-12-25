// Aerion RC Pass 6: Octahedral Screen Probe Trace (Hi-Z/Screen-Space + Hardware RayQuery +
// Spatial Hash Cache Multi-Bounce).
// One threadgroup [8, 8, 1] per active probe (indirect dispatch via rcIndirectArgs).
// Each thread traces 1 octahedral direction (skipping back-hemisphere rays for ~45% savings),
// returning (radiance.rgb, hitT) into `rcProbeRadiance`, and performs 1 coalesced atomic
// irradiance deposit per probe into the Spatial Hash Cache.

#include "../include/tex_heap.slang"
#include "../include/terminator.slang"
#include "../include/rc_common.slang"

static const float PI = 3.14159265358979323846;
static const uint ALBEDO_WORDS = 1024u + 256u + 4608u;
static const uint HASH_CAPACITY = 262144u;
static const uint HASH_MASK = HASH_CAPACITY - 1u;
static const float FIXED_SCALE = 1024.0;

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
StructuredBuffer<uint> params;   // Aerion 60-word GI/camera params
StructuredBuffer<uint> rcParams; // 16-word RC params
StructuredBuffer<uint> rcProbeHeaders;
StructuredBuffer<uint> wrcParams;
StructuredBuffer<uint> wrcClipmap;
StructuredBuffer<uint> wrcProbeMeta;
Texture2D<float4> wrcProbeAtlas;

Texture2D<float4> curGuide;
Texture2D<uint2> curIds;
Texture2D<float4> prevDirect;
Texture2D<float4> prevIndirect;
Texture2D<float> rcProbePdf;
StructuredBuffer<float> curMotion;

RWStructuredBuffer<uint> hashKeys;
RWStructuredBuffer<uint> hashAccum;
StructuredBuffer<float> hashRadiance;
RWStructuredBuffer<uint> sharcDirAccum;
StructuredBuffer<float> sharcDir;

RWTexture2D<float4> rcProbeRadianceOut; // (radiance.rgb, hitT)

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

void basis(float3 n, out float3 t, out float3 b)
{
    float s = n.z >= 0.0 ? 1.0 : -1.0;
    float a = -1.0 / (s + n.z);
    float k = n.x * n.y * a;
    t = float3(1.0 + s * n.x * n.x * a, s * k, -s * n.x);
    b = float3(k, s + n.y * n.y * a, -n.y);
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

bool projectCurScreen(float3 pWorld, float w, float h, float aspect, float tanHalf, out float2 px, out float linZ)
{
    bool isOrtho = (params[58u] & 1u) != 0u;
    float3 pc;
    for (uint r = 0u; r < 3u; r++)
    {
        uint o = 33u + 4u * r;
        pc[r] = pf(o) * pWorld.x + pf(o + 1u) * pWorld.y + pf(o + 2u) * pWorld.z + pf(o + 3u);
    }
    linZ = -pc.z;
    if (linZ <= 1.0e-4)
    {
        px = float2(-1.0);
        return false;
    }
    float u = isOrtho ? pc.x : (pc.x / linZ);
    float v = isOrtho ? pc.y : (pc.y / linZ);
    float ndcX = u / (aspect * tanHalf) - pf(17u);
    float ndcY = v / tanHalf - pf(18u);
    px = float2(0.5 * (ndcX + 1.0) * w, 0.5 * (1.0 - ndcY) * h);
    return px.x >= 0.0 && px.x < w && px.y >= 0.0 && px.y < h;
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

float hashCellSize(float3 pos, float3 camOrg, float baseCell)
{
    float dist = length(pos - camOrg);
    float lodF = floor(log2(max(dist / max(baseCell * 16.0, 0.5), 1.0)));
    uint lod = uint(clamp(lodF, 0.0, 6.0));
    return max(baseCell * exp2(float(lod)), 1.0e-3);
}

bool hashQueryDirectional(float3 pos, float3 n, float3 viewDir, float3 camOrg, float baseCell, float2 jitter2, out float3 outRad)
{
    float cell = hashCellSize(pos, camOrg, baseCell);
    float3 t, b;
    basis(n, t, b);
    float3 qPos = pos + (t * (jitter2.x - 0.5) + b * (jitter2.y - 0.5)) * (cell * 0.75);
    uint sig;
    uint slot = hashCell(qPos, n, camOrg, baseCell, sig);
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

void hashDepositDirectional(float3 pos, float3 n, float3 camOrg, float baseCell, float3 rad, float3 dirL1, bool hasDir)
{
    static const uint DIR_BIAS = 32768u;
    float3 c = clamp(rad, float3(0.0), float3(64.0));
    uint sig;
    uint slot = hashCell(pos, n, camOrg, baseCell, sig);
    for (uint probe = 0u; probe < 4u; probe++)
    {
        uint idx = (slot + probe) & HASH_MASK;
        uint prev;
        InterlockedCompareExchange(hashKeys[idx], 0u, sig, prev);
        if (prev == 0u || prev == sig)
        {
            uint prevCnt;
            InterlockedAdd(hashAccum[4u * idx + 3u], 1u, prevCnt);
            if (prevCnt < 32768u)
            {
                InterlockedAdd(hashAccum[4u * idx + 0u], uint(c.x * FIXED_SCALE + 0.5));
                InterlockedAdd(hashAccum[4u * idx + 1u], uint(c.y * FIXED_SCALE + 0.5));
                InterlockedAdd(hashAccum[4u * idx + 2u], uint(c.z * FIXED_SCALE + 0.5));
            }
            if (hasDir)
            {
                uint prevDCnt;
                InterlockedAdd(sharcDirAccum[4u * idx + 3u], 1u, prevDCnt);
                if (prevDCnt < 16384u)
                {
                    float3 d = clamp(dirL1, float3(-1.0), float3(1.0));
                    InterlockedAdd(sharcDirAccum[4u * idx + 0u], uint(int(DIR_BIAS) + int(round(d.x * RC_SHARC_DIR_SCALE))));
                    InterlockedAdd(sharcDirAccum[4u * idx + 1u], uint(int(DIR_BIAS) + int(round(d.y * RC_SHARC_DIR_SCALE))));
                    InterlockedAdd(sharcDirAccum[4u * idx + 2u], uint(int(DIR_BIAS) + int(round(d.z * RC_SHARC_DIR_SCALE))));
                }
            }
            return;
        }
    }
}

float opacityAt(uint instIdx, uint prim, float2 bary)
{
    uint inst = instIdx * 16u;
    uint mi = instances[inst + 2u] * 44u;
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

float shadowTransmittance(float3 org, float3 dir, float maxT)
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

bool screenSpaceTrace(
    float3 origin,
    float3 dir,
    float w,
    float h,
    float aspect,
    float tanHalf,
    float baseCell,
    float jitter,
    out float3 outRad,
    out float outHitT)
{
    outRad = float3(0.0);
    outHitT = 0.0;
    float tPrev = 0.0;
    float t = max(baseCell * 0.35, 0.02) * (0.5 + jitter);
    float stepMul = 1.55;
    int iw = int(w);
    int ih = int(h);
    for (uint s = 0u; s < 8u; s++)
    {
        float3 pt = origin + dir * t;
        float2 sp;
        float rayZ;
        if (!projectCurScreen(pt, w, h, aspect, tanHalf, sp, rayZ))
            return false;
        int2 ip = int2(int(sp.x), int(sp.y));
        uint2 hid = curIds.Load(int3(ip, 0));
        if (hid.x != 0u)
        {
            float4 hG = curGuide.Load(int3(ip, 0));
            float bufZ = hG.w;
            float dz = rayZ - bufZ;
            float thick = max(t * 0.35, baseCell * 0.75);
            if (dz > 0.01 && dz < thick && dot(hG.xyz, dir) < 0.15)
            {
                float lo = tPrev;
                float hi = t;
                int2 bestIp = ip;
                for (uint r = 0u; r < 2u; r++)
                {
                    float mid = 0.5 * (lo + hi);
                    float2 msp;
                    float mZ;
                    if (projectCurScreen(origin + dir * mid, w, h, aspect, tanHalf, msp, mZ))
                    {
                        int2 mip = int2(int(msp.x), int(msp.y));
                        uint2 mId = curIds.Load(int3(mip, 0));
                        if (mId.x != 0u)
                        {
                            float mBufZ = curGuide.Load(int3(mip, 0)).w;
                            if (mZ - mBufZ > 0.005)
                            {
                                hi = mid;
                                bestIp = mip;
                                continue;
                            }
                        }
                    }
                    lo = mid;
                }
                uint hitPx = uint(bestIp.y) * uint(iw) + uint(bestIp.x);
                float2 mv = (params[3u] != 0u)
                    ? float2(curMotion[2u * hitPx], curMotion[2u * hitPx + 1u])
                    : float2(0.0);
                int2 prevIp = int2(
                    clamp(int(round(float(bestIp.x) + mv.x)), 0, iw - 1),
                    clamp(int(round(float(bestIp.y) + mv.y)), 0, ih - 1));
                // Exclude `prevEmissive`: direct emissive area lights are already integrated by `resolve_direct`.
                outRad = prevDirect.Load(int3(bestIp, 0)).rgb
                    + prevIndirect.Load(int3(prevIp, 0)).rgb;
                outHitT = hi;
                return true;
            }
        }
        tPrev = t;
        t *= stepMul;
    }
    return false;
}

float3 shadeSecondaryHit(
    uint instIdx,
    float3 hitP,
    float3 nOut,
    float3 hitN,
    float3 hitAlb,
    float3 hitEm,
    float hitMetal,
    float3 cachedIndirect,
    uint seed)
{
    float3 directIrrOverPi = float3(0.0);
    float3 shOrg = hitP + nOut * 1.0e-4;
    uint mask = recvMask(instIdx);

    uint lightCount = params[5u];
    if (lightCount > 8u)
    {
        // O(1) MegaLights RIS at secondary hits: evaluate M=8 candidates -> 1 shadow ray total!
        uint rSeed = seed ^ 0x517CC1B7u;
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
            float tr = shadowTransmittance(shOrg, selWi, selDist * (1.0 - 1.0e-3));
            if (tr > 0.0)
                directIrrOverPi += selContrib * (tr * wSum / (float(M) * selPHat));
        }
    }
    else
    for (uint li = 0u; li < lightCount; li++)
    {
        uint o = li * 20u;
        uint kind = lights[o];
        if (kind == 3u)
            continue;
        if ((lights[o + 14u] & mask) == 0u)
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
            float tr = shadowTransmittance(shOrg, wi, dist * (1.0 - 1.0e-3));
            if (tr > 0.0)
                directIrrOverPi += liRad * (c * tr / PI);
        }
    }

    uint emitterCount = params[6u];
    if (emitterCount > 0u)
    {
        // When few emissive triangles exist (typical indoor area lights), integrate every triangle
        // directly to eliminate alias-selection variance on probe rays.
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
                float tr = shadowTransmittance(shOrg, wi, dist * (1.0 - 1.0e-3));
                if (tr > 0.0)
                    directIrrOverPi += le * (tr * area * cosi * cosl * sp / (PI * d2 * selPdf));
            }
        }
    }

    // Exclude `hitEm` on diffuse GI rays: direct emissive area lights are already integrated by `resolve_direct`.
    return (1.0 - hitMetal) * hitAlb * (directIrrOverPi + cachedIndirect);
}

float3 traceRtProbeRay(
    float3 org,
    float3 dir,
    float minT,
    float maxT,
    float3 camOrg,
    float baseCell,
    bool useHashCache,
    uint seed,
    out float outHitT,
    out bool outHit)
{
    bool hasEnv = (params[7u] > 0u && params[8u] > 0u);
    float3 sky = float3(pf(14u), pf(15u), pf(16u));

    bool hitFound = false;
    uint instIdx = 0u;
    uint prim = 0u;
    float2 bary = float2(0.0);
    float hitT = 0.0;

    if (params[9u] == 0u)
    {
        RayDesc ray;
        ray.Origin = org;
        ray.Direction = dir;
        ray.TMin = minT;
        ray.TMax = maxT;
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
        float tMin = minT;
        for (uint step = 0u; step < 6u; step++)
        {
            RayDesc ray;
            ray.Origin = org;
            ray.Direction = dir;
            ray.TMin = tMin;
            ray.TMax = maxT;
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

    outHit = hitFound;
    if (!hitFound)
    {
        outHitT = 1.0e5;
        return hasEnv ? envRadiance(dir) : sky;
    }

    outHitT = hitT;
    uint inst = instIdx * 16u;
    uint vo = instances[inst];
    uint tri = instances[inst + 1u] + 3u * prim;
    uint mi = instances[inst + 2u] * 44u;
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
        if (dot(ns, ng) < 0.0)
            ns = -ns;
        hitN = outside ? ns : -ns;
        if (outside)
            hitP = shadingPointOffset(hitP, p0, p1, p2, wn0, wn1, wn2, b1, b2, nOut);
    }

    float3 hitAlb = float3(materials[mi], materials[mi + 1u], materials[mi + 2u]);
    float3 hitEm = float3(materials[mi + 3u], materials[mi + 4u], materials[mi + 5u]);
    float hitMetal = materials[mi + 6u];
    uint texBase = uint(materials[mi + 10u]);
    uint texMR = uint(materials[mi + 11u]);
    uint texEm = uint(materials[mi + 12u]);
    uint matFlags = asuint(materials[mi + 35u]);
    if ((matFlags & 1u) != 0u)
    {
        float3 c0 = float3(uvs[8u * i0 + 4u], uvs[8u * i0 + 5u], uvs[8u * i0 + 6u]);
        float3 c1 = float3(uvs[8u * i1 + 4u], uvs[8u * i1 + 5u], uvs[8u * i1 + 6u]);
        float3 c2 = float3(uvs[8u * i2 + 4u], uvs[8u * i2 + 5u], uvs[8u * i2 + 6u]);
        hitAlb *= (b0 * c0 + b1 * c1 + b2 * c2);
    }
    if (texBase > 0u || texMR > 0u || texEm > 0u)
    {
        float2 uv0 = float2(uvs[8u * i0], uvs[8u * i0 + 1u]);
        float2 uv1 = float2(uvs[8u * i1], uvs[8u * i1 + 1u]);
        float2 uv2 = float2(uvs[8u * i2], uvs[8u * i2 + 1u]);
        float2 uv = b0 * uv0 + b1 * uv1 + b2 * uv2;
        if (texBase > 0u)
        {
            float2 baseUv = uv;
            if ((matFlags & 2u) != 0u)
            {
                float2 u10 = float2(uvs[8u * i0 + 2u], uvs[8u * i0 + 3u]);
                float2 u11 = float2(uvs[8u * i1 + 2u], uvs[8u * i1 + 3u]);
                float2 u12 = float2(uvs[8u * i2 + 2u], uvs[8u * i2 + 3u]);
                baseUv = b0 * u10 + b1 * u11 + b2 * u12;
            }
            hitAlb *= texHeap.textures[NonUniformResourceIndex(texBase - 1u)]
                .SampleLevel(texHeap.linearSampler, baseUv, 2.0)
                .rgb;
        }
        if (texMR > 0u)
        {
            hitMetal *= texHeap.textures[NonUniformResourceIndex(texMR - 1u)]
                .SampleLevel(texHeap.linearSampler, uv, 2.0)
                .b;
        }
        if (texEm > 0u)
        {
            hitEm *= texHeap.textures[NonUniformResourceIndex(texEm - 1u)]
                .SampleLevel(texHeap.linearSampler, uv, 2.0)
                .rgb;
        }
    }

    float3 cachedInd = float3(0.0);
    if (useHashCache)
    {
        float2 cj = float2(hash01(seed + 41u), hash01(seed + 59u));
        hashQueryDirectional(hitP, hitN, -dir, camOrg, baseCell, cj, cachedInd);
    }

    return shadeSecondaryHit(instIdx, hitP, nOut, hitN, hitAlb, hitEm, hitMetal, cachedInd, seed);
}

float3 clampFirefly(float3 c, float maxRad)
{
    if (maxRad <= 0.0)
        return c;
    float l = lum(c);
    return l > maxRad ? c * (maxRad / l) : c;
}

groupshared float3 gsIrrSum[64];
groupshared float gsIrrW[64];
groupshared float3 gsDirSum[64];
groupshared float gsLumW[64];
groupshared float gsCellImp[64];
groupshared uint gsCellActive[64];
groupshared uint gsHelperTarget[64];
groupshared uint gsHelperSubIdx[64];
groupshared float3 gsRayRad[64];
groupshared float gsRayHit[64];

[shader("compute")]
[numthreads(8, 8, 1)]
void rc_probe_trace(uint3 gid : SV_GroupID, uint3 ltid : SV_GroupThreadID)
{
    uint probeIdx = gid.x;
    uint maxProbes = rcParams[6u];
    if (probeIdx >= maxProbes)
        return;

    uint tid = ltid.y * 8u + ltid.x;
    uint atlasCols = rcParams[5u];
    uint2 dstCoord = rcProbeAtlasOrigin(probeIdx, atlasCols) + ltid.xy;

    RcProbeHeader h = rcLoadProbeHeader(rcProbeHeaders, probeIdx);
    if ((h.flags & 1u) == 0u)
    {
        rcProbeRadianceOut[dstCoord] = float4(0.0);
        return;
    }

    uint lowW = params[0u];
    uint lowH = params[1u];
    float tanHalf = pf(2u);
    float pixelAspect = max(pf(59u), 1.0e-4);
    float aspect = (float(lowW) / float(lowH)) * pixelAspect;
    uint frameIdx = params[4u];
    uint giFlags = params[52u];
    bool useSS = ((giFlags & 1u) != 0u) && (params[55u] != 0u);
    bool useCache = (giFlags & 4u) != 0u;
    float baseCell = max(pf(53u), 0.05);
    float maxRad = pf(54u);
    float3 camOrg = float3(pf(24u), pf(28u), pf(32u));

    float2 cellCenterUv = (float2(ltid.xy) + 0.5) * (1.0 / float(RC_OCT_RES));
    float3 centerDir = rcOctDecode(cellCenterUv);
    float centerNd = dot(centerDir, h.normal);

    bool useIs = (rcParams[8u] & 4u) != 0u;
    bool isActive = (centerNd > -0.05);
    float cellImp = (useIs && isActive) ? rcProbePdf[dstCoord] : 0.0;
    gsCellImp[tid] = max(cellImp - 1.6, 0.0);
    gsCellActive[tid] = isActive ? 1u : 0u;
    gsHelperTarget[tid] = isActive ? tid : 64u;
    gsHelperSubIdx[tid] = 0u;
    GroupMemoryBarrierWithGroupSync();

    // Constant-64-ray Lumen-style importance reallocation with ZERO warp stalls:
    // Every active upper-hemisphere thread traces 1 ray for its own cell; idle back-hemisphere
    // threads (~28-32 threads/probe) are repurposed via discrete inverse-CDF to trace extra
    // stratified sub-rays inside the brightest aperture/window cells (cellImp > 1.6)!
    if (useIs && !isActive)
    {
        float excessSum = 0.0;
        uint idleRank = 0u;
        uint idleTotal = 0u;
        for (uint i = 0u; i < 64u; i++)
        {
            excessSum += gsCellImp[i];
            if (gsCellActive[i] == 0u)
            {
                if (i < tid)
                    idleRank++;
                idleTotal++;
            }
        }
        if (excessSum > 0.25 && idleTotal > 0u)
        {
            float uCdf = (float(idleRank) + 0.5) / float(idleTotal);
            float targetMass = uCdf * excessSum;
            float acc = 0.0;
            uint chosen = 64u;
            for (uint i = 0u; i < 64u; i++)
            {
                float w = gsCellImp[i];
                if (w > 0.0)
                {
                    acc += w;
                    if (acc >= targetMass)
                    {
                        chosen = i;
                        break;
                    }
                }
            }
            if (chosen < 64u)
            {
                gsHelperTarget[tid] = chosen;
                gsHelperSubIdx[tid] = 1u + (idleRank & 7u);
            }
        }
    }
    GroupMemoryBarrierWithGroupSync();

    uint targetCell = gsHelperTarget[tid];
    uint subIdx = gsHelperSubIdx[tid];
    float3 tracedRad = float3(0.0);
    float tracedHitT = 0.0;

    if (targetCell < 64u)
    {
        uint2 tCellXy = uint2(targetCell & 7u, targetCell >> 3u);
        float2 bn = rcBlueNoise2(rcProbeAtlasOrigin(probeIdx, atlasCols) + tCellXy, frameIdx + subIdx * 17u, subIdx);
        float2 subOff;
        if (subIdx == 0u)
        {
            subOff = lerp(float2(0.15), float2(0.85), bn);
        }
        else
        {
            // Stratified 2x2 quadrant jitter for helper rays on bright apertures.
            uint q = (subIdx - 1u) & 3u;
            float2 qBase = float2(float(q & 1u), float(q >> 1u)) * 0.5;
            subOff = qBase + lerp(float2(0.08), float2(0.42), bn);
        }

        float2 octUv = (float2(tCellXy) + subOff) * (1.0 / float(RC_OCT_RES));
        float3 sDir = rcOctDecode(octUv);
        float sNd = dot(sDir, h.normal);
        if (sNd < 0.02)
        {
            sDir = normalize(sDir + h.normal * (0.02 - sNd));
            sNd = dot(sDir, h.normal);
        }

        float3 rayOrg = h.worldPos + h.normal * max(baseCell * 0.02, 2.5e-3);
        bool useWrc = ((rcParams[8u] & 2u) != 0u) && (wrcParams[3u] == 0u);
        float tSplit = 1.0e30;
        if (useWrc)
        {
            float wrcBase = asfloat(wrcParams[0u]);
            float tScale = max(asfloat(wrcParams[9u]), 1.5);
            uint wCascade = rcWrcSelectCascade(h.worldPos, camOrg, wrcBase);
            if (wCascade < RC_WRC_CASCADES)
                tSplit = max(rcWrcCellSize(wrcBase, wCascade) * tScale, 1.5);
        }

        uint seed = probeIdx * 1973u + targetCell * 97u + subIdx * 4099u + frameIdx * 9277u + 26699u;
        bool hitSS = false;
        if (useSS && sNd > 0.12)
        {
            hitSS = screenSpaceTrace(
                rayOrg, sDir, float(lowW), float(lowH), aspect, tanHalf, baseCell, subOff.x, tracedRad, tracedHitT);
        }
        if (!hitSS)
        {
            bool hitLocal = false;
            tracedRad = traceRtProbeRay(rayOrg, sDir, 1.0e-3, tSplit, camOrg, baseCell, useCache, seed, tracedHitT, hitLocal);
            if (!hitLocal && useWrc && tSplit < 1.0e20)
            {
                float3 wrcRad;
                float wrcHit;
                if (rcSampleWorldRadianceCache(
                        rayOrg + sDir * tSplit,
                        sDir,
                        wrcParams,
                        wrcClipmap,
                        wrcProbeMeta,
                        wrcProbeAtlas,
                        wrcRad,
                        wrcHit))
                {
                    tracedRad = wrcRad;
                    tracedHitT = tSplit + wrcHit;
                }
                else
                {
                    bool hitFar = false;
                    tracedRad = traceRtProbeRay(rayOrg, sDir, tSplit, 1.0e30, camOrg, baseCell, useCache, seed + 199u, tracedHitT, hitFar);
                }
            }
        }
        tracedRad = clampFirefly(max(tracedRad, float3(0.0)), maxRad * 2.0);
    }

    gsRayRad[tid] = tracedRad;
    gsRayHit[tid] = tracedHitT;
    GroupMemoryBarrierWithGroupSync();

    // Combine each active upper-hemisphere cell's own ray with any helper rays mapped to it
    // (exact unbiased average with zero PDF-division fireflies!).
    float3 rad = float3(0.0);
    float hitT = 0.0;
    float3 dir = centerDir;
    float nd = max(centerNd, 0.0);
    if (isActive)
    {
        float3 rSum = gsRayRad[tid];
        float hSum = gsRayHit[tid];
        float rCnt = 1.0;
        if (useIs)
        {
            for (uint i = 0u; i < 64u; i++)
            {
                if (gsCellActive[i] == 0u && gsHelperTarget[i] == tid)
                {
                    rSum += gsRayRad[i];
                    hSum += gsRayHit[i];
                    rCnt += 1.0;
                }
            }
        }
        rad = rSum / rCnt;
        hitT = hSum / rCnt;
    }

    rcProbeRadianceOut[dstCoord] = float4(rad, hitT);

    // Coalesced groupshared deposit of probe incoming irradiance (L0) + luminance-weighted dominant
    // incident direction (L1) into SHaRC v2 Spatial Hash Cache (1 atomic deposit per probe).
    float wCos = max(nd, 0.0) * rcOctCellSolidAngle(cellCenterUv);
    float lRad = lum(rad) * wCos;
    gsIrrSum[tid] = rad * wCos;
    gsIrrW[tid] = wCos;
    gsDirSum[tid] = dir * lRad;
    gsLumW[tid] = lRad;
    GroupMemoryBarrierWithGroupSync();

    for (uint s = 32u; s > 0u; s >>= 1u)
    {
        if (tid < s)
        {
            gsIrrSum[tid] += gsIrrSum[tid + s];
            gsIrrW[tid] += gsIrrW[tid + s];
            gsDirSum[tid] += gsDirSum[tid + s];
            gsLumW[tid] += gsLumW[tid + s];
        }
        GroupMemoryBarrierWithGroupSync();
    }

    if (tid == 0u && useCache && gsIrrW[0] > 1.0e-5)
    {
        float3 irrOverPi = gsIrrSum[0] / gsIrrW[0];
        bool hasDir = gsLumW[0] > 1.0e-5;
        float3 dirL1 = hasDir ? (gsDirSum[0] / gsLumW[0]) : float3(0.0);
        hashDepositDirectional(h.worldPos, h.normal, camOrg, baseCell, irrOverPi, dirL1, hasDir);
    }
}
