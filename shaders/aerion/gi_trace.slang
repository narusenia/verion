// Aerion A4 Lumen-like Hybrid Dynamic GI & Reflections pass.
// Combines:
//   1. Fast Screen-Space Depth Trace (near-field color bleeding & SSR from previous stabilized frame)
//   2. Hardware RayQuery Fallback (off-screen, behind-geometry, and mirror/glossy reflections)
//   3. World-Space Spatial Hash Grid Radiance Cache (UV-free multi-bounce GI, live dynamic updates)
// Outputs directly into Aerion's 2D RGBA16Float `texIndirectOut` and `texSpecOut`, feeding A3's
// SVGF Temporal + Edge-Avoiding A-Trous + Joint-Bilateral Upsampler + Verion `stylize.slang`.

#include "../include/tex_heap.slang"

static const float PI = 3.14159265358979323846;
static const uint ALBEDO_WORDS = 1024u + 256u + 4608u;
static const uint LIGHTING_STRIDE = 65u;
static const uint HASH_CAPACITY = 262144u; // 2^18 cells (~4 MB keys, ~16 MB accum/radiance)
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
StructuredBuffer<float> albedoDepth;
// Params layout (56 words):
//  0..51: identical to resolve_direct.slang (0 w, 1 h, 2 tanHalf, 3 hasPrev, 4 frameIndex,
//         5 lightCount, 6 emitterCount, 7 envW, 8 envH, 9 hasTranslucent, 10 multiscatter,
//         11 transparentBg, 12 writeLighting, 13 prevTan, 14..16 sky, 17..18 shift, 19..20 prevShift,
//         21..32 camC2W 3x4, 33..44 curW2C 3x4 [world->cur cam for screen-space trace!],
//         45 areaSamples, 46 envScale, 47 skipBeautyUpdate, 48 vbufW, 49 vbufH, 50..51 jitter)
// 52: giFlags (bit 0 = screen-space trace, bit 1 = specular reflections, bit 2 = hash cache)
// 53: baseCellSize [f32]
// 54: maxRadiance [f32]
// 55: hasPrevScreen (1 = prevDirect/Indirect/Spec/Emissive valid for screen-space trace)
StructuredBuffer<uint> params;

Texture2D<float4> curGuide;     // (normal.xyz, depth)
Texture2D<uint2> curIds;        // (objectId, materialId)
Texture2D<float4> prevDirect;   // previous stabilized direct diffuse
Texture2D<float4> prevIndirect; // previous stabilized indirect diffuse
Texture2D<float4> prevSpec;     // previous stabilized specular
Texture2D<float4> prevEmissive; // previous emissive

RWStructuredBuffer<uint> hashKeys;
RWStructuredBuffer<uint> hashAccum;
StructuredBuffer<float> hashRadiance;

RWTexture2D<float4> texIndirectOut; // overwrites indirectDiffuse with Hybrid GI
RWTexture2D<float4> texSpecOut;     // adds glossy reflections to direct specular
RWStructuredBuffer<float> beautyOut;
RWStructuredBuffer<float> lightingOut;

float pf(uint i) { return asfloat(params[i]); }
float lum(float3 c) { return dot(c, float3(0.2126, 0.7152, 0.0722)); }
float3 vertexPos(uint v) { return float3(positions[3u * v], positions[3u * v + 1u], positions[3u * v + 2u]); }
float3 vertexNormal(uint v) { return float3(vnormals[3u * v], vnormals[3u * v + 1u], vnormals[3u * v + 2u]); }

uint pcgHash(uint v)
{
    uint state = v * 747796405u + 2891336453u;
    uint word = ((state >> ((state >> 28u) + 4u)) ^ state) * 277803737u;
    return (word >> 22u) ^ word;
}

float hash01(uint seed)
{
    return float(pcgHash(seed) >> 8u) * (1.0 / 16777216.0);
}

uint recvMask(uint inst) { return lights[params[5u] * 16u + ALBEDO_WORDS + 2u * inst]; }

float iesFactor(uint po, float3 d)
{
    uint n = lights[po];
    if (n == 0u)
        return 1.0;
    float x = clamp(acos(clamp(-d.y, -1.0, 1.0)) / PI, 0.0, 1.0) * float(n - 1u);
    uint i = min(uint(x), n - 2u);
    float t = x - float(i);
    return lerp(asfloat(lights[po + 1u + i]), asfloat(lights[po + 2u + i]), t);
}

float3 envRadiance(float3 d)
{
    uint w = params[7u];
    uint h = params[8u];
    float u = atan2(d.x, -d.z) * (0.5 / PI) + 0.5;
    float v = acos(clamp(d.y, -1.0, 1.0)) / PI;
    uint i = min(uint(u * float(w)), w - 1u);
    uint j = min(uint(v * float(h)), h - 1u);
    uint o = 3u * (j * w + i);
    return float3(envPixels[o], envPixels[o + 1u], envPixels[o + 2u]);
}

uint sampleAlias(StructuredBuffer<float> table, uint base, uint n, float u)
{
    float x = u * float(n);
    uint i = min(uint(x), n - 1u);
    float f = x - float(i);
    return f < table[base + 2u * i] ? i : asuint(table[base + 2u * i + 1u]);
}

float3 transformPoint(uint base, float3 p)
{
    float3 r;
    for (uint row = 0u; row < 3u; row++)
    {
        uint o = base + 4u * row;
        r[row] = asfloat(instances[o]) * p.x
            + asfloat(instances[o + 1u]) * p.y
            + asfloat(instances[o + 2u]) * p.z
            + asfloat(instances[o + 3u]);
    }
    return r;
}

float3 transformNormal(uint base, float3 n)
{
    float3 r0 = float3(asfloat(instances[base]), asfloat(instances[base + 1u]), asfloat(instances[base + 2u]));
    float3 r1 = float3(asfloat(instances[base + 4u]), asfloat(instances[base + 5u]), asfloat(instances[base + 6u]));
    float3 r2 = float3(asfloat(instances[base + 8u]), asfloat(instances[base + 9u]), asfloat(instances[base + 10u]));
    float3 c0 = cross(r1, r2);
    float s = dot(r0, c0) < 0.0 ? -1.0 : 1.0;
    return s * float3(dot(c0, n), dot(cross(r2, r0), n), dot(cross(r0, r1), n));
}

void basis(float3 n, out float3 t, out float3 b)
{
    float s = n.z >= 0.0 ? 1.0 : -1.0;
    float a = -1.0 / (s + n.z);
    float k = n.x * n.y * a;
    t = float3(1.0 + s * n.x * n.x * a, s * k, -s * n.x);
    b = float3(k, s + n.y * n.y * a, -n.y);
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

float3 sampleGgxReflection(float3 wo, float3 n, float alpha, float u1, float u2)
{
    float3 t, b;
    basis(n, t, b);
    float a2 = alpha * alpha;
    float cosTheta = sqrt(max((1.0 - u1) / max(1.0 + (a2 - 1.0) * u1, 1.0e-5), 0.0));
    float sinTheta = sqrt(max(1.0 - cosTheta * cosTheta, 0.0));
    float phi = 2.0 * PI * u2;
    float3 h = normalize(t * (sinTheta * cos(phi)) + b * (sinTheta * sin(phi)) + n * cosTheta);
    return normalize(reflect(-wo, h));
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

float3 pixelRayDir(float2 px, uint w, uint h, float t, float aspect, out float3 camDir)
{
    float u = (2.0 * px.x / float(w) - 1.0 + pf(17u)) * aspect * t;
    float v = (1.0 - 2.0 * px.y / float(h) + pf(18u)) * t;
    camDir = normalize(float3(u, v, -1.0));
    float3 worldDir;
    for (uint r = 0u; r < 3u; r++)
    {
        uint o = 21u + 4u * r;
        worldDir[r] = pf(o) * camDir.x + pf(o + 1u) * camDir.y + pf(o + 2u) * camDir.z;
    }
    return normalize(worldDir);
}

// World-space -> current camera screen pixel (xy) and linear forward depth (z > 0).
bool projectCurScreen(float3 pWorld, float w, float h, float aspect, float tanHalf, out float2 px, out float linZ)
{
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
    float u = pc.x / linZ;
    float v = pc.y / linZ;
    float ndcX = u / (aspect * tanHalf) - pf(17u);
    float ndcY = v / tanHalf - pf(18u);
    px = float2(0.5 * (ndcX + 1.0) * w, 0.5 * (1.0 - ndcY) * h);
    return px.x >= 0.0 && px.x < w && px.y >= 0.0 && px.y < h;
}

// Adaptive LOD world-space Spatial Hash Grid key & 32-bit signature.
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
    uint h1 = pcgHash(asuint(c.x) * 73856093u ^ asuint(c.y) * 19349663u ^ asuint(c.z) * 83492791u
        ^ (nq * 2654435761u) ^ (lod * 40503u));
    uint h2 = pcgHash(h1 ^ (asuint(c.x) * 2246822519u + asuint(c.y) * 3266489917u
        + asuint(c.z) * 668265263u + nq * 374761393u + lod * 97u));
    sig = max(h2, 1u);
    return h1 & HASH_MASK;
}

float3 hashQuery(float3 pos, float3 n, float3 camOrg, float baseCell)
{
    uint sig;
    uint slot = hashCell(pos, n, camOrg, baseCell, sig);
    for (uint probe = 0u; probe < 4u; probe++)
    {
        uint idx = (slot + probe) & HASH_MASK;
        uint k = hashKeys[idx];
        if (k == sig)
        {
            uint b = idx * 4u;
            if (hashRadiance[b + 3u] > 0.05)
                return float3(hashRadiance[b], hashRadiance[b + 1u], hashRadiance[b + 2u]);
            return float3(0.0);
        }
        if (k == 0u)
            return float3(0.0);
    }
    return float3(0.0);
}

void hashDeposit(float3 pos, float3 n, float3 camOrg, float baseCell, float3 rad)
{
    if (any(isnan(rad)) || any(isinf(rad)))
        return;
    uint sig;
    uint slot = hashCell(pos, n, camOrg, baseCell, sig);
    for (uint probe = 0u; probe < 4u; probe++)
    {
        uint idx = (slot + probe) & HASH_MASK;
        uint prev = 0u;
        InterlockedCompareExchange(hashKeys[idx], 0u, sig, prev);
        if (prev == 0u || prev == sig)
        {
            uint b = idx * 4u;
            uint curCnt = hashAccum[b + 3u];
            if (curCnt < 32768u)
            {
                float3 clamped = clamp(rad, float3(0.0), float3(64.0));
                uint dummy;
                InterlockedAdd(hashAccum[b], uint(clamped.x * FIXED_SCALE + 0.5), dummy);
                InterlockedAdd(hashAccum[b + 1u], uint(clamped.y * FIXED_SCALE + 0.5), dummy);
                InterlockedAdd(hashAccum[b + 2u], uint(clamped.z * FIXED_SCALE + 0.5), dummy);
                InterlockedAdd(hashAccum[b + 3u], 1u, dummy);
            }
            return;
        }
    }
}

bool occludedShadow(float3 o, float3 d, float tmax)
{
    RayDesc ray;
    ray.Origin = o;
    ray.Direction = d;
    ray.TMin = 0.0;
    ray.TMax = tmax;
    RayQuery<RAY_FLAG_FORCE_OPAQUE | RAY_FLAG_ACCEPT_FIRST_HIT_AND_END_SEARCH> q;
    q.TraceRayInline(scene, 0, 0xFF, ray);
    while (q.Proceed()) { }
    return q.CommittedStatus() == COMMITTED_TRIANGLE_HIT;
}

// Fast 8-step screen-space depth trace against current internal G-Buffer, reading previous
// stabilized lighting at the hit pixel.
bool screenSpaceTrace(
    float3 origin,
    float3 dir,
    float w,
    float h,
    float aspect,
    float tanHalf,
    float baseCell,
    bool includeEmissiveAndSpec,
    float jitter,
    out float3 outRad)
{
    outRad = float3(0.0);
    float t = max(baseCell * 0.35, 0.02) * (0.5 + jitter);
    float stepMul = 1.55;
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
                float3 rad = prevDirect.Load(int3(ip, 0)).rgb + prevIndirect.Load(int3(ip, 0)).rgb;
                if (includeEmissiveAndSpec)
                    rad += prevSpec.Load(int3(ip, 0)).rgb + prevEmissive.Load(int3(ip, 0)).rgb;
                outRad = rad;
                return true;
            }
        }
        t *= stepMul;
    }
    return false;
}

// Evaluates secondary hit radiance via Hardware RayQuery + 1-sample direct lighting + multi-bounce
// Spatial Hash Grid Radiance Cache query.
float3 traceRtBounce(
    float3 origin,
    float3 dir,
    float3 camOrg,
    float baseCell,
    bool useHashCache,
    bool includeEmission,
    uint seed)
{
    RayDesc ray;
    ray.Origin = origin;
    ray.Direction = dir;
    ray.TMin = 0.0;
    ray.TMax = 1.0e30;
    RayQuery<RAY_FLAG_FORCE_OPAQUE> q;
    q.TraceRayInline(scene, 0, 0xFF, ray);
    while (q.Proceed()) { }

    if (q.CommittedStatus() != COMMITTED_TRIANGLE_HIT)
    {
        bool hasEnv = (params[7u] > 0u && params[8u] > 0u);
        return hasEnv ? envRadiance(dir) : float3(pf(14u), pf(15u), pf(16u));
    }

    uint instIdx = q.CommittedInstanceIndex();
    uint prim = q.CommittedPrimitiveIndex();
    float2 bary = q.CommittedTriangleBarycentrics();
    uint inst = instIdx * 16u;
    uint vo = instances[inst];
    uint tri = instances[inst + 1u] + 3u * prim;
    uint mi = instances[inst + 2u] * 24u;

    uint i0 = indices[tri] + vo;
    uint i1 = indices[tri + 1u] + vo;
    uint i2 = indices[tri + 2u] + vo;
    float3 p0 = transformPoint(inst + 4u, vertexPos(i0));
    float3 p1 = transformPoint(inst + 4u, vertexPos(i1));
    float3 p2 = transformPoint(inst + 4u, vertexPos(i2));
    float b1 = bary.x;
    float b2 = bary.y;
    float b0 = 1.0 - b1 - b2;
    float3 hitP = b0 * p0 + b1 * p1 + b2 * p2;

    float3 ng = normalize(cross(p1 - p0, p2 - p0));
    bool outside = dot(ng, dir) <= 0.0;
    float3 nOut = outside ? ng : -ng;
    float3 ns = ng;
    float3 nsObj = b0 * vertexNormal(i0) + b1 * vertexNormal(i1) + b2 * vertexNormal(i2);
    if (dot(nsObj, nsObj) > 1.0e-12)
    {
        ns = normalize(transformNormal(inst + 4u, nsObj));
        if (dot(ns, ng) < 0.0)
            ns = -ns;
    }
    float3 hitN = outside ? ns : -ns;

    float3 hitAlb = float3(materials[mi], materials[mi + 1u], materials[mi + 2u]);
    uint texBase = uint(materials[mi + 10u]);
    if (texBase > 0u)
    {
        float2 uv0 = float2(uvs[2u * i0], uvs[2u * i0 + 1u]);
        float2 uv1 = float2(uvs[2u * i1], uvs[2u * i1 + 1u]);
        float2 uv2 = float2(uvs[2u * i2], uvs[2u * i2 + 1u]);
        float2 uv = b0 * uv0 + b1 * uv1 + b2 * uv2;
        hitAlb *= texHeap.textures[NonUniformResourceIndex(texBase - 1u)]
            .SampleLevel(texHeap.linearSampler, uv, 2.0)
            .rgb;
    }
    float3 hitEm = float3(materials[mi + 3u], materials[mi + 4u], materials[mi + 5u]);
    float hitMetal = materials[mi + 6u];

    float3 directIrrOverPi = float3(0.0);
    float3 shOrg = hitP + nOut * 1.0e-4;
    uint mask = recvMask(instIdx);

    // 1. Delta lights at secondary hit.
    uint lightCount = params[5u];
    for (uint li = 0u; li < lightCount; li++)
    {
        uint o = li * 16u;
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
        if (c > 0.0 && !occludedShadow(shOrg, wi, dist * (1.0 - 1.0e-3)))
            directIrrOverPi += liRad * (c / PI);
    }

    // 2. 1-sample alias importance-sampled emissive area light at secondary hit.
    uint emitterCount = params[6u];
    if (emitterCount > 0u)
    {
        float ue = hash01(seed + 11u);
        float u1 = hash01(seed + 29u);
        float u2 = hash01(seed + 53u);
        uint lo = sampleAlias(emitCdf, 0u, emitterCount, ue);
        uint e = lo * 16u;
        if ((asuint(emitters[e + 14u]) & mask) != 0u)
        {
            float3 a = float3(emitters[e], emitters[e + 1u], emitters[e + 2u]);
            float3 b = float3(emitters[e + 3u], emitters[e + 4u], emitters[e + 5u]);
            float3 cTri = float3(emitters[e + 6u], emitters[e + 7u], emitters[e + 8u]);
            float3 le = float3(emitters[e + 9u], emitters[e + 10u], emitters[e + 11u]);
            float area = emitters[e + 12u];
            float selPdf = max(emitters[e + 13u], 1.0e-8);
            float3 en = normalize(cross(b - a, cTri - a));
            float su = sqrt(u1);
            float3 xl = a * (1.0 - su) + b * (su * (1.0 - u2)) + cTri * (su * u2);
            float3 toL = xl - hitP;
            float d2 = max(dot(toL, toL), 1.0e-5);
            float dist = sqrt(d2);
            float3 wi = toL / dist;
            float cosi = dot(hitN, wi);
            float cosl = abs(dot(en, wi));
            if (cosi > 0.0 && cosl > 1.0e-5 && !occludedShadow(shOrg, wi, dist * (1.0 - 1.0e-3)))
                directIrrOverPi += le * (area * cosl * cosi / (d2 * selPdf * PI));
        }
    }

    // 3. Multi-bounce indirect radiance arriving at secondary hit from Spatial Hash Grid Cache.
    float3 cachedIndirect = useHashCache ? hashQuery(hitP, hitN, camOrg, baseCell) : float3(0.0);

    // Outgoing diffuse radiance at q: albedo * (directIrr / PI + cachedIndirect).
    float3 diffuseOut = hitAlb * (1.0 - hitMetal) * (directIrrOverPi + cachedIndirect);
    return (includeEmission ? hitEm : float3(0.0)) + diffuseOut;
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
void gi_trace(uint3 tid : SV_DispatchThreadID)
{
    uint w = params[0u];
    uint h = params[1u];
    if (tid.x >= w || tid.y >= h)
        return;

    int2 ip = int2(tid.xy);
    uint2 hid = curIds.Load(int3(ip, 0));
    if (hid.x == 0u)
        return;

    uint pixel = tid.y * w + tid.x;
    float4 guide = curGuide.Load(int3(ip, 0));
    float3 n = guide.xyz;
    float depth = guide.w;
    if (depth <= 1.0e-5)
        return;

    uint vbufW = max(params[48u], 1u);
    uint vbufH = max(params[49u], 1u);
    float tanHalf = pf(2u);
    float aspect = float(vbufW) / float(vbufH);
    float2 jitter = float2(pf(50u), pf(51u));
    uint2 vbufCoord = (vbufW == w && vbufH == h)
        ? tid.xy
        : uint2(
            min(((tid.x * 2u + 1u) * vbufW) / (2u * w), vbufW - 1u),
            min(((tid.y * 2u + 1u) * vbufH) / (2u * h), vbufH - 1u));
    float2 pxRay = float2(float(vbufCoord.x) + 0.5 - jitter.x, float(vbufCoord.y) + 0.5 - jitter.y);
    float3 camOrg = float3(pf(24u), pf(28u), pf(32u));
    float3 camDir;
    float3 rayDir = pixelRayDir(pxRay, vbufW, vbufH, tanHalf, aspect, camDir);
    float rayT = depth / max(-camDir.z, 1.0e-4);
    float3 p = camOrg + rayDir * rayT;
    float3 wo = -rayDir;

    float3 albedo = float3(albedoDepth[4u * pixel], albedoDepth[4u * pixel + 1u], albedoDepth[4u * pixel + 2u]);
    uint matIdx = hid.y - 1u;
    uint mi = matIdx * 24u;
    float metallic = materials[mi + 6u];
    float rough = materials[mi + 7u];
    float transmission = materials[mi + 8u];
    float ior = materials[mi + 9u];
    float coat = materials[mi + 15u];

    uint giFlags = params[52u];
    bool useSS = ((giFlags & 1u) != 0u) && (params[55u] != 0u);
    bool useSpec = (giFlags & 2u) != 0u;
    bool useCache = (giFlags & 4u) != 0u;
    float baseCell = max(pf(53u), 0.02);
    float maxRad = pf(54u);

    uint seed = pixel * 747796405u ^ (params[4u] * 2654435761u) ^ 1337u;
    float3 giOrigin = p + n * max(baseCell * 0.05, 2.0e-3);

    // 1. Diffuse GI (1 cosine-weighted hemisphere ray -> Hybrid Screen-Space + Hardware RayQuery + Hash Cache).
    float u1 = hash01(seed + 1u);
    float u2 = hash01(seed + 7u);
    float3 wiDiff = cosineHemisphere(u1, u2, n);

    float3 incomingDiff = float3(0.0);
    bool ssHit = false;
    if (useSS)
    {
        ssHit = screenSpaceTrace(
            giOrigin, wiDiff, float(w), float(h), aspect, tanHalf, baseCell, false, hash01(seed + 3u), incomingDiff);
    }
    if (!ssHit)
    {
        incomingDiff = traceRtBounce(giOrigin, wiDiff, camOrg, baseCell, useCache, false, seed + 17u);
    }
    incomingDiff = clampFirefly(max(incomingDiff, float3(0.0)), maxRad);

    // Deposit this frame's incoming indirect hemisphere sample at (p, n) into the Spatial Hash Grid
    // so next frame's bounce rays hitting near p pick up multi-bounce radiance!
    if (useCache)
        hashDeposit(p, n, camOrg, baseCell, incomingDiff);

    float woN = max(dot(wo, n), 1.0e-4);
    float fSel = fresnelDielectric(woN, ior);
    float kD = (1.0 - metallic) * (1.0 - transmission) * (1.0 - fSel);
    float3 indirectDiffuse = kD * albedo * incomingDiff;
    texIndirectOut[tid.xy] = float4(indirectDiffuse, 0.0);

    // 2. Glossy / Metallic Specular Reflections (only traced on smooth/metallic/coated surfaces).
    float3 addedSpec = float3(0.0);
    if (useSpec && (rough < 0.45 || metallic > 0.25 || coat > 0.1))
    {
        float alpha = max(rough * rough, 1.0e-3);
        float3 wiSpec = sampleGgxReflection(wo, n, alpha, hash01(seed + 41u), hash01(seed + 73u));
        if (dot(wiSpec, n) > 0.0)
        {
            float3 specRad = float3(0.0);
            bool ssrHit = false;
            if (useSS)
            {
                ssrHit = screenSpaceTrace(
                    giOrigin, wiSpec, float(w), float(h), aspect, tanHalf, baseCell, true, hash01(seed + 59u), specRad);
            }
            if (!ssrHit)
            {
                specRad = traceRtBounce(giOrigin, wiSpec, camOrg, baseCell, useCache, true, seed + 89u);
            }
            specRad = clampFirefly(max(specRad, float3(0.0)), maxRad);
            float3 f0 = lerp(float3(fSel), albedo, metallic);
            float3 F = schlick(f0, woN);
            addedSpec = F * specRad * (1.0 - rough * 0.45);
            float4 prevS = texSpecOut[tid.xy];
            texSpecOut[tid.xy] = float4(prevS.rgb + addedSpec, prevS.a);
        }
    }

    // When neither SVGF nor upscaling will compose `beautyOut`/`lightingOut`, update them directly.
    if (params[47u] == 0u)
    {
        beautyOut[3u * pixel] += indirectDiffuse.x + addedSpec.x;
        beautyOut[3u * pixel + 1u] += indirectDiffuse.y + addedSpec.y;
        beautyOut[3u * pixel + 2u] += indirectDiffuse.z + addedSpec.z;
        if (params[12u] != 0u)
        {
            uint lo = LIGHTING_STRIDE * pixel;
            lightingOut[lo + 3u] = indirectDiffuse.x;
            lightingOut[lo + 4u] = indirectDiffuse.y;
            lightingOut[lo + 5u] = indirectDiffuse.z;
            lightingOut[lo + 6u] += addedSpec.x;
            lightingOut[lo + 7u] += addedSpec.y;
            lightingOut[lo + 8u] += addedSpec.z;
        }
    }
}
