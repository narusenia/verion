// Aerion A4 Lumen-like Hybrid Dynamic GI & Reflections pass.
// Combines:
//   1. Fast Screen-Space Depth Trace (near-field color bleeding & SSR from previous stabilized frame)
//   2. Hardware RayQuery Fallback (off-screen, behind-geometry, and mirror/glossy reflections)
//   3. World-Space Spatial Hash Grid Radiance Cache (UV-free multi-bounce GI, live dynamic updates)
// Outputs directly into Aerion's 2D RGBA16Float `texIndirectOut` and `texSpecOut`, feeding A3's
// SVGF Temporal + Edge-Avoiding A-Trous + Joint-Bilateral Upsampler + Verion `stylize.slang`.

#include "../include/tex_heap.slang"
#include "../include/terminator.slang"

static const float PI = 3.14159265358979323846;
static const uint GGX_ALBEDO_N = 32u;
static const uint ALBEDO_WORDS = 1024u + 256u + 4608u;
static const uint LIGHTING_STRIDE = 89u;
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
// Params layout (60 words):
//  0..51: identical to resolve_direct.slang (0 w, 1 h, 2 tanHalf, 3 hasPrev, 4 frameIndex,
//         5 lightCount, 6 emitterCount, 7 envW, 8 envH, 9 hasTranslucent, 10 multiscatter,
//         11 transparentBg, 12 writeLighting, 13 prevTan, 14..16 sky, 17..18 shift, 19..20 prevShift,
//         21..32 camC2W 3x4, 33..44 curW2C 3x4 [world->cur cam for screen-space trace!],
//         45 areaSamples, 46 envScale, 47 skipBeautyUpdate, 48 vbufW, 49 vbufH, 50..51 jitter)
// 52: giFlags (bit 0 = screen-space trace, bit 1 = specular reflections, bit 2 = hash cache, bit 3 = GTAO)
// 53: baseCellSize [f32]
// 54: maxRadiance [f32]
// 55: hasPrevScreen (1 = prevDirect/Indirect/Spec/Emissive valid for screen-space trace)
// 56: aoRadius [f32] (meters)
// 57: aoStrength [f32]
// 58..59: pad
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
StructuredBuffer<float> curMotion;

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

float albedoAt(uint i) { return asfloat(lights[params[5u] * 20u + i]); }
uint recvMask(uint inst) { return lights[params[5u] * 20u + ALBEDO_WORDS + 2u * inst]; }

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

float ignNoise(float2 p)
{
    return frac(52.9829189 * frac(dot(p, float2(0.06711056, 0.00583715))));
}

float2 stBlueNoise2(uint2 px, uint frame, uint dim)
{
    float f = float(frame & 63u);
    float2 fp = float2(px) + float2(f * 5.588238, f * 1.618034);
    float b0 = ignNoise(fp + float2(float(dim) * 17.0, float(dim) * 31.0));
    float b1 = ignNoise(fp + float2(float(dim) * 43.0 + 11.0, float(dim) * 23.0 + 7.0));
    float n = float((frame + dim * 13u) & 4095u);
    return float2(frac(b0 + n * 0.7548776662), frac(b1 + n * 0.5698402910));
}

// IES profile at word offset `po` of `lights`: nine frame floats (rows x, y, z of the light's
// world frame), then 361 horizontal rows of 181 vertical samples at one degree. `d` points from
// the light. Matches `shaders/include/pt_core.slang`.
float iesFactor(uint po, float3 d)
{
    float3 l = float3(
        dot(d, float3(asfloat(lights[po]), asfloat(lights[po + 1u]), asfloat(lights[po + 2u]))),
        dot(d, float3(asfloat(lights[po + 3u]), asfloat(lights[po + 4u]), asfloat(lights[po + 5u]))),
        dot(d, float3(asfloat(lights[po + 6u]), asfloat(lights[po + 7u]), asfloat(lights[po + 8u]))));
    float th = degrees(acos(clamp(-l.z, -1.0, 1.0)));
    float ph = (abs(l.x) + abs(l.y) > 1.0e-7) ? degrees(atan2(l.y, l.x)) : 0.0;
    if (ph < 0.0)
        ph += 360.0;
    uint i = min(uint(th), 179u);
    uint j = min(uint(ph), 359u);
    float ft = th - float(i);
    float fp = ph - float(j);
    uint t = po + 9u;
    float a0 = lerp(asfloat(lights[t + j * 181u + i]), asfloat(lights[t + j * 181u + i + 1u]), ft);
    float a1 = lerp(asfloat(lights[t + (j + 1u) * 181u + i]), asfloat(lights[t + (j + 1u) * 181u + i + 1u]), ft);
    return lerp(a0, a1, fp);
}

float3 envTexel(uint i, uint j)
{
    uint o = 3u * (j * params[7u] + i);
    return float3(envPixels[o], envPixels[o + 1u], envPixels[o + 2u]);
}

float3 envRadiance(float3 d)
{
    uint w = params[7u];
    uint h = params[8u];
    float u = atan2(d.x, -d.z) * (0.5 / PI) + 0.5;
    float v = acos(clamp(d.y, -1.0, 1.0)) / PI;
    float fx = u * float(w) - 0.5;
    float fy = clamp(v * float(h) - 0.5, 0.0, float(h - 1u));
    int i0 = int(floor(fx));
    uint x0 = uint(((i0 % int(w)) + int(w)) % int(w));
    uint x1 = (x0 + 1u) % w;
    uint y0 = min(uint(floor(fy)), h - 1u);
    uint y1 = min(y0 + 1u, h - 1u);
    float tx = frac(fx);
    float ty = fy - float(y0);
    float3 c0 = lerp(envTexel(x0, y0), envTexel(x1, y0), tx);
    float3 c1 = lerp(envTexel(x0, y1), envTexel(x1, y1), tx);
    return lerp(c0, c1, ty);
}

uint sampleAlias(StructuredBuffer<float> table, uint base, uint n, float u)
{
    float x = u * float(n);
    uint i = min(uint(x), n - 1u);
    float f = x - float(i);
    return f < table[base + 2u * i] ? i : asuint(table[base + 2u * i + 1u]);
}

struct InstXform
{
    float4 r0;
    float4 r1;
    float4 r2;
};

struct NormalXform
{
    float3 c0;
    float3 c1;
    float3 c2;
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

NormalXform makeNormalXform(InstXform xf)
{
    float3 c0 = cross(xf.r1.xyz, xf.r2.xyz);
    float s = dot(xf.r0.xyz, c0) < 0.0 ? -1.0 : 1.0;
    NormalXform nx;
    nx.c0 = s * c0;
    nx.c1 = s * cross(xf.r2.xyz, xf.r0.xyz);
    nx.c2 = s * cross(xf.r0.xyz, xf.r1.xyz);
    return nx;
}

float3 xformNormal(NormalXform nx, float3 n)
{
    return float3(dot(nx.c0, n), dot(nx.c1, n), dot(nx.c2, n));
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

// Heitz (2018) Visible-Normal Distribution (VNDF) sampling in world space for low-variance reflections.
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

// World-space -> current camera screen pixel (xy) and linear forward depth (z > 0).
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

float hashCellSize(float3 pos, float3 camOrg, float baseCell)
{
    float dist = length(pos - camOrg);
    float lodF = floor(log2(max(dist / max(baseCell * 16.0, 0.5), 1.0)));
    uint lod = uint(clamp(lodF, 0.0, 6.0));
    return max(baseCell * exp2(float(lod)), 1.0e-3);
}

bool hashQuery(float3 pos, float3 n, float3 camOrg, float baseCell, float2 jitter2, out float3 outRad)
{
    // Stochastic tangent-plane jitter removes voxel faceting cleanly through SVGF at zero extra cost.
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
            uint bOff = idx * 4u;
            if (hashRadiance[bOff + 3u] > 0.05)
            {
                outRad = float3(hashRadiance[bOff], hashRadiance[bOff + 1u], hashRadiance[bOff + 2u]);
                return true;
            }
            outRad = float3(0.0);
            return false;
        }
        if (k == 0u)
        {
            outRad = float3(0.0);
            return false;
        }
    }
    outRad = float3(0.0);
    return false;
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

float opacityAtGi(uint instIdx, uint prim, float2 bary)
{
    uint inst = instIdx * 16u;
    uint mi = instances[inst + 2u] * 56u;
    float op = materials[mi + 22u];
    uint tex = uint(materials[mi + 23u]);
    if (tex > 0u && op > 0.0)
    {
        uint tri = instances[inst + 1u] + 3u * prim;
        uint vo = instances[inst];
        uint i0 = indices[tri] + vo;
        uint i1 = indices[tri + 1u] + vo;
        uint i2 = indices[tri + 2u] + vo;
        float2 uv0 = float2(uvs[8u * i0], uvs[8u * i0 + 1u]);
        float2 uv1 = float2(uvs[8u * i1], uvs[8u * i1 + 1u]);
        float2 uv2 = float2(uvs[8u * i2], uvs[8u * i2 + 1u]);
        float2 uv = uv0 + bary.x * (uv1 - uv0) + bary.y * (uv2 - uv0);
        op *= texHeap.textures[NonUniformResourceIndex(tex - 1u)]
            .SampleLevel(texHeap.linearSampler, uv, 1.0)
            .x;
    }
    return clamp(op, 0.0, 1.0);
}

float shadowTransmittanceGi(float3 o, float3 d, float tmax)
{
    if (params[9u] == 0u)
    {
        // Fast loop-free single-shot opaque shadow ray to keep RT register occupancy high.
        RayDesc ray;
        ray.Origin = o;
        ray.Direction = d;
        ray.TMin = 0.0;
        ray.TMax = tmax;
        RayQuery<RAY_FLAG_FORCE_OPAQUE | RAY_FLAG_ACCEPT_FIRST_HIT_AND_END_SEARCH> q;
        q.TraceRayInline(scene, 0, 0x10, ray);
        while (q.Proceed()) { }
        return q.CommittedStatus() == COMMITTED_TRIANGLE_HIT ? 0.0 : 1.0;
    }
    float trans = 1.0;
    for (uint layer = 0u; layer < 6u; layer++)
    {
        RayDesc ray;
        ray.Origin = o;
        ray.Direction = d;
        ray.TMin = 0.0;
        ray.TMax = tmax;
        RayQuery<RAY_FLAG_FORCE_OPAQUE | RAY_FLAG_ACCEPT_FIRST_HIT_AND_END_SEARCH> q;
        q.TraceRayInline(scene, 0, 0x10, ray);
        while (q.Proceed()) { }
        if (q.CommittedStatus() != COMMITTED_TRIANGLE_HIT)
            return trans;
        float op = opacityAtGi(q.CommittedInstanceIndex(), q.CommittedPrimitiveIndex(), q.CommittedTriangleBarycentrics());
        trans *= (1.0 - op);
        if (trans < 0.01)
            return 0.0;
        float adv = q.CommittedRayT() + 1.0e-4;
        o += d * adv;
        tmax -= adv;
        if (tmax <= 0.0)
            return trans;
    }
    return 0.0;
}

// Fast 8-step screen-space depth trace with 2-step binary midpoint refinement and motion-vector
// reprojection for previous-frame indirect/specular history.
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
                // 2-step binary midpoint refinement for accurate surface hit location.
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
                // `prevDirect` and `prevEmissive` are current-frame lighting at `bestIp`;
                // `prevIndirect` and `prevSpec` are previous-frame history, so reproject by motion.
                uint hitPx = uint(bestIp.y) * uint(iw) + uint(bestIp.x);
                float2 mv = (params[3u] != 0u)
                    ? float2(curMotion[2u * hitPx], curMotion[2u * hitPx + 1u])
                    : float2(0.0);
                int2 prevIp = int2(
                    clamp(int(round(float(bestIp.x) + mv.x)), 0, iw - 1),
                    clamp(int(round(float(bestIp.y) + mv.y)), 0, ih - 1));
                float3 rad = prevDirect.Load(int3(bestIp, 0)).rgb + prevIndirect.Load(int3(prevIp, 0)).rgb;
                if (includeEmissiveAndSpec)
                    rad += prevSpec.Load(int3(prevIp, 0)).rgb + prevEmissive.Load(int3(bestIp, 0)).rgb;
                outRad = rad;
                return true;
            }
        }
        tPrev = t;
        t *= stepMul;
    }
    return false;
}

// Shades an opaque RT hit via delta lights + 1-sample alias emissive area light +
// caller-supplied multi-bounce indirect radiance.
float3 shadeOpaqueHitIndirect(
    uint instIdx,
    float3 hitP,
    float3 nOut,
    float3 hitN,
    float3 hitAlb,
    float3 hitEm,
    float hitMetal,
    float3 cachedIndirect,
    bool includeEmission,
    uint seed)
{
    float3 directIrrOverPi = float3(0.0);
    float3 shOrg = hitP + nOut * 1.0e-4;
    uint mask = recvMask(instIdx);

    // 1. Delta lights at secondary hit.
    uint lightCount = params[5u];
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
            float tr = shadowTransmittanceGi(shOrg, wi, dist * (1.0 - 1.0e-3));
            if (tr > 0.0)
                directIrrOverPi += liRad * (c * tr / PI);
        }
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
            if (cosi > 0.0 && cosl > 1.0e-5)
            {
                float tr = shadowTransmittanceGi(shOrg, wi, dist * (1.0 - 1.0e-3));
                if (tr > 0.0)
                    directIrrOverPi += le * (area * cosl * cosi * tr / (d2 * selPdf * PI));
            }
        }
    }

    // Outgoing diffuse radiance at q: albedo * (directIrr / PI + cachedIndirect).
    float3 diffuseOut = hitAlb * (1.0 - hitMetal) * (directIrrOverPi + cachedIndirect);
    return (includeEmission ? hitEm : float3(0.0)) + diffuseOut;
}

float3 shadeOpaqueHit(
    uint instIdx,
    float3 hitP,
    float3 nOut,
    float3 hitN,
    float3 hitAlb,
    float3 hitEm,
    float hitMetal,
    float3 camOrg,
    float baseCell,
    bool useHashCache,
    bool includeEmission,
    uint seed)
{
    float3 cachedIndirect = float3(0.0);
    bool cacheHit = false;
    if (useHashCache)
    {
        float2 hj = float2(hash01(seed + 131u), hash01(seed + 173u));
        cacheHit = hashQuery(hitP, hitN, camOrg, baseCell, hj, cachedIndirect);
    }
    // Cold-cache outdoor sky bounce: when no area emitters exist and the hash cache has not
    // yet converged for this cell, trace 1 cosine-hemisphere sky visibility ray so frame-1
    // secondary bounces still receive physical HDRI sky lighting without double-counting later.
    if (!cacheHit && params[6u] == 0u)
    {
        bool hasEnv = (params[7u] > 0u && params[8u] > 0u);
        float3 skyCol = float3(pf(14u), pf(15u), pf(16u));
        if (hasEnv || any(skyCol > float3(0.0)))
        {
            float3 wiSky = cosineHemisphere(hash01(seed + 197u), hash01(seed + 223u), hitN);
            float trSky = shadowTransmittanceGi(hitP + nOut * 1.0e-3, wiSky, 1.0e30);
            if (trSky > 0.0)
                cachedIndirect = (hasEnv ? envRadiance(wiSky) : skyCol) * trSky;
        }
    }
    return shadeOpaqueHitIndirect(
        instIdx, hitP, nOut, hitN, hitAlb, hitEm, hitMetal,
        cachedIndirect, includeEmission, seed);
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
    bool hasTranslucent = (params[9u] != 0u);
    uint instIdx = 0u;
    uint prim = 0u;
    float2 bary = float2(0.0);
    bool hit = false;
    if (!hasTranslucent)
    {
        RayDesc ray;
        ray.Origin = origin;
        ray.Direction = dir;
        ray.TMin = 0.0;
        ray.TMax = 1.0e30;
        RayQuery<RAY_FLAG_FORCE_OPAQUE> q;
        q.TraceRayInline(scene, 0, 0x06, ray);
        while (q.Proceed()) { }
        if (q.CommittedStatus() == COMMITTED_TRIANGLE_HIT)
        {
            instIdx = q.CommittedInstanceIndex();
            prim = q.CommittedPrimitiveIndex();
            bary = q.CommittedTriangleBarycentrics();
            hit = true;
        }
    }
    else
    {
        float3 curO = origin;
        for (uint skip = 0u; skip < 6u; skip++)
        {
            RayDesc ray;
            ray.Origin = curO;
            ray.Direction = dir;
            ray.TMin = 0.0;
            ray.TMax = 1.0e30;
            RayQuery<RAY_FLAG_FORCE_OPAQUE> q;
            q.TraceRayInline(scene, 0, 0x06, ray);
            while (q.Proceed()) { }
            if (q.CommittedStatus() != COMMITTED_TRIANGLE_HIT)
                break;
            instIdx = q.CommittedInstanceIndex();
            prim = q.CommittedPrimitiveIndex();
            bary = q.CommittedTriangleBarycentrics();
            float op = opacityAtGi(instIdx, prim, bary);
            if (op < 0.05 || (op < 0.99 && hash01(seed + 311u + skip * 37u) > op))
            {
                curO += dir * (q.CommittedRayT() + 1.0e-3);
                continue;
            }
            hit = true;
            break;
        }
    }

    if (!hit)
    {
        bool hasEnv = (params[7u] > 0u && params[8u] > 0u);
        return hasEnv ? envRadiance(dir) : float3(pf(14u), pf(15u), pf(16u));
    }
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
    float3 ns = ng;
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
        ns = normalize(b0 * wn0 + b1 * wn1 + b2 * wn2);
        if (dot(ns, ng) < 0.0)
            ns = -ns;
        // Rays from this hit leave from the smooth surface the vertex normals describe, not the flat facet.
        hitP = shadingPointOffset(hitP, p0, p1, p2, wn0, wn1, wn2, b1, b2, nOut);
    }
    float3 hitN = outside ? ns : -ns;

    float3 hitAlb = float3(materials[mi], materials[mi + 1u], materials[mi + 2u]);
    float3 hitEm = float3(materials[mi + 3u], materials[mi + 4u], materials[mi + 5u]);
    float hitMetal = materials[mi + 6u];
    uint texBase = uint(materials[mi + 10u]);
    uint texMR = uint(materials[mi + 11u]);
    uint texEm = uint(materials[mi + 12u]);
    if (texBase > 0u || texMR > 0u || texEm > 0u)
    {
        float2 uv0 = float2(uvs[8u * i0], uvs[8u * i0 + 1u]);
        float2 uv1 = float2(uvs[8u * i1], uvs[8u * i1 + 1u]);
        float2 uv2 = float2(uvs[8u * i2], uvs[8u * i2 + 1u]);
        float2 uv = b0 * uv0 + b1 * uv1 + b2 * uv2;
        if (texBase > 0u)
        {
            hitAlb *= texHeap.textures[NonUniformResourceIndex(texBase - 1u)]
                .SampleLevel(texHeap.linearSampler, uv, 2.0)
                .rgb;
        }
        if (texMR > 0u)
        {
            hitMetal *= texHeap.textures[NonUniformResourceIndex(texMR - 1u)]
                .SampleLevel(texHeap.linearSampler, uv, 2.0)
                .z;
        }
        if (texEm > 0u)
        {
            hitEm *= texHeap.textures[NonUniformResourceIndex(texEm - 1u)]
                .SampleLevel(texHeap.linearSampler, uv, 2.0)
                .rgb;
        }
    }

    return shadeOpaqueHit(
        instIdx, hitP, nOut, hitN, hitAlb, hitEm, hitMetal,
        camOrg, baseCell, useHashCache, includeEmission, seed);
}

// Continuous visible-spectrum dispersion (660nm -> 440nm, Fraunhofer C/e/F Cauchy law), matching
// Verion PT (`shaders/include/pt_core.slang`) for physically consistent real-time prismatic glass.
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

// Multi-bounce dielectric refraction (with Snell's law, exact Fresnel internal reflection & TIR)
// and mirror chain tracer for glass transmission and glossy reflections.
float3 traceSpecularChain(
    float3 curOrg,
    float3 curDir,
    float3 thr,
    float3 camOrg,
    float baseCell,
    bool useHashCache,
    uint seed,
    float lambda = -1.0)
{
    bool hasEnv = (params[7u] > 0u && params[8u] > 0u);
    float3 sky = float3(pf(14u), pf(15u), pf(16u));

    bool hasTranslucent = (params[9u] != 0u);
    for (uint bounce = 0u; bounce < 8u; bounce++)
    {
        RayDesc ray;
        ray.Origin = curOrg;
        ray.Direction = curDir;
        ray.TMin = 0.0;
        ray.TMax = 1.0e30;
        RayQuery<RAY_FLAG_FORCE_OPAQUE> q;
        q.TraceRayInline(scene, 0, 0x0C, ray);
        while (q.Proceed()) { }

        if (q.CommittedStatus() != COMMITTED_TRIANGLE_HIT)
            return thr * (hasEnv ? envRadiance(curDir) : sky);

        uint instIdx = q.CommittedInstanceIndex();
        uint prim = q.CommittedPrimitiveIndex();
        float2 bary = q.CommittedTriangleBarycentrics();
        if (hasTranslucent)
        {
            float op = opacityAtGi(instIdx, prim, bary);
            if (op < 0.05 || (op < 0.99 && hash01(seed + 401u + bounce * 53u) > op))
            {
                curOrg += curDir * (q.CommittedRayT() + 1.0e-3);
                continue;
            }
        }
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
        bool outside = dot(ng, curDir) <= 0.0;
        float3 ngFace = outside ? ng : -ng;
        float3 ns = ng;
        float3 vn0 = vertexNormal(i0);
        float3 vn1 = vertexNormal(i1);
        float3 vn2 = vertexNormal(i2);
        float3 nsObj = b0 * vn0 + b1 * vn1 + b2 * vn2;
        float3 wn0 = float3(0.0);
        float3 wn1 = float3(0.0);
        float3 wn2 = float3(0.0);
        bool hasSmooth = dot(nsObj, nsObj) > 1.0e-12;
        if (hasSmooth)
        {
            NormalXform nxf = makeNormalXform(xf);
            wn0 = xformNormal(nxf, vn0);
            wn1 = xformNormal(nxf, vn1);
            wn2 = xformNormal(nxf, vn2);
            ns = normalize(b0 * wn0 + b1 * wn1 + b2 * wn2);
            if (dot(ns, ng) < 0.0)
                ns = -ns;
        }
        float3 nFace = outside ? ns : -ns;

        float3 hitAlb = float3(materials[mi], materials[mi + 1u], materials[mi + 2u]);
        float3 hitEm = float3(materials[mi + 3u], materials[mi + 4u], materials[mi + 5u]);
        float hitMetal = materials[mi + 6u];
        float hitRough = materials[mi + 7u];
        uint texBase = uint(materials[mi + 10u]);
        uint texMR = uint(materials[mi + 11u]);
        uint texEm = uint(materials[mi + 12u]);
        if (texBase > 0u || texMR > 0u || texEm > 0u)
        {
            float2 uv0 = float2(uvs[8u * i0], uvs[8u * i0 + 1u]);
            float2 uv1 = float2(uvs[8u * i1], uvs[8u * i1 + 1u]);
            float2 uv2 = float2(uvs[8u * i2], uvs[8u * i2 + 1u]);
            float2 uv = b0 * uv0 + b1 * uv1 + b2 * uv2;
            if (texBase > 0u)
            {
                hitAlb *= texHeap.textures[NonUniformResourceIndex(texBase - 1u)]
                    .SampleLevel(texHeap.linearSampler, uv, 2.0)
                    .rgb;
            }
            if (texMR > 0u)
            {
                float2 hRM = texHeap.textures[NonUniformResourceIndex(texMR - 1u)]
                    .SampleLevel(texHeap.linearSampler, uv, 2.0)
                    .yz;
                hitRough *= hRM.x;
                hitMetal *= hRM.y;
            }
            if (texEm > 0u)
            {
                hitEm *= texHeap.textures[NonUniformResourceIndex(texEm - 1u)]
                    .SampleLevel(texHeap.linearSampler, uv, 2.0)
                    .rgb;
            }
        }
        float hitTrans = materials[mi + 8u];
        float hitIor = max(materials[mi + 9u], 1.001);
        float hitDisp = materials[mi + 21u];
        if (lambda >= 0.0 && hitDisp > 1.0e-4)
            hitIor = dispersiveIor(hitIor, hitDisp, lambda);
        uint bSeed = seed + bounce * 97u;

        // 1. Transmissive dielectric interface (glass entry / exit / TIR).
        if (hitTrans > 0.01 && hash01(bSeed + 19u) < hitTrans * (1.0 - hitMetal))
        {
            float eta = outside ? hitIor : (1.0 / hitIor);
            float3 woHit = -curDir;
            float hitAlpha = max(hitRough * hitRough, 1.0e-3);
            float3 hHit = hitRough > 0.02
                ? sampleVndfWorld(woHit, nFace, hitAlpha, hash01(bSeed + 31u), hash01(bSeed + 47u))
                : nFace;
            if (dot(woHit, hHit) <= 0.0)
                hHit = nFace;
            float cI = max(dot(woHit, hHit), 1.0e-4);
            float fHit = fresnelDielectric(cI, eta);
            float rHit = 1.0 / eta;
            float kHit = 1.0 - rHit * rHit * (1.0 - cI * cI);

            if (kHit <= 0.0 || hash01(bSeed + 67u) < fHit)
            {
                float3 refl = normalize(reflect(curDir, hHit));
                if (dot(refl, ngFace) <= 0.0)
                    refl = normalize(reflect(curDir, ngFace));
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

        // 2. Smooth metallic mirror reflection seen through glass or another mirror.
        if (hitMetal > 0.7 && hitRough < 0.35 && bounce < 7u)
        {
            float3 woHit = -curDir;
            float hitAlpha = max(hitRough * hitRough, 1.0e-3);
            float3 hHit = hitRough > 0.02
                ? sampleVndfWorld(woHit, nFace, hitAlpha, hash01(bSeed + 31u), hash01(bSeed + 47u))
                : nFace;
            float3 refl = normalize(reflect(curDir, hHit));
            if (dot(refl, ngFace) <= 0.0)
                refl = normalize(reflect(curDir, ngFace));
            float wiN = max(dot(refl, nFace), 1.0e-4);
            float gTerm = hitRough > 0.02 ? G1(wiN, hitAlpha) : 1.0;
            float3 msF = (params[10u] != 0u && hitRough > 0.02)
                ? (1.0 + hitAlb * (1.0 / max(ggxAlbedo(max(dot(woHit, nFace), 1.0e-4), hitAlpha), 0.05) - 1.0))
                : float3(1.0);
            thr *= schlick(hitAlb, max(dot(woHit, hHit), 0.0)) * gTerm * msF;
            curDir = refl;
            curOrg = hitP + ngFace * 1.0e-3;
            continue;
        }

        // 3. Opaque diffuse / emissive surface: shade with direct + multi-bounce hash cache.
        // Its rays leave from the smooth surface the vertex normals describe (glass above keeps the flat point).
        if (hasSmooth)
            hitP = shadingPointOffset(hitP, p0, p1, p2, wn0, wn1, wn2, b1, b2, ngFace);
        // Surfaces occluded by glass/mirrors never get primary-camera hash deposits, so fill
        // cache misses (and refresh 25% of hits) via 1 cheap cosine-hemisphere GI bounce.
        float3 cachedIndirect = float3(0.0);
        float2 hj = float2(hash01(bSeed + 61u), hash01(bSeed + 67u));
        bool cacheHit = useHashCache && hashQuery(hitP, nFace, camOrg, baseCell, hj, cachedIndirect);
        if (!cacheHit || (useHashCache && hash01(bSeed + 71u) < 0.25))
        {
            float3 wiBg = cosineHemisphere(hash01(bSeed + 79u), hash01(bSeed + 83u), nFace);
            float3 bgInc = traceRtBounce(
                hitP + ngFace * 1.0e-3, wiBg, camOrg, baseCell, useHashCache, false, bSeed + 89u);
            float maxRad = pf(54u);
            if (maxRad > 0.0)
            {
                float l = lum(bgInc);
                if (l > maxRad)
                    bgInc *= (maxRad / l);
            }
            bgInc = max(bgInc, float3(0.0));
            if (useHashCache)
                hashDeposit(hitP, nFace, camOrg, baseCell, bgInc);
            if (!cacheHit)
                cachedIndirect = bgInc;
        }
        return thr * shadeOpaqueHitIndirect(
            instIdx, hitP, ngFace, nFace, hitAlb, hitEm, hitMetal,
            cachedIndirect, true, bSeed + 13u);
    }

    return float3(0.0);
}

float3 clampFirefly(float3 c, float maxRad)
{
    if (maxRad <= 0.0)
        return c;
    float l = lum(c);
    return l > maxRad ? c * (maxRad / l) : c;
}

// Jimenez 2016 multi-bounce albedo-aware AO approximation so bright snow/plaster crevices stay luminous.
float3 gtaoMultiBounce(float ao, float3 albedo)
{
    float3 a = 2.0404 * albedo - float3(0.3324);
    float3 b = -4.7951 * albedo + float3(0.6417);
    float3 c = 2.7552 * albedo + float3(0.6903);
    return max(float3(ao), ((ao * a + b) * ao + c) * ao);
}

// Fast short-range Horizon-Based GTAO using tiled L1 `curGuide` depth & world normal (< 0.2 ms @ 1080p).
// Temporally rotated slices converge via SVGF into smooth micro-crevice & contact shadows.
float evalGtao(
    uint2 tid,
    float3 p,
    float3 n,
    float depth,
    uint w,
    uint h,
    float aspect,
    float tanHalf,
    float3 camOrg,
    float aoRadius,
    float aoStrength,
    uint seed)
{
    if (aoStrength <= 1.0e-4 || aoRadius <= 1.0e-4)
        return 1.0;
    float pxRadius = clamp(aoRadius * float(h) / max(2.0 * tanHalf * depth, 1.0e-4), 1.5, 28.0);
    if (pxRadius < 1.5)
        return 1.0;

    float invR2 = 1.0 / (aoRadius * aoRadius);
    float2 aoBn = stBlueNoise2(tid, params[4u], 5u);
    float rot = aoBn.x;
    float stepJit = 0.65 + 0.35 * aoBn.y;
    float occSum = 0.0;

    // Precompute linear per-pixel unnormalized world ray basis:
    // `camOrg + qZ * (rayBase + px * rayStepX + py * rayStepY)` equals `camOrg + qRayD * (qZ / -qCamD.z)`
    // identically with zero per-tap `normalize()` or matrix multiplies.
    bool isOrtho = (params[58u] & 1u) != 0u;
    float3 camR = float3(pf(21u), pf(25u), pf(29u));
    float3 camU = float3(pf(22u), pf(26u), pf(30u));
    float3 camF = float3(pf(23u), pf(27u), pf(31u));
    float sx = (2.0 * aspect * tanHalf) / float(w);
    float sy = (-2.0 * tanHalf) / float(h);
    float3 rayStepX = camR * sx;
    float3 rayStepY = camU * sy;
    float3 rayBase = camR * ((-1.0 + pf(17u)) * aspect * tanHalf + 0.5 * sx)
        + camU * ((1.0 + pf(18u)) * tanHalf + 0.5 * sy)
        - (isOrtho ? float3(0.0) : camF);

    static const float STEP_FRACS[3] = { 0.22, 0.55, 1.0 };

    // 2 temporally rotated blue-noise slices (12 taps/px) converge cleanly via SVGF at half bandwidth.
    for (uint s = 0u; s < 2u; s++)
    {
        float phi = (float(s) + rot) * (PI * 0.5);
        float2 dir2 = float2(cos(phi), sin(phi));
        float maxOccPos = 0.0;
        float maxOccNeg = 0.0;

        for (uint k = 0u; k < 3u; k++)
        {
            float rPx = max(pxRadius * STEP_FRACS[k] * stepJit, 1.0);
            // Positive direction along slice
            int2 spP = int2(round(float2(tid) + dir2 * rPx));
            if (spP.x >= 0 && spP.x < int(w) && spP.y >= 0 && spP.y < int(h))
            {
                float qZ = curGuide.Load(int3(spP, 0)).w;
                if (qZ > 1.0e-5)
                {
                    float3 qP = isOrtho
                        ? (camOrg + (rayBase + float(spP.x) * rayStepX + float(spP.y) * rayStepY) - camF * qZ)
                        : (camOrg + qZ * (rayBase + float(spP.x) * rayStepX + float(spP.y) * rayStepY));
                    float3 d = qP - p;
                    float d2 = dot(d, d);
                    float falloff = saturate(1.0 - d2 * invR2);
                    if (falloff > 0.0 && d2 > 1.0e-8)
                    {
                        float sinH = dot(d, n) * rsqrt(d2);
                        maxOccPos = max(maxOccPos, saturate(sinH - 0.05) * falloff);
                    }
                }
            }
            // Negative direction along slice
            int2 spN = int2(round(float2(tid) - dir2 * rPx));
            if (spN.x >= 0 && spN.x < int(w) && spN.y >= 0 && spN.y < int(h))
            {
                float qZ = curGuide.Load(int3(spN, 0)).w;
                if (qZ > 1.0e-5)
                {
                    float3 qP = isOrtho
                        ? (camOrg + (rayBase + float(spN.x) * rayStepX + float(spN.y) * rayStepY) - camF * qZ)
                        : (camOrg + qZ * (rayBase + float(spN.x) * rayStepX + float(spN.y) * rayStepY));
                    float3 d = qP - p;
                    float d2 = dot(d, d);
                    float falloff = saturate(1.0 - d2 * invR2);
                    if (falloff > 0.0 && d2 > 1.0e-8)
                    {
                        float sinH = dot(d, n) * rsqrt(d2);
                        maxOccNeg = max(maxOccNeg, saturate(sinH - 0.05) * falloff);
                    }
                }
            }
        }
        occSum += maxOccPos + maxOccNeg;
    }

    float vis = saturate(1.0 - occSum * 0.38);
    return pow(vis, aoStrength);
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
    // Use exact FP32 depth from albedoDepth (RGBA16Float guide.w quantizes at ~0.004 at z=6,
    // which can cause glass refraction entry rays to self-intersect the front surface).
    float depth = albedoDepth[4u * pixel + 3u];
    if (depth <= 1.0e-5)
        return;

    uint vbufW = max(params[48u], 1u);
    uint vbufH = max(params[49u], 1u);
    float tanHalf = pf(2u);
    bool isOrtho = (params[58u] & 1u) != 0u;
    float pixelAspect = pf(59u) > 0.0 ? pf(59u) : 1.0;
    float aspect = (float(vbufW) / float(vbufH)) * pixelAspect;
    float2 jitter = float2(pf(50u), pf(51u));
    uint2 vbufCoord = (vbufW == w && vbufH == h)
        ? tid.xy
        : uint2(
            min(((tid.x * 2u + 1u) * vbufW) / (2u * w), vbufW - 1u),
            min(((tid.y * 2u + 1u) * vbufH) / (2u * h), vbufH - 1u));
    float2 pxRay = float2(float(vbufCoord.x) + 0.5 - jitter.x, float(vbufCoord.y) + 0.5 - jitter.y);
    float3 camOrg = float3(pf(24u), pf(28u), pf(32u));
    float3 rayOrg, camDir;
    float3 rayDir = pixelRay(pxRay, vbufW, vbufH, tanHalf, aspect, isOrtho, rayOrg, camDir);
    float rayT = depth / max(-camDir.z, 1.0e-4);
    float3 p = rayOrg + rayDir * rayT;
    float3 wo = -rayDir;
    float3 n = normalize(guide.xyz);
    if (dot(wo, n) < 0.0)
        n = -n;

    float3 albedo = float3(albedoDepth[4u * pixel], albedoDepth[4u * pixel + 1u], albedoDepth[4u * pixel + 2u]);
    uint matIdx = hid.y - 1u;
    uint mi = matIdx * 56u;
    float4 prevS = texSpecOut[tid.xy];
    float metallic = materials[mi + 6u];
    float rough = materials[mi + 7u];
    if (prevS.a >= 0.0)
    {
        uint code = uint(round(prevS.a));
        float sr = float(code & 63u) * (1.0 / 63.0);
        rough = sr * sr;
        metallic = float((code >> 6u) & 31u) * (1.0 / 31.0);
    }
    float transmission = materials[mi + 8u];
    float ior = max(materials[mi + 9u], 1.001);
    float dispersion = materials[mi + 21u];
    float coat = materials[mi + 15u];
    float coatRough = materials[mi + 16u];
    float volDensity = materials[mi + 31u];
    float4 prevI = texIndirectOut[tid.xy];
    float giW = prevI.w;

    uint giFlags = params[52u];
    bool useSS = ((giFlags & 1u) != 0u) && (params[55u] != 0u);
    bool useSpec = (giFlags & 2u) != 0u;
    bool useCache = (giFlags & 4u) != 0u;
    bool useAo = (giFlags & 8u) != 0u;
    float baseCell = max(pf(53u), 0.02);
    float maxRad = pf(54u);
    float aoRadius = max(pf(56u), 0.05);
    float aoStrength = clamp(pf(57u), 0.0, 2.0);
    bool multiscatter = (params[10u] != 0u);

    uint frameIdx = params[4u];
    uint seed = pixel * 747796405u ^ (frameIdx * 2654435761u) ^ 1337u;
    float3 giOrigin = p + n * max(baseCell * 0.05, 2.0e-3);

    float woN = max(dot(wo, n), 1.0e-4);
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
    bool willTraceSpec = useSpec && (rough < 0.45 || metallic > 0.25 || coat > 0.1 || transmission > 0.01);
    float kD = (1.0 - metallic) * (1.0 - transmission) * (1.0 - fSelEval) * (1.0 - coatAtten);
    // Rough matte dielectrics do not trace a separate specular GI ray; fold their diffuse-like
    // dielectric Fresnel bounce into the single hemisphere sample so rough walls conserve energy.
    float3 diffBrdfWeight = kD * albedo;
    if (!willTraceSpec && transmission < 0.01)
        diffBrdfWeight += float3((1.0 - metallic) * fSelEval * (1.0 - coatAtten));

    // 1. Diffuse GI (1 cosine-weighted hemisphere ray -> Hybrid Screen-Space + Hardware RayQuery + Hash Cache).
    // Skip on pure specular/glass/volume-water pixels where diffuse GI is already composited or zero.
    float3 indirectDiffuse = float3(0.0);
    if (any(diffBrdfWeight > float3(1.0e-3)) && giW > 1.0e-3 && volDensity <= 0.0)
    {
        float2 bnDiff = stBlueNoise2(tid.xy, frameIdx, 0u);
        float3 wiDiff = cosineHemisphere(bnDiff.x, bnDiff.y, n);

        float3 incomingDiff = float3(0.0);
        bool ssHit = false;
        if (useSS)
        {
            float2 bnSs = stBlueNoise2(tid.xy, frameIdx, 1u);
            ssHit = screenSpaceTrace(
                giOrigin, wiDiff, float(w), float(h), aspect, tanHalf, baseCell, false, bnSs.x, incomingDiff);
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

        indirectDiffuse = diffBrdfWeight * incomingDiff;
    }
    float sssMat = materials[mi + 24u];
    // Real-time Hardware RayQuery backlit subsurface transmission (flows through SVGF for smooth glow).
    if (sssMat > 0.001 && kD > 1.0e-3 && giW > 1.0e-3 && volDensity <= 0.0)
    {
        float3 sssRad = float3(materials[mi + 25u], materials[mi + 26u], materials[mi + 27u]);
        float3 aSss = clamp(albedo, float3(0.001), float3(0.999));
        float3 sssAlpha = 1.0 - exp(aSss * (-5.09406 + aSss * (2.61188 - aSss * 4.31805)));
        float3 sssDiffLen = sssRad * rsqrt(max(float3(1.0) - sssAlpha, float3(0.015))) * 1.15;
        float sssDiffMax = max(sssDiffLen.x, max(sssDiffLen.y, sssDiffLen.z));
        if (sssDiffMax > 1.0e-4)
        {
            uint targetInst = hid.x - 1u;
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
                    if (kind == 2u)
                    {
                        float3 axis = float3(asfloat(lights[o + 8u]), asfloat(lights[o + 9u]), asfloat(lights[o + 10u]));
                        float att = saturate(dot(axis, -wi) * asfloat(lights[o + 11u]) + asfloat(lights[o + 12u]));
                        liRad *= att * att;
                    }
                }
                if (dot(n, wi) < 0.05)
                {
                    // Probe straight through the solid toward the light to measure ridge thickness.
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
                                float exitLit = shadowTransmittanceGi(pExit + nExit * 3.0e-3, wi, dist * (1.0 - 1.0e-3));
                                if (exitLit > 0.0)
                                {
                                    float3 sssTrans = exp(-thick / max(sssDiffLen, float3(1.0e-3)));
                                    float exitCos = 0.30 + 0.70 * saturate(dot(nExit, wi));
                                    indirectDiffuse += (kD * albedo / PI) * sssMat * sssTrans * exitLit * exitCos * liRad;
                                }
                            }
                        }
                    }
                }
            }
        }
    }
    float effAoStrength = aoStrength * (1.0 - 0.55 * clamp(sssMat, 0.0, 1.0));
    float gtao = (useAo && effAoStrength > 1.0e-3 && giW > 1.0e-3 && volDensity <= 0.0 && transmission < 0.5)
        ? evalGtao(tid.xy, p, n, depth, w, h, aspect, tanHalf, camOrg, aoRadius, effAoStrength, seed)
        : 1.0;
    if (gtao < 0.999)
    {
        indirectDiffuse *= gtaoMultiBounce(gtao, albedo);
    }
    float3 finalInd = prevI.rgb + giW * indirectDiffuse;
    texIndirectOut[tid.xy] = float4(finalInd, 0.0);

    // 2. Glossy / Metallic / Clearcoat / Glass Specular Reflections (Heitz VNDF + exact multiscatter).
    float3 addedSpec = float3(0.0);
    float effRough = (coat > 0.35) ? min(rough, coatRough) : rough;
    float alpha = max(effRough * effRough, 1.0e-3);
    float specMaxRad = maxRad > 0.0 ? maxRad * 4.0 : 0.0;
    if (willTraceSpec)
    {
        float2 bnSpec = stBlueNoise2(tid.xy, frameIdx, 2u);
        float3 hSpec = (effRough < 0.025)
            ? n
            : sampleVndfWorld(wo, n, alpha, bnSpec.x, bnSpec.y);
        float3 wiSpec = normalize(reflect(-wo, hSpec));
        float wiN = dot(wiSpec, n);
        if (wiN > 0.0)
        {
            float3 specRad = float3(0.0);
            bool ssrHit = false;
            if (useSS && transmission < 0.05)
            {
                float2 bnSsr = stBlueNoise2(tid.xy, frameIdx, 3u);
                ssrHit = screenSpaceTrace(
                    giOrigin, wiSpec, float(w), float(h), aspect, tanHalf, baseCell, true, bnSsr.x, specRad);
            }
            if (!ssrHit)
            {
                specRad = traceSpecularChain(
                    giOrigin, wiSpec, float3(1.0), camOrg, baseCell, useCache, seed + 89u);
            }
            specRad = clampFirefly(max(specRad, float3(0.0)), specMaxRad);
            float woh = max(dot(wo, hSpec), 1.0e-4);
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
            float3 baseWeight = lerp(fDiel, fCond, metallic) * gBase * (1.0 - coatAtten);
            float coatWeight = coat * fresnelDielectric(woh, 1.5) * gCoat;
            float3 F = baseWeight + float3(coatWeight);
            // Lagarde 2014 specular occlusion prevents bright specular leaking inside occluded crevices.
            float specAo = gtao < 0.999
                ? lerp(1.0, saturate(pow(woN + gtao, exp2(-16.0 * effRough - 1.0)) - 1.0 + gtao), clamp(aoStrength * 0.65, 0.0, 1.0))
                : 1.0;
            addedSpec += F * specRad * specAo;
        }
    }

    // 3. Physical Dielectric Glass Refraction / Transmission (multi-bounce Snell + TIR + Hash GI,
    //    with 3-band stratified continuous Cauchy spectral dispersion when `dispersion > 0`).
    if (transmission > 0.001 && metallic < 0.999)
    {
        float2 bnTr = stBlueNoise2(tid.xy, frameIdx, 4u);
        float3 hT = (rough > 0.02)
            ? sampleVndfWorld(wo, n, baseAlpha, bnTr.x, bnTr.y)
            : n;
        if (dot(wo, hT) <= 0.0)
            hT = n;
        float cI = max(dot(wo, hT), 1.0e-4);
        float3 transOrg = p - n * max(baseCell * 0.02, 2.0e-3);

        if (dispersion > 1.0e-4)
        {
            // 3 stratified spectral bands (Red-Orange, Yellow-Green-Cyan, Blue-Violet) jittered
            // temporally via golden ratio so frame 1 is noise-free and SVGF resolves a continuous rainbow.
            float jBand = frac(stBlueNoise2(tid.xy, frameIdx, 5u).x + float(frameIdx) * 0.61803398875);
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
                    float3 transRad = traceSpecularChain(
                        transOrg, wiTrans, transThr, camOrg, baseCell, useCache, seed + 193u + band * 71u, uLam);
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
                float3 transRad = traceSpecularChain(
                    transOrg, wiTrans, transThr, camOrg, baseCell, useCache, seed + 193u, -1.0);
                addedSpec += clampFirefly(max(transRad, float3(0.0)), specMaxRad);
            }
        }
    }

    float3 finalSpecAdd = giW * addedSpec;
    if (any(finalSpecAdd > float3(0.0)) || prevS.a != 0.0)
    {
        texSpecOut[tid.xy] = float4(prevS.rgb + finalSpecAdd, 0.0);
    }

    // When neither SVGF nor upscaling will compose `beautyOut`/`lightingOut`, update them directly.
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
