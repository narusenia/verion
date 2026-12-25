// Aerion RC Pass 10: Full-Resolution Bilateral Screen Probe Gather + Specular Routing.
// Interpolates L2 SH9 irradiance and Bent Normal from the 4 surrounding Screen Probes
// (preferring adaptive 8x8 sub-probes on geometric edges), applies Jimenez multi-bounce AO
// and sub-tile micro-crevice GTAO, and runs HWRT glossy/8-bounce glass/dispersion specular
// chains + backlit SSS—outputting directly into Aerion's `texIndirectOut` and `texSpecOut`.

#include "../include/tex_heap.slang"
#include "../include/terminator.slang"
#include "../include/rc_common.slang"

static const float PI = 3.14159265358979323846;
static const uint GGX_ALBEDO_N = 32u;
static const uint ALBEDO_WORDS = 1024u + 256u + 4608u;
static const uint LIGHTING_STRIDE = 89u;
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
StructuredBuffer<float> albedoDepth;
StructuredBuffer<uint> params;   // Aerion 60-word GI/camera params
StructuredBuffer<uint> rcParams; // 16-word RC params
StructuredBuffer<uint> rcProbeHeaders;
StructuredBuffer<float> rcProbeSh;
Texture2D<uint> rcTileAdaptive;
Texture2D<float4> rcProbeFiltered;

Texture2D<float4> curGuide;
Texture2D<uint2> curIds;
RWStructuredBuffer<uint> hashKeys;
RWStructuredBuffer<uint> hashAccum;
StructuredBuffer<float> hashRadiance;

RWTexture2D<float4> texIndirectOut;
RWTexture2D<float4> texSpecOut;
RWTexture2D<float4> rcStylizeGuideOut; // (dominantIndirectDir.xyz, probeBentAo)
RWStructuredBuffer<float> beautyOut;
RWStructuredBuffer<float> lightingOut;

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

float3 gtaoMultiBounce(float ao, float3 albedo)
{
    float3 a = 2.0404 * albedo - 0.3324;
    float3 b = -4.7951 * albedo + 0.6417;
    float3 c = 2.7552 * albedo + 0.6903;
    float3 mb = max(ao, ((ao * a + b) * ao + c) * ao);
    return clamp(mb, float3(0.0), float3(1.0));
}

// Fast inline sub-tile GTAO (2 slices x 6 taps) clamped to micro-crevice radius so Screen Probe
// HWRT visibility is never double-occluded in macro room corners.
float evalMicroGtao(uint2 px, uint w, uint h, float3 p, float3 n, float z, float3 camOrg, float tanHalf, float aspect, float aoRadius, float aoStrength, uint frameIdx)
{
    float microR = min(aoRadius, 0.35);
    if (microR <= 1.0e-3 || aoStrength <= 1.0e-3 || z <= 1.0e-4)
        return 1.0;
    float pxRadius = clamp(microR * float(h) / max(2.0 * z * tanHalf, 1.0e-3), 1.5, 16.0);
    float2 bn = rcBlueNoise2(px, frameIdx, 2u);
    float invW = 1.0 / float(w);
    float invH = 1.0 / float(h);
    float3 rX = float3(pf(21u), pf(25u), pf(29u)) * (2.0 * invW * aspect * tanHalf);
    float3 rY = float3(pf(22u), pf(26u), pf(30u)) * (-2.0 * invH * tanHalf);
    float3 rayBase = float3(pf(21u), pf(25u), pf(29u)) * ((-1.0 + pf(17u)) * aspect * tanHalf)
                   + float3(pf(22u), pf(26u), pf(30u)) * ((1.0 + pf(18u)) * tanHalf)
                   - float3(pf(23u), pf(27u), pf(31u));
    float occSum = 0.0;
    for (uint s = 0u; s < 2u; s++)
    {
        float ang = (float(s) + bn.x) * (PI * 0.5);
        float2 dir2 = float2(cos(ang), sin(ang));
        float hPos = 0.0;
        float hNeg = 0.0;
        for (int side = -1; side <= 1; side += 2)
        {
            float best = 0.0;
            [unroll]
            for (uint st = 0u; st < 3u; st++)
            {
                float fracR = (st == 0u ? 0.25 : (st == 1u ? 0.58 : 1.0)) * (0.65 + 0.35 * bn.y);
                float2 sp = float2(px) + 0.5 + dir2 * (float(side) * pxRadius * fracR);
                if (sp.x < 0.0 || sp.x >= float(w) || sp.y < 0.0 || sp.y >= float(h))
                    continue;
                int2 ip = int2(sp);
                float sz = curGuide.Load(int3(ip, 0)).w;
                if (sz <= 0.0)
                    continue;
                float3 sPos = camOrg + (rayBase + (float(ip.x) + 0.5) * rX + (float(ip.y) + 0.5) * rY) * sz;
                float3 d = sPos - p;
                float d2 = dot(d, d);
                if (d2 < 1.0e-6 || d2 > microR * microR)
                    continue;
                float sinH = saturate(dot(d, n) * rsqrt(d2) - 0.12);
                float falloff = saturate(1.0 - d2 / (microR * microR));
                best = max(best, sinH * falloff);
            }
            if (side > 0) hPos = best; else hNeg = best;
        }
        occSum += hPos + hNeg;
    }
    return pow(saturate(1.0 - occSum * 0.22), aoStrength);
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
    return (includeEm ? hitEm : float3(0.0)) + (1.0 - hitMetal) * hitAlb * directIrr;
}

float3 shadeSpecOpaqueHit(uint instIdx, float3 hitP, float3 nOut, float3 hitN, float3 hitAlb, float3 hitEm, float hitMetal, bool includeEm, float3 camOrg, float baseCell, bool useCache, uint seed)
{
    float3 baseRad = shadeSpecDirectOnly(instIdx, hitP, nOut, hitN, hitAlb, hitEm, hitMetal, includeEm, seed);
    float3 cached = float3(0.0);
    bool cacheHit = useCache && hashQuery(hitP, hitN, camOrg, baseCell, cached);
    // Surfaces occluded behind glass or mirrors never receive primary-camera deposits: fill cache
    // misses (and refresh 25% of hits) with a 1-bounce diffuse ray and populate the hash cache.
    if (!cacheHit || hash01(seed + 131u) < 0.25)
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
            uint bmi = instances[binst + 2u] * 44u;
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

float3 sampleProbeOctBilinear(uint probeIdx, uint atlasCols, float3 dir)
{
    uint2 origin = rcProbeAtlasOrigin(probeIdx, atlasCols);
    float2 uv = saturate(rcOctEncode(dir));
    float2 pos = uv * float(RC_OCT_RES) - 0.5;
    int2 c0 = clamp(int2(floor(pos)), int2(0, 0), int2(int(RC_OCT_RES) - 1, int(RC_OCT_RES) - 1));
    int2 c1 = min(c0 + int2(1, 1), int2(int(RC_OCT_RES) - 1, int(RC_OCT_RES) - 1));
    float2 f = saturate(pos - float2(c0));
    float3 s00 = rcProbeFiltered.Load(int3(int2(origin) + c0, 0)).rgb;
    float3 s10 = rcProbeFiltered.Load(int3(int2(origin) + int2(c1.x, c0.y), 0)).rgb;
    float3 s01 = rcProbeFiltered.Load(int3(int2(origin) + int2(c0.x, c1.y), 0)).rgb;
    float3 s11 = rcProbeFiltered.Load(int3(int2(origin) + c1, 0)).rgb;
    return lerp(lerp(s00, s10, f.x), lerp(s01, s11, f.x), f.y);
}

// 4-tap GGX rough-specular cone lookup in a single Screen Probe's filtered octahedral radiance atlas.
float3 sampleProbeGgxCone(uint probeIdx, uint atlasCols, float3 reflDir, float3 surfN, float rough)
{
    float3 t, b;
    basis(reflDir, t, b);
    // Effective GGX cone half-angle grows smoothly with roughness^2.
    float spread = clamp(rough * rough * 0.75, 0.04, 0.55);
    static const float2 OFFSETS[4] = {
        float2( 0.866,  0.500),
        float2(-0.866,  0.500),
        float2( 0.500, -0.866),
        float2(-0.500, -0.866)
    };
    float3 sum = sampleProbeOctBilinear(probeIdx, atlasCols, reflDir) * 0.40;
    float wSum = 0.40;
    [unroll]
    for (uint k = 0u; k < 4u; k++)
    {
        float3 d = normalize(reflDir + (t * OFFSETS[k].x + b * OFFSETS[k].y) * spread);
        if (dot(d, surfN) < 0.02)
            d = normalize(d + surfN * (0.02 - dot(d, surfN)));
        sum += sampleProbeOctBilinear(probeIdx, atlasCols, d) * 0.15;
        wSum += 0.15;
    }
    return sum / wSum;
}

// Multi-bounce dielectric glass (with continuous Cauchy dispersion) & mirror specular chain.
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
void rc_gather(uint3 tid : SV_DispatchThreadID)
{
    uint w = params[0u];
    uint h = params[1u];
    if (tid.x >= w || tid.y >= h)
        return;

    uint pixel = tid.y * w + tid.x;
    uint2 ids = curIds[tid.xy];
    float4 guide = curGuide[tid.xy];
    float4 prevS = texSpecOut[tid.xy];
    float4 prevI = texIndirectOut[tid.xy];
    float giW = prevI.a;
    float depth = albedoDepth[4u * pixel + 3u];
    if (ids.x == 0u || depth <= 0.0)
        return;

    float3 n = normalize(guide.xyz);
    float3 albedo = float3(albedoDepth[4u * pixel], albedoDepth[4u * pixel + 1u], albedoDepth[4u * pixel + 2u]);
    uint mi = (ids.y - 1u) * 44u;
    float metallic = materials[mi + 6u];
    float rough = materials[mi + 7u];
    if (prevS.a >= 0.0)
    {
        uint packedRM = uint(round(prevS.a));
        rough = float(packedRM & 63u) * (1.0 / 63.0);
        metallic = float((packedRM >> 6u) & 31u) * (1.0 / 31.0);
    }
    float transmission = materials[mi + 8u];
    float ior = max(materials[mi + 9u], 1.001);
    float dispersion = materials[mi + 21u];
    float coat = materials[mi + 15u];
    float coatRough = materials[mi + 16u];
    float sss = materials[mi + 24u];
    float volDensity = materials[mi + 31u];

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
    uint giFlags = params[52u];
    bool useSpec = (giFlags & 2u) != 0u;
    bool useCache = (giFlags & 4u) != 0u;
    bool useAo = (giFlags & 8u) != 0u;
    float baseCell = max(pf(53u), 0.05);
    float maxRad = pf(54u);
    float aoRadius = max(pf(56u), 0.05);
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
    bool probeRoughSpecOn = (rcParams[8u] & 8u) != 0u;
    float effRoughGlobal = (coat > 0.35) ? min(rough, coatRough) : rough;
    // Roughness routing:
    // - Sharp (< 0.24), glass, or clearcoat: 100% HWRT specular chain.
    // - Cross-fade [0.24, 0.36]: smooth blend between HWRT and Probe GGX Cone (zero seam!).
    // - Medium-rough [0.36, 0.82] (non-glass, non-clearcoat): 100% Probe GGX Cone (0 extra HWRT rays!).
    bool eligibleProbeSpec = useSpec && probeRoughSpecOn && (transmission < 0.01) && (coat <= 0.1) && (effRoughGlobal >= 0.24) && (effRoughGlobal < 0.82);
    float probeSpecBlend = eligibleProbeSpec ? smoothstep(0.24, 0.36, effRoughGlobal) : 0.0;
    bool willTraceSpec = useSpec && (probeSpecBlend < 0.999) && (rough < 0.45 || metallic > 0.25 || coat > 0.1 || transmission > 0.01);
    bool willAnySpec = willTraceSpec || (probeSpecBlend > 0.001);
    float kD = (1.0 - metallic) * (1.0 - transmission) * (1.0 - fSelEval) * (1.0 - coatAtten);
    float3 diffBrdfWeight = kD * albedo;
    if (!willAnySpec && transmission < 0.01)
        diffBrdfWeight += float3((1.0 - metallic) * fSelEval * (1.0 - coatAtten));

    // 1. Bilateral Full-Resolution Screen Probe Gather (SH9 + Dominant Dir + Bent Normal + Probe GGX Cone).
    float3 indirectDiffuse = float3(0.0);
    float3 probeRoughSpecRad = float3(0.0);
    float3 probeDomDir = float3(0.0);
    float probeAo = 1.0;

    bool needProbes = (any(diffBrdfWeight > float3(1.0e-3)) || probeSpecBlend > 0.001) && giW > 1.0e-3 && volDensity <= 0.0;
    if (needProbes)
    {
        uint gridW = rcParams[2u];
        uint gridH = rcParams[3u];
        uint tileSize = rcParams[4u];
        uint atlasCols = rcParams[5u];
        uint maxProbes = rcParams[6u];
        bool staticFrame = (rcParams[8u] & 64u) != 0u;
        float3 reflDir = normalize(reflect(-wo, n));
        if (dot(reflDir, n) < 0.02)
            reflDir = normalize(reflDir + n * (0.02 - dot(reflDir, n)));

        // Subtle spatiotemporal blue-noise jitter eliminates 16x16 grid banding.
        float2 jit = staticFrame ? float2(0.0) : (rcBlueNoise2(tid.xy, frameIdx, 1u) - 0.5) * 0.5;
        float2 probeCoord = (float2(tid.xy) + 0.5) / float(tileSize) - 0.5 + jit;
        int2 base0 = int2(floor(probeCoord));
        float2 fracP = saturate(probeCoord - float2(base0));

        float3 irrSum = float3(0.0);
        float3 specConeSum = float3(0.0);
        float3 bentSum = float3(0.0);
        float3 domDirSum = float3(0.0);
        float wSum = 0.0;
        float bestScore = -1.0;
        uint bestProbe = RC_INVALID_PROBE;
        float planeTol = max(0.03 * depth, 0.025);

        // First check the pixel's exact 8x8 adaptive sub-tile probe (crisp silhouettes & corners!).
        uint2 subCoord = min(tid.xy / max(tileSize / 2u, 1u), uint2(gridW * 2u - 1u, gridH * 2u - 1u));
        uint exactSub = rcTileAdaptive[subCoord];
        if (exactSub != RC_INVALID_PROBE && exactSub < maxProbes)
        {
            RcProbeHeader ah = rcLoadProbeHeader(rcProbeHeaders, exactSub);
            if ((ah.flags & 2u) != 0u) // adaptive probe present here
            {
                float pDist = abs(dot(n, ah.worldPos - p));
                float nDot = saturate(dot(n, ah.normal));
                float wP = exp(-pDist / max(planeTol, 1.0e-3)) * pow(nDot, 4.0) * 2.0;
                if (wP > 0.01)
                {
                    irrSum += rcEvalSh9Irradiance(rcProbeSh, exactSub, n) * wP;
                    if (probeSpecBlend > 0.001)
                        specConeSum += sampleProbeGgxCone(exactSub, atlasCols, reflDir, n, effRoughGlobal) * wP;
                    bentSum += rcLoadBentNormal(rcProbeSh, exactSub) * wP;
                    domDirSum += rcEvalSh9DominantDir(rcProbeSh, exactSub) * wP;
                    wSum += wP;
                }
                bestScore = wP;
                bestProbe = exactSub;
            }
        }

        // 2x2 bilinear base probes (with adaptive sub-probe substitution when closer in plane/normal).
        [unroll]
        for (uint c = 0u; c < 4u; c++)
        {
            int2 tc = clamp(base0 + int2(int(c & 1u), int(c >> 1u)), int2(0, 0), int2(int(gridW) - 1, int(gridH) - 1));
            float bw = ((c & 1u) != 0u ? fracP.x : (1.0 - fracP.x)) * ((c >> 1u) != 0u ? fracP.y : (1.0 - fracP.y));
            uint pIdx = uint(tc.y) * gridW + uint(tc.x);

            // Check if the adaptive sub-tile closest to this pixel has a better-fitting probe.
            uint2 sc = min(uint2(tc) * 2u + uint2(tid.x >= uint(tc.x) * tileSize + tileSize / 2u ? 1u : 0u,
                                                 tid.y >= uint(tc.y) * tileSize + tileSize / 2u ? 1u : 0u),
                           uint2(gridW * 2u - 1u, gridH * 2u - 1u));
            uint subIdx = rcTileAdaptive[sc];
            if (subIdx != RC_INVALID_PROBE && subIdx < maxProbes)
                pIdx = subIdx;

            RcProbeHeader ph = rcLoadProbeHeader(rcProbeHeaders, pIdx);
            if ((ph.flags & 1u) == 0u)
                continue;

            float pDist = abs(dot(n, ph.worldPos - p));
            float nDot = saturate(dot(n, ph.normal));
            float instBonus = (ph.instId == ids.x) ? 1.25 : 1.0;
            float wGeom = exp(-pDist / max(planeTol, 1.0e-3)) * pow(nDot, 4.0) * instBonus;
            float w = bw * wGeom;
            if (wGeom > bestScore)
            {
                bestScore = wGeom;
                bestProbe = pIdx;
            }
            if (w > 1.0e-4)
            {
                irrSum += rcEvalSh9Irradiance(rcProbeSh, pIdx, n) * w;
                if (probeSpecBlend > 0.001)
                    specConeSum += sampleProbeGgxCone(pIdx, atlasCols, reflDir, n, effRoughGlobal) * w;
                bentSum += rcLoadBentNormal(rcProbeSh, pIdx) * w;
                domDirSum += rcEvalSh9DominantDir(rcProbeSh, pIdx) * w;
                wSum += w;
            }
        }

        float3 irrOverPi = float3(0.0);
        if (wSum > 1.0e-4)
        {
            irrOverPi = irrSum / wSum;
            if (probeSpecBlend > 0.001)
                probeRoughSpecRad = specConeSum / wSum;
            probeAo = saturate(length(bentSum / wSum) * 1.15);
            float dLen2 = dot(domDirSum, domDirSum);
            probeDomDir = dLen2 > 1.0e-8 ? (domDirSum * rsqrt(dLen2)) : float3(0.0);
        }
        else if (bestProbe != RC_INVALID_PROBE)
        {
            irrOverPi = rcEvalSh9Irradiance(rcProbeSh, bestProbe, n);
            if (probeSpecBlend > 0.001)
                probeRoughSpecRad = sampleProbeGgxCone(bestProbe, atlasCols, reflDir, n, effRoughGlobal);
            probeAo = saturate(length(rcLoadBentNormal(rcProbeSh, bestProbe)) * 1.15);
            probeDomDir = rcEvalSh9DominantDir(rcProbeSh, bestProbe);
        }

        float3 clampedIrr = clampFirefly(irrOverPi, maxRad);
        indirectDiffuse = diffBrdfWeight * clampedIrr;
        // Checkerboard 1/2 sub-pixel Spatial Hash Cache deposit (alternating every frame):
        // populates 100% of visible cells with high sample weight so multi-bounce GI converges
        // rapidly within 4-8 frames at half the atomic contention of per-pixel deposits.
        if (useCache && any(diffBrdfWeight > float3(1.0e-3)) && (((tid.x ^ tid.y) & 1u) == (frameIdx & 1u)))
        {
            hashDeposit(p, n, camOrg, baseCell, clampedIrr);
        }
    }

    // 1b. Real-time Hardware RayQuery backlit subsurface transmission (matches A4 gi_trace 1-to-1).
    if (sss > 0.001 && kD > 1.0e-3 && giW > 1.0e-3 && volDensity <= 0.0)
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
                                    indirectDiffuse += (kD * albedo / PI) * sss * sssTrans * exitLit * exitCos * liRad;
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    // 2. Short-range micro-crevice GTAO + Jimenez multi-bounce AO (sub-tile detail; Screen Probes
    //    already resolve macro geometric occlusion via HWRT rays).
    float effAoStrength = aoStrength * (1.0 - 0.55 * saturate(sss));
    float microAo = (useAo && effAoStrength > 1.0e-3 && giW > 1.0e-3 && volDensity <= 0.0 && transmission < 0.5)
        ? evalMicroGtao(tid.xy, w, h, p, n, depth, camOrg, tanHalf, aspect, aoRadius, effAoStrength, frameIdx)
        : 1.0;
    float combinedAo = microAo;
    if (combinedAo < 0.999)
        indirectDiffuse *= gtaoMultiBounce(combinedAo, albedo);
    float specBentAo = min(microAo, lerp(1.0, probeAo, 0.45));

    float3 finalInd = prevI.rgb + giW * indirectDiffuse;
    texIndirectOut[tid.xy] = float4(finalInd, 0.0);
    rcStylizeGuideOut[tid.xy] = float4(probeDomDir, probeAo);

    // 3. Sharp Specular & 8-Bounce Glass Refraction + Continuous Dispersion (HWRT Hit Lighting).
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
            // Exclude direct emissive hits on bounce 0 for glossy surfaces where resolve_direct already
            // integrates area-light specular; keep emissive hits for mirror-smooth surfaces & multi-bounce.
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

    // 3b. Probe Rough Specular GGX Cone (zero extra HWRT rays for medium-rough surfaces).
    if (probeSpecBlend > 0.001 && giW > 1.0e-3)
    {
        float3 coneRad = clampFirefly(max(probeRoughSpecRad, float3(0.0)), specMaxRad);
        float eO = multiscatter ? ggxAlbedo(woN, baseAlpha) : 1.0;
        float3 fMetalCone = schlick(albedo, woN) * (multiscatter ? (eO + albedo * (1.0 - eO)) : 1.0);
        float3 fDielCone = float3(fresnelDielectric(woN, ior) * eO);
        float3 fCone = lerp(fDielCone, fMetalCone, metallic) * (1.0 - coatAtten);
        float specAo = specBentAo < 0.999
            ? lerp(1.0, saturate(pow(woN + specBentAo, exp2(-16.0 * effRoughGlobal - 1.0)) - 1.0 + specBentAo), clamp(aoStrength * 0.65, 0.0, 1.0))
            : 1.0;
        addedSpec += fCone * coneRad * specAo * probeSpecBlend;
    }

    if (transmission > 0.001 && metallic < 0.999)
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
    if (any(finalSpecAdd > float3(0.0)) || prevS.a != 0.0)
        texSpecOut[tid.xy] = float4(prevS.rgb + finalSpecAdd, 0.0);

    if (params[47u] == 0u)
    {
        beautyOut[3u * pixel] += giW * indirectDiffuse.x + finalSpecAdd.x;
        beautyOut[3u * pixel + 1u] += giW * indirectDiffuse.y + finalSpecAdd.y;
        beautyOut[3u * pixel + 2u] += giW * indirectDiffuse.z + finalSpecAdd.z;
        if (params[12u] != 0u)
        {
            uint lo = LIGHTING_STRIDE * pixel;
            lightingOut[lo + 3u] = finalInd.x;
            lightingOut[lo + 4u] = finalInd.y;
            lightingOut[lo + 5u] = finalInd.z;
            lightingOut[lo + 6u] += finalSpecAdd.x;
            lightingOut[lo + 7u] += finalSpecAdd.y;
            lightingOut[lo + 8u] += finalSpecAdd.z;
        }
    }
}
