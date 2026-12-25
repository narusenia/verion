// Aerion RC Pass 10b: Dedicated HWRT Sharp Specular, 8-Bounce Glass/Dispersion, and Backlit SSS.
// Executes right after the ultra-lightweight RayQuery-free `rc_gather` pass. Matte and medium-rough
// diffuse pixels (85–95% of the screen) exit in ~10 instructions at the very top so only glossy,
// mirror, transmissive, or subsurface pixels invoke Hardware RayQuery.

#include "../include/tex_heap.slang"
#include "../include/terminator.slang"
#include "../include/rc_common.slang"

static const float PI = 3.14159265358979323846;
static const uint GGX_ALBEDO_N = 32u;
static const uint ALBEDO_WORDS = 1024u + 256u + 4608u;
static const uint LIGHTING_STRIDE = 89u;
static const uint HASH_CAPACITY = 262144u;
static const uint HASH_MASK = HASH_CAPACITY - 1u;

[SpecializationConstant] const bool hasTranslucentCompiled = true;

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
StructuredBuffer<float4> albedoDepth;
StructuredBuffer<uint> params;
StructuredBuffer<uint> rcParams;

Texture2D<float4> curGuide;
Texture2D<uint2> curIds;
RWStructuredBuffer<uint> hashKeys;
RWStructuredBuffer<uint> hashAccum;
StructuredBuffer<float> hashRadiance;

RWTexture2D<float4> texIndirectOut;
RWTexture2D<float4> texSpecOut;
RWStructuredBuffer<float> beautyOut;
RWStructuredBuffer<float> lightingOut;
StructuredBuffer<uint> rcSpecTileList;

float pf(uint i) { return asfloat(params[i]); }
float lum(float3 c) { return dot(c, float3(0.2126, 0.7152, 0.0722)); }
float3 vertexPos(uint v) { return float3(positions[3u * v], positions[3u * v + 1u], positions[3u * v + 2u]); }
float3 vertexNormal(uint v) { return float3(vnormals[3u * v], vnormals[3u * v + 1u], vnormals[3u * v + 2u]); }
float albedoAt(uint i) { return asfloat(lights[params[5u] * 20u + i]); }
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

float ggxAlbedo(float cosO, float alpha)
{
    float x = clamp(cosO, 0.0, 1.0) * float(GGX_ALBEDO_N - 1u);
    float y = clamp(sqrt(alpha), 0.0, 1.0) * float(GGX_ALBEDO_N - 1u);
    uint ix = min(uint(x), GGX_ALBEDO_N - 2u);
    uint iy = min(uint(y), GGX_ALBEDO_N - 2u);
    float fx = x - float(ix);
    float fy = y - float(iy);
    uint o = iy * GGX_ALBEDO_N + ix;
    float a = lerp(albedoAt(o), albedoAt(o + 1u), fx);
    float b = lerp(albedoAt(o + GGX_ALBEDO_N), albedoAt(o + GGX_ALBEDO_N + 1u), fx);
    return lerp(a, b, fy);
}

float G1(float cosT, float alpha)
{
    float a2 = alpha * alpha;
    float c2 = cosT * cosT;
    return 2.0 * cosT / (cosT + sqrt(a2 + (1.0 - a2) * c2));
}

float fresnelDielectric(float cosi, float eta)
{
    float s2 = (1.0 - cosi * cosi) / (eta * eta);
    if (s2 >= 1.0)
        return 1.0;
    float cost = sqrt(max(1.0 - s2, 0.0));
    float rs = (cosi - eta * cost) / (cosi + eta * cost);
    float rp = (eta * cosi - cost) / (eta * cosi + cost);
    return 0.5 * (rs * rs + rp * rp);
}

float3 schlick(float3 f0, float c)
{
    float m = 1.0 - c;
    float m2 = m * m;
    return f0 + (1.0 - f0) * (m2 * m2 * m);
}

float3 sampleVndfWorld(float3 wo, float3 n, float alpha, float u1, float u2)
{
    float3 t, b;
    basis(n, t, b);
    float3 woL = float3(dot(wo, t), dot(wo, b), max(dot(wo, n), 1.0e-4));
    float3 vh = normalize(float3(alpha * woL.x, alpha * woL.y, woL.z));
    float lensq = vh.x * vh.x + vh.y * vh.y;
    float3 t1 = lensq > 0.0 ? float3(-vh.y, vh.x, 0.0) * rsqrt(lensq) : float3(1.0, 0.0, 0.0);
    float3 t2 = cross(vh, t1);
    float r = sqrt(max(u1, 0.0));
    float phi = 2.0 * PI * u2;
    float a = r * cos(phi);
    float bs = r * sin(phi);
    float s = 0.5 * (1.0 + vh.z);
    bs = (1.0 - s) * sqrt(max(1.0 - a * a, 0.0)) + s * bs;
    float3 nh = a * t1 + bs * t2 + sqrt(max(0.0, 1.0 - a * a - bs * bs)) * vh;
    float3 hL = normalize(float3(alpha * nh.x, alpha * nh.y, max(0.0, nh.z)));
    return normalize(t * hL.x + b * hL.y + n * hL.z);
}

float3 spectralWeight(float u)
{
    float lam = 660.0 - 220.0 * u;
    float dr = (lam - 615.0) / 42.0;
    float dv = (lam - 445.0) / 16.0;
    float dg = (lam - 540.0) / 42.0;
    float db = (lam - 465.0) / 40.0;
    float r = (exp(-0.5 * dr * dr) + 0.06 * exp(-0.5 * dv * dv)) * 2.3958142;
    float g = exp(-0.5 * dg * dg) * 2.1124516;
    float b = exp(-0.5 * db * db) * 2.9892928;
    return float3(r, g, b);
}

float dispersiveIor(float ior, float dispersion, float u)
{
    float lam = 660.0 - 220.0 * u;
    float cauchy = (1.0 / (lam * lam) - 3.353171e-6) / 1.910294e-6;
    return max(ior + (ior - 1.0) * 0.05 * dispersion * cauchy, 1.001);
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

float3 clampFirefly(float3 c, float maxRad)
{
    if (maxRad <= 0.0)
        return c;
    float l = lum(c);
    return l > maxRad ? c * (maxRad / l) : c;
}

uint sampleAlias(uint count, float u)
{
    float s = u * float(count);
    uint i = min(uint(s), count - 1u);
    float fracS = s - float(i);
    uint base = 2u * i;
    return fracS < emitCdf[base] ? i : asuint(emitCdf[base + 1u]);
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

bool hashQuery(float3 pos, float3 n, float3 camOrg, float baseCell, out float3 outRad)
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
                outRad = float3(hashRadiance[4u * idx], hashRadiance[4u * idx + 1u], hashRadiance[4u * idx + 2u]);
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

void hashDeposit(float3 pos, float3 n, float3 camOrg, float baseCell, float3 rad)
{
    static const float FIXED_SCALE = 1024.0;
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
            return;
        }
    }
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
    uint mi = instances[inst + 2u] * 48u;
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
    if (!hasTranslucentCompiled || params[9u] == 0u)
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

float3 cosineHemisphere(float u1, float u2, float3 n)
{
    float r = sqrt(max(u1, 0.0));
    float phi = 2.0 * PI * u2;
    float x = r * cos(phi);
    float y = r * sin(phi);
    float z = sqrt(max(1.0 - u1, 0.0));
    float3 t, b;
    basis(n, t, b);
    return normalize(t * x + b * y + n * z);
}

float3 shadeSpecDirectOnly(uint instIdx, float3 hitP, float3 nOut, float3 hitN, float3 hitAlb, float3 hitEm, float hitMetal, bool includeEm, uint seed)
{
    float3 directIrr = float3(0.0);
    float3 shOrg = hitP + nOut * 1.0e-4;
    uint mask = recvMask(instIdx);
    uint lightCount = params[5u];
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
        uint lo = (emitterCount == 1u) ? 0u : sampleAlias(emitterCount, hash01(seed + 11u));
        uint e = lo * 16u;
        float3 a = float3(emitters[e], emitters[e + 1u], emitters[e + 2u]);
        float3 b = float3(emitters[e + 3u], emitters[e + 4u], emitters[e + 5u]);
        float3 cTri = float3(emitters[e + 6u], emitters[e + 7u], emitters[e + 8u]);
        float3 le = float3(emitters[e + 9u], emitters[e + 10u], emitters[e + 11u]);
        float area = emitters[e + 12u];
        float selPdf = (emitterCount == 1u) ? 1.0 : max(emitters[e + 13u], 1.0e-8);
        float3 en = normalize(cross(b - a, cTri - a));
        float su = sqrt(hash01(seed + 23u));
        float u2 = hash01(seed + 37u);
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
    return (includeEm ? hitEm : float3(0.0)) + (1.0 - hitMetal) * hitAlb * directIrr;
}

float3 shadeSpecOpaqueHit(uint instIdx, float3 hitP, float3 nOut, float3 hitN, float3 hitAlb, float3 hitEm, float hitMetal, bool includeEm, float3 camOrg, float baseCell, bool useCache, uint seed)
{
    float3 baseRad = shadeSpecDirectOnly(instIdx, hitP, nOut, hitN, hitAlb, hitEm, hitMetal, includeEm, seed);
    float3 cached = float3(0.0);
    bool cacheHit = useCache && hashQuery(hitP, hitN, camOrg, baseCell, cached);
    // SHaRC v2 is continuously populated by `rc_probe_trace` and `rc_gather`; only trace the
    // fallback 1-bounce ray on cache misses (occluded surfaces behind glass/mirrors) plus a
    // light 3% refresh for dynamic lighting responsiveness.
    if (!cacheHit || hash01(seed + 131u) < 0.03)
    {
        float3 bDir = cosineHemisphere(hash01(seed + 137u), hash01(seed + 149u), hitN);
        RayDesc br;
        br.Origin = hitP + nOut * max(baseCell * 0.02, 2.0e-3);
        br.Direction = bDir;
        br.TMin = 1.0e-3;
        br.TMax = 1.0e30;
        RayQuery<RAY_FLAG_FORCE_OPAQUE> bq;
        bq.TraceRayInline(scene, RAY_FLAG_NONE, 0x02u, br);
        bq.Proceed();
        float3 fresh = float3(0.0);
        if (bq.CommittedStatus() != COMMITTED_TRIANGLE_HIT)
        {
            bool hasEnv = (params[7u] > 0u && params[8u] > 0u);
            fresh = hasEnv ? envRadiance(bDir) : float3(pf(14u), pf(15u), pf(16u));
        }
        else
        {
            uint bi = bq.CommittedInstanceIndex();
            uint bp = bq.CommittedPrimitiveIndex();
            float2 bb = bq.CommittedTriangleBarycentrics();
            uint binst = bi * 16u;
            uint bvo = instances[binst];
            uint btri = instances[binst + 1u] + 3u * bp;
            uint bmi = instances[binst + 2u] * 48u;
            uint bi0 = indices[btri] + bvo;
            uint bi1 = indices[btri + 1u] + bvo;
            uint bi2 = indices[btri + 2u] + bvo;
            InstXform bxf = loadInstXform(binst + 4u);
            float3 bp0 = xformPoint(bxf, vertexPos(bi0));
            float3 bp1 = xformPoint(bxf, vertexPos(bi1));
            float3 bp2 = xformPoint(bxf, vertexPos(bi2));
            float3 bHitP = (1.0 - bb.x - bb.y) * bp0 + bb.x * bp1 + bb.y * bp2;
            float3 bng = normalize(cross(bp1 - bp0, bp2 - bp0));
            float3 bnOut = dot(bng, bDir) <= 0.0 ? bng : -bng;
            float3 bAlb = float3(materials[bmi], materials[bmi + 1u], materials[bmi + 2u]);
            float3 bEm = float3(materials[bmi + 3u], materials[bmi + 4u], materials[bmi + 5u]);
            float bMet = materials[bmi + 6u];
            float3 bCached = float3(0.0);
            if (useCache)
                hashQuery(bHitP, bnOut, camOrg, baseCell, bCached);
            fresh = shadeSpecDirectOnly(bi, bHitP, bnOut, bnOut, bAlb, bEm, bMet, false, seed + 173u)
                  + (1.0 - bMet) * bAlb * bCached;
        }
        if (useCache)
            hashDeposit(hitP, hitN, camOrg, baseCell, fresh);
        if (!cacheHit)
            cached = fresh;
    }
    return baseRad + (1.0 - hitMetal) * hitAlb * cached;
}

float3 traceSpecularChain(float3 curOrg, float3 curDir, float3 thr, float3 camOrg, float baseCell, bool useCache, uint seed, float lambda = -1.0, bool includeEm0 = true)
{
    bool hasEnv = (params[7u] > 0u && params[8u] > 0u);
    float3 sky = float3(pf(14u), pf(15u), pf(16u));

    for (uint bounce = 0u; bounce < 8u; bounce++)
    {
        if (max(thr.x, max(thr.y, thr.z)) < 1.0e-3)
            return float3(0.0);
        RayDesc ray;
        ray.Origin = curOrg;
        ray.Direction = curDir;
        ray.TMin = 1.0e-3;
        ray.TMax = 1.0e30;
        RayQuery<RAY_FLAG_FORCE_OPAQUE> q;
        q.TraceRayInline(scene, RAY_FLAG_NONE, 0x0Cu, ray);
        q.Proceed();
        if (q.CommittedStatus() != COMMITTED_TRIANGLE_HIT)
            return thr * (hasEnv ? envRadiance(curDir) : sky);

        uint instIdx = q.CommittedInstanceIndex();
        uint prim = q.CommittedPrimitiveIndex();
        float2 bary = q.CommittedTriangleBarycentrics();
        uint inst = instIdx * 16u;
        uint vo = instances[inst];
        uint tri = instances[inst + 1u] + 3u * prim;
        uint mi = instances[inst + 2u] * 48u;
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
        bool outside = dot(ng, curDir) <= 0.0;
        float3 ngFace = outside ? ng : -ng;
        float3 nFace = ngFace;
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
            nFace = outside ? ns : -ns;
            if (outside)
                hitP = shadingPointOffset(hitP, p0, p1, p2, wn0, wn1, wn2, b1, b2, ngFace);
        }
        float3 hitAlb = float3(materials[mi], materials[mi + 1u], materials[mi + 2u]);
        float3 hitEm = float3(materials[mi + 3u], materials[mi + 4u], materials[mi + 5u]);
        float hitMetal = materials[mi + 6u];
        float hitRough = materials[mi + 7u];
        uint texBase = uint(materials[mi + 10u]);
        uint texMR = uint(materials[mi + 11u]);
        uint texEm = uint(materials[mi + 12u]);
        if (texBase > 0u || texMR > 0u || texEm > 0u)
        {
            float2 uv = b0 * float2(uvs[8u * i0], uvs[8u * i0 + 1u])
                      + b1 * float2(uvs[8u * i1], uvs[8u * i1 + 1u])
                      + b2 * float2(uvs[8u * i2], uvs[8u * i2 + 1u]);
            if (texBase > 0u)
                hitAlb *= texHeap.textures[NonUniformResourceIndex(texBase - 1u)]
                    .SampleLevel(texHeap.linearSampler, uv, 2.0)
                    .rgb;
            if (texMR > 0u)
            {
                float2 hRM = texHeap.textures[NonUniformResourceIndex(texMR - 1u)]
                    .SampleLevel(texHeap.linearSampler, uv, 2.0)
                    .yz;
                hitRough *= hRM.x;
                hitMetal *= hRM.y;
            }
            if (texEm > 0u)
                hitEm *= texHeap.textures[NonUniformResourceIndex(texEm - 1u)]
                    .SampleLevel(texHeap.linearSampler, uv, 2.0)
                    .rgb;
        }
        float hitTrans = materials[mi + 8u];
        float hitIor = max(materials[mi + 9u], 1.001);
        float hitDisp = materials[mi + 21u];
        if (lambda >= 0.0 && hitDisp > 1.0e-4)
            hitIor = dispersiveIor(hitIor, hitDisp, lambda);
        uint bSeed = seed + bounce * 97u;

        if (hitTrans > 0.01 && hash01(bSeed + 19u) < hitTrans * (1.0 - hitMetal))
        {
            float eta = outside ? hitIor : (1.0 / hitIor);
            float3 woHit = -curDir;
            float hitAlpha = max(hitRough * hitRough, 1.0e-3);
            float3 hHit = hitRough > 0.02 ? sampleVndfWorld(woHit, nFace, hitAlpha, hash01(bSeed + 31u), hash01(bSeed + 47u)) : nFace;
            if (dot(woHit, hHit) <= 0.0) hHit = nFace;
            float cI = max(dot(woHit, hHit), 1.0e-4);
            float fHit = fresnelDielectric(cI, eta);
            float rHit = 1.0 / eta;
            float kHit = 1.0 - rHit * rHit * (1.0 - cI * cI);
            if (kHit <= 0.0 || hash01(bSeed + 67u) < fHit)
            {
                float3 refl = normalize(reflect(curDir, hHit));
                if (dot(refl, ngFace) <= 0.0) refl = normalize(reflect(curDir, ngFace));
                curDir = refl;
                curOrg = hitP + ngFace * 1.0e-3;
            }
            else
            {
                float3 refr = normalize(-woHit * rHit + (rHit * cI - sqrt(kHit)) * hHit);
                if (dot(refr, ngFace) >= 0.0)
                {
                    float cG = max(dot(woHit, ngFace), 1.0e-4);
                    float kG = 1.0 - rHit * rHit * (1.0 - cG * cG);
                    if (kG <= 0.0)
                    {
                        curDir = normalize(reflect(curDir, ngFace));
                        curOrg = hitP + ngFace * 1.0e-3;
                        continue;
                    }
                    refr = normalize(-woHit * rHit + (rHit * cG - sqrt(kG)) * ngFace);
                }
                curDir = refr;
                curOrg = hitP - ngFace * 1.0e-3;
                thr *= hitAlb * (rHit * rHit);
            }
            continue;
        }

        if (hitMetal > 0.7 && hitRough < 0.35 && bounce < 7u)
        {
            float3 woHit = -curDir;
            float hitAlpha = max(hitRough * hitRough, 1.0e-3);
            float3 hHit = hitRough > 0.02 ? sampleVndfWorld(woHit, nFace, hitAlpha, hash01(bSeed + 31u), hash01(bSeed + 47u)) : nFace;
            if (dot(woHit, hHit) <= 0.0) hHit = nFace;
            float3 refl = normalize(reflect(curDir, hHit));
            if (dot(refl, ngFace) <= 0.0) refl = normalize(reflect(curDir, ngFace));
            float woh = max(dot(woHit, hHit), 1.0e-4);
            thr *= schlick(hitAlb, woh);
            curDir = refl;
            curOrg = hitP + ngFace * 1.0e-3;
            continue;
        }

        bool incEm = (bounce > 0u) || includeEm0;
        return thr * shadeSpecOpaqueHit(instIdx, hitP, ngFace, nFace, hitAlb, hitEm, hitMetal, incEm, camOrg, baseCell, useCache, bSeed);
    }
    return float3(0.0);
}

[shader("compute")]
[numthreads(8, 8, 1)]
void rc_gather_spec(uint3 gid : SV_GroupID, uint3 ltid : SV_GroupThreadID)
{
    uint packedTile = rcSpecTileList[4u + gid.x];
    uint2 tid = uint2(packedTile & 0xFFFFu, packedTile >> 16u) * 8u + ltid.xy;
    uint w = params[0u];
    uint h = params[1u];
    if (tid.x >= w || tid.y >= h)
        return;

    // Fast 10-instruction early-out: skip 85–95% of matte/rough diffuse tiles immediately!
    uint2 ids = curIds[tid.xy];
    if (ids.x == 0u)
        return;
    uint mi = (ids.y - 1u) * 48u;
    float4 prevS = texSpecOut[tid.xy];
    float metallic = materials[mi + 6u];
    float rough = materials[mi + 7u];
    if (prevS.a >= 0.0)
    {
        uint packedRM = uint(round(prevS.a));
        rough = float(packedRM & 63u) * (1.0 / 63.0);
        metallic = float((packedRM >> 6u) & 31u) * (1.0 / 31.0);
    }
    float transmission = materials[mi + 8u];
    float coat = materials[mi + 15u];
    float coatRough = materials[mi + 16u];
    float sss = materials[mi + 24u];
    float volDensity = materials[mi + 31u];

    uint giFlags = params[52u];
    bool useSpec = (giFlags & 2u) != 0u;
    bool probeRoughSpecOn = (rcParams[8u] & 8u) != 0u;
    float effRoughGlobal = (coat > 0.35) ? min(rough, coatRough) : rough;
    bool eligibleProbeSpec = useSpec && probeRoughSpecOn && (transmission < 0.01) && (coat <= 0.1) && (effRoughGlobal >= 0.24) && (effRoughGlobal < 0.82);
    float probeSpecBlend = eligibleProbeSpec ? smoothstep(0.24, 0.36, effRoughGlobal) : 0.0;
    bool willTraceSpec = useSpec && (probeSpecBlend < 0.999) && (rough < 0.45 || metallic > 0.25 || coat > 0.1 || transmission > 0.01);
    bool needTrans = (transmission > 0.001 && metallic < 0.999);
    bool needSss = (sss > 0.001 && volDensity <= 0.0);
    if (!willTraceSpec && !needTrans && !needSss)
        return;

    uint pixel = tid.y * w + tid.x;
    float4 ad = albedoDepth[pixel];
    float depth = ad.w;
    if (depth <= 0.0)
        return;

    float4 prevI = texIndirectOut[tid.xy];
    uint packedAux = uint(max(prevI.a, 0.0) + 0.5);
    float giW = float((packedAux >> 5u) & 31u) * (1.0 / 31.0);
    float specBentAo = float(packedAux & 31u) * (1.0 / 31.0);
    if (giW <= 1.0e-3 && !needTrans)
        return;

    float4 guide = curGuide[tid.xy];
    float3 n = normalize(guide.xyz);
    float3 albedo = ad.rgb;
    float ior = max(materials[mi + 9u], 1.001);
    float dispersion = materials[mi + 21u];

    float tanHalf = pf(2u);
    float pixelAspect = max(pf(59u), 1.0e-4);
    float aspect = (float(w) / float(h)) * pixelAspect;
    bool isOrtho = (params[58u] & 1u) != 0u;
    float3 rayOrg;
    float3 camDir;
    float3 rayDir = pixelRay(float2(tid.xy) + 0.5, w, h, tanHalf, aspect, isOrtho, rayOrg, camDir);
    float rayT = depth / max(-camDir.z, 1.0e-4);
    float3 p = rayOrg + rayDir * rayT;
    float3 wo = -rayDir;
    float woN = max(dot(wo, n), 1.0e-4);

    uint frameIdx = params[4u];
    bool useCache = (giFlags & 4u) != 0u;
    float baseCell = max(pf(53u), 0.05);
    float maxRad = pf(54u);
    float aoStrength = max(pf(57u), 0.0);
    bool multiscatter = params[10u] != 0u;
    float3 camOrg = float3(pf(24u), pf(28u), pf(32u));

    float baseAlpha = max(rough * rough, 1.0e-3);
    float coatAlpha = max(coatRough * coatRough, 1.0e-3);
    float fSel = fresnelDielectric(woN, ior);
    float fSelEval = (multiscatter && transmission < 1.0)
        ? (fSel * ggxAlbedo(woN, baseAlpha))
        : fSel;
    float coatP = coat * fresnelDielectric(woN, 1.5);
    float coatAtten = (multiscatter && coat > 0.0)
        ? (coatP * ggxAlbedo(woN, coatAlpha))
        : coatP;
    float kD = (1.0 - metallic) * (1.0 - transmission) * (1.0 - fSelEval) * (1.0 - coatAtten);

    // 1. Real-time Hardware RayQuery backlit subsurface transmission (matches A4 gi_trace 1-to-1).
    float3 sssAdd = float3(0.0);
    if (needSss && kD > 1.0e-3 && giW > 1.0e-3)
    {
        float3 sssRad = float3(materials[mi + 25u], materials[mi + 26u], materials[mi + 27u]);
        float3 aSss = clamp(albedo, float3(0.001), float3(0.999));
        float3 sssAlpha = 1.0 - exp(aSss * (-5.09406 + aSss * (2.61188 - aSss * 4.31805)));
        float3 sssDiffLen = sssRad * rsqrt(max(float3(1.0) - sssAlpha, float3(0.015))) * 1.15;
        float sssDiffMax = max(sssDiffLen.x, max(sssDiffLen.y, sssDiffLen.z));
        if (sssDiffMax > 1.0e-4)
        {
            uint targetInst = ids.x - 1u;
            uint mask = recvMask(targetInst);
            uint lightCount = params[5u];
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
                    float3 toL = vec - p;
                    float d2 = dot(toL, toL);
                    dist = sqrt(d2);
                    wi = toL / max(dist, 1.0e-5);
                    liRad = col / max(d2, 1.0e-4);
                    if (lights[o + 15u] != 0u)
                        liRad *= iesFactor(lights[o + 15u] - 1u, -wi);
                    if (kind == 2u)
                    {
                        float3 axis = float3(asfloat(lights[o + 8u]), asfloat(lights[o + 9u]), asfloat(lights[o + 10u]));
                        float att = saturate(dot(axis, -wi) * asfloat(lights[o + 11u]) + asfloat(lights[o + 12u]));
                        liRad *= att * att;
                    }
                }
                if (dot(n, wi) < 0.05)
                {
                    RayDesc sr;
                    sr.Origin = p - n * 4.0e-3;
                    sr.Direction = wi;
                    sr.TMin = 0.0;
                    sr.TMax = sssDiffMax * 3.0;
                    RayQuery<RAY_FLAG_FORCE_OPAQUE> sq;
                    sq.TraceRayInline(scene, 0, 0xFF, sr);
                    while (sq.Proceed()) { }
                    if (sq.CommittedStatus() == COMMITTED_TRIANGLE_HIT && sq.CommittedInstanceIndex() == targetInst)
                    {
                        float thick = sq.CommittedRayT();
                        if (thick > 4.0e-3)
                        {
                            uint ei = targetInst * 16u;
                            uint etri = instances[ei + 1u] + 3u * sq.CommittedPrimitiveIndex();
                            uint evo = instances[ei];
                            InstXform exf = loadInstXform(ei + 4u);
                            float3 ep0 = xformPoint(exf, vertexPos(indices[etri] + evo));
                            float3 ep1 = xformPoint(exf, vertexPos(indices[etri + 1u] + evo));
                            float3 ep2 = xformPoint(exf, vertexPos(indices[etri + 2u] + evo));
                            float3 nExit = normalize(cross(ep1 - ep0, ep2 - ep0));
                            if (dot(wi, nExit) > 0.0)
                            {
                                float3 pExit = sr.Origin + wi * thick;
                                float exitLit = shadowSimple(pExit + nExit * 3.0e-3, wi, dist * (1.0 - 1.0e-3));
                                if (exitLit > 0.0)
                                {
                                    float3 sssTrans = exp(-thick / max(sssDiffLen, float3(1.0e-3)));
                                    float exitCos = 0.30 + 0.70 * saturate(dot(nExit, wi));
                                    sssAdd += (kD * albedo / PI) * sss * sssTrans * exitLit * exitCos * liRad;
                                }
                            }
                        }
                    }
                }
            }
        }
        if (any(sssAdd > float3(0.0)))
            texIndirectOut[tid.xy] = float4(prevI.rgb + giW * sssAdd, 0.0);
    }

    // 2. Sharp Specular & 8-Bounce Glass Refraction + Continuous Dispersion (HWRT Hit Lighting).
    float3 addedSpec = float3(0.0);
    float specMaxRad = maxRad * 4.0;
    uint seed = pixel * 1973u + frameIdx * 9277u + 26699u;

    if (willTraceSpec && giW > 1.0e-3)
    {
        float effRough = (coat > 0.35) ? min(rough, coatRough) : rough;
        float effAlpha = max(effRough * effRough, 1.0e-3);
        float2 bnSpec = rcBlueNoise2(tid.xy, frameIdx, 3u);
        float3 hVec = (effRough < 0.025) ? n : sampleVndfWorld(wo, n, effAlpha, bnSpec.x, bnSpec.y);
        float3 wiSpec = reflect(-wo, hVec);
        if (dot(wiSpec, n) <= 0.0)
            wiSpec = reflect(-wo, n);
        float wiN = dot(wiSpec, n);
        if (wiN > 0.0)
        {
            float3 rayOrgS = p + n * max(baseCell * 0.02, 2.0e-3);
            bool includeEm0 = (effRough < 0.06);
            float3 specRad = traceSpecularChain(rayOrgS, wiSpec, float3(1.0), camOrg, baseCell, useCache, seed + 53u, -1.0, includeEm0);
            specRad = clampFirefly(max(specRad, float3(0.0)), specMaxRad);

            float woh = max(dot(wo, hVec), 1.0e-4);
            float gBase = (rough < 0.025) ? 1.0 : G1(wiN, baseAlpha);
            float gCoat = (coatRough < 0.025) ? 1.0 : G1(wiN, coatAlpha);
            float3 msCond = (multiscatter && metallic > 0.0 && rough >= 0.025)
                ? (1.0 + albedo * (1.0 / max(ggxAlbedo(woN, baseAlpha), 0.05) - 1.0))
                : float3(1.0);
            float3 fDiel = (transmission > 0.001 && dispersion > 1.0e-4)
                ? float3(
                    fresnelDielectric(woh, dispersiveIor(ior, dispersion, 0.25)),
                    fresnelDielectric(woh, dispersiveIor(ior, dispersion, 0.50)),
                    fresnelDielectric(woh, dispersiveIor(ior, dispersion, 0.78)))
                : float3(fresnelDielectric(woh, ior));
            float3 fCond = schlick(albedo, woh) * msCond;
            float3 F = lerp(fDiel, fCond, metallic) * gBase * (1.0 - coatAtten)
                     + float3(coat * fresnelDielectric(woh, 1.5) * gCoat);
            float specAo = specBentAo < 0.999
                ? lerp(1.0, saturate(pow(woN + specBentAo, exp2(-16.0 * effRough - 1.0)) - 1.0 + specBentAo), clamp(aoStrength * 0.65, 0.0, 1.0))
                : 1.0;
            addedSpec += F * specRad * specAo * (1.0 - probeSpecBlend);
        }
    }

    if (needTrans)
    {
        float2 bnTr = rcBlueNoise2(tid.xy, frameIdx, 4u);
        float3 hT = (rough > 0.02) ? sampleVndfWorld(wo, n, baseAlpha, bnTr.x, bnTr.y) : n;
        if (dot(wo, hT) <= 0.0) hT = n;
        float cI = max(dot(wo, hT), 1.0e-4);
        float3 transOrg = p - n * max(baseCell * 0.02, 2.0e-3);

        if (dispersion > 1.0e-4)
        {
            float jBand = frac(rcBlueNoise2(tid.xy, frameIdx, 5u).x + float(frameIdx) * 0.61803398875);
            float3 dispSum = float3(0.0);
            for (uint band = 0u; band < 3u; band++)
            {
                float uLam = (float(band) + jBand) * (1.0 / 3.0);
                float iorL = dispersiveIor(ior, dispersion, uLam);
                float fEntry = fresnelDielectric(cI, iorL);
                float r = 1.0 / iorL;
                float k = 1.0 - r * r * (1.0 - cI * cI);
                if (k > 0.0)
                {
                    float3 wiTrans = normalize(-wo * r + (r * cI - sqrt(k)) * hT);
                    if (dot(wiTrans, n) >= 0.0)
                    {
                        float cG = max(dot(wo, n), 1.0e-4);
                        float kG = 1.0 - r * r * (1.0 - cG * cG);
                        wiTrans = normalize(-wo * r + (r * cG - sqrt(max(kG, 0.0))) * n);
                    }
                    float3 transThr = albedo * (1.0 - metallic) * transmission * (1.0 - fEntry) * (r * r);
                    float3 transRad = traceSpecularChain(transOrg, wiTrans, transThr, camOrg, baseCell, useCache, seed + 193u + band * 71u, uLam);
                    dispSum += spectralWeight(uLam) * (1.0 / 3.0) * max(transRad, float3(0.0));
                }
            }
            addedSpec += clampFirefly(dispSum, specMaxRad);
        }
        else
        {
            float fEntry = fresnelDielectric(cI, ior);
            float r = 1.0 / ior;
            float k = 1.0 - r * r * (1.0 - cI * cI);
            if (k > 0.0)
            {
                float3 wiTrans = normalize(-wo * r + (r * cI - sqrt(k)) * hT);
                if (dot(wiTrans, n) >= 0.0)
                {
                    float cG = max(dot(wo, n), 1.0e-4);
                    float kG = 1.0 - r * r * (1.0 - cG * cG);
                    wiTrans = normalize(-wo * r + (r * cG - sqrt(max(kG, 0.0))) * n);
                }
                float3 transThr = albedo * (1.0 - metallic) * transmission * (1.0 - fEntry) * (r * r);
                float3 transRad = traceSpecularChain(transOrg, wiTrans, transThr, camOrg, baseCell, useCache, seed + 193u, -1.0);
                addedSpec += clampFirefly(max(transRad, float3(0.0)), specMaxRad);
            }
        }
    }

    float3 finalSpecAdd = giW * addedSpec;
    if (any(finalSpecAdd > float3(0.0)))
        texSpecOut[tid.xy] = float4(prevS.rgb + finalSpecAdd, 0.0);

    if (params[47u] == 0u && (any(sssAdd > float3(0.0)) || any(finalSpecAdd > float3(0.0))))
    {
        beautyOut[3u * pixel] += giW * sssAdd.x + finalSpecAdd.x;
        beautyOut[3u * pixel + 1u] += giW * sssAdd.y + finalSpecAdd.y;
        beautyOut[3u * pixel + 2u] += giW * sssAdd.z + finalSpecAdd.z;
        if (params[12u] != 0u)
        {
            uint lo = LIGHTING_STRIDE * pixel;
            lightingOut[lo + 3u] += giW * sssAdd.x;
            lightingOut[lo + 4u] += giW * sssAdd.y;
            lightingOut[lo + 5u] += giW * sssAdd.z;
            lightingOut[lo + 6u] += finalSpecAdd.x;
            lightingOut[lo + 7u] += finalSpecAdd.y;
            lightingOut[lo + 8u] += finalSpecAdd.z;
        }
    }
}
