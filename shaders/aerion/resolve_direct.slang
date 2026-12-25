// Aerion A1 Compute Resolve + Hardware RayQuery Direct Lighting pass.
// Reads the Raster Visibility Buffer (`RG32Uint` instanceId/primId), reconstructs perspective-correct
// barycentrics and screen-space UV gradients (`SampleGrad`), writes Verion-compatible G-Buffer +
// `LightingAovs` buffers, and evaluates Hardware RayQuery direct shadows (Delta + Area + Env IBL).

#include "../include/ggx_albedo.slang"
#include "../include/sheen_albedo.slang"
#include "../include/dielectric_albedo.slang"
#include "../include/tex_heap.slang"
#include "../include/terminator.slang"

static const float PI = 3.14159265358979323846;
static const uint SHEEN_ALBEDO_BASE = GGX_ALBEDO_N * GGX_ALBEDO_N;
static const uint ALBEDO_WORDS = 1024u + 256u + 4608u;
static const uint LIGHTING_STRIDE = 89u;
static const uint SLOT_WORDS = 12u;
static const uint INVALID_VIS = 0xFFFFFFFFu;

[SpecializationConstant] const bool writeLightingCompiled = true;

Texture2D<uint2> vbuffer;
RaytracingAccelerationStructure scene;
StructuredBuffer<float> positions;
StructuredBuffer<float> prevPositions;
StructuredBuffer<uint> indices;
StructuredBuffer<uint> instances;
StructuredBuffer<float> prevInstances;
StructuredBuffer<float> materials;
StructuredBuffer<uint> lights;
StructuredBuffer<float> emitters;
StructuredBuffer<float> emitCdf;
StructuredBuffer<float> envPixels;
StructuredBuffer<float> uvs;
StructuredBuffer<float> vnormals;
StructuredBuffer<float> vfaceSdf;
// Params layout (52 words):
//  0 width, 1 height, 2 tan(fov/2) [f32], 3 has_prev, 4 frame_index,
//  5 light_count, 6 emitter_count, 7 env_width, 8 env_height, 9 has_translucent,
// 10 multiscatter, 11 transparent_background, 12 write_lighting, 13 prev_tan [f32],
// 14..16 sky rgb [f32], 17..18 shift xy [f32], 19..20 prev_shift xy [f32],
// 21..32 camera-to-world 3x4 [f32], 33..44 prev_world_to_camera 3x4 [f32],
// 45 area_light_samples, 46 env_diffuse_scale [f32], 47 skip_lighting (1 = G-Buffer only),
// 48 vbuf_width, 49 vbuf_height, 50 jitter_x [f32, native px], 51 jitter_y [f32, native px].
StructuredBuffer<uint> params;

RWStructuredBuffer<float> beautyOut;   // 3 floats/px (linear HDR RGB)
RWStructuredBuffer<float> lightingOut; // 65 floats/px (Verion LightingAovs layout)
RWStructuredBuffer<float> normalsOut;  // 3 floats/px (world shading normal)
RWStructuredBuffer<float> albedoDepth; // 4 floats/px (albedo rgb + forward depth)
RWStructuredBuffer<uint> objectIds;    // instance + 1, 0 on sky
RWStructuredBuffer<uint> materialIds;  // material + 1, 0 on sky
RWStructuredBuffer<float> coverage;    // 1 on hit, 0 on sky
RWStructuredBuffer<float> motionOut;   // 2 floats/px (prev_px - cur_px)
RWStructuredBuffer<float> uvSdfOut;    // 3 floats/px (u, v, face_sdf)
RWStructuredBuffer<float> tangentOut;  // 3 floats/px (world strand tangent +V)
RWTexture2D<float4> texDirectOut;      // (directDiffuse.rgb, visRatio)
RWTexture2D<float4> texIndirectOut;    // (indirectDiffuse.rgb, 0)
RWTexture2D<float4> texSpecOut;        // (specular.rgb, 0)
RWTexture2D<float4> texEmissiveOut;    // (emission.rgb, 0)
RWTexture2D<float4> texGuideOut;       // (normal.xyz, depth)
RWTexture2D<uint2> texIdsOut;          // (objectId, materialId)

float pf(uint i) { return asfloat(params[i]); }
float lum(float3 c) { return dot(c, float3(0.2126, 0.7152, 0.0722)); }

float3 vertexPos(uint v) { return float3(positions[3u * v], positions[3u * v + 1u], positions[3u * v + 2u]); }
float3 prevVertexPos(uint v) { return float3(prevPositions[3u * v], prevPositions[3u * v + 1u], prevPositions[3u * v + 2u]); }
float3 vertexNormal(uint v) { return float3(vnormals[3u * v], vnormals[3u * v + 1u], vnormals[3u * v + 2u]); }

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

float3 transformPoint(uint base, float3 p)
{
    return xformPoint(loadInstXform(base), p);
}

float3 prevTransformPoint(uint instIdx, float3 p)
{
    uint base = instIdx * 12u;
    float3 r;
    for (uint row = 0u; row < 3u; row++)
    {
        uint o = base + 4u * row;
        r[row] = prevInstances[o] * p.x
            + prevInstances[o + 1u] * p.y
            + prevInstances[o + 2u] * p.z
            + prevInstances[o + 3u];
    }
    return r;
}

float3 transformNormal(uint base, float3 n)
{
    return xformNormal(makeNormalXform(loadInstXform(base)), n);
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
    float2 prevPx = float2(0.5 * (ndcX + 1.0) * w, 0.5 * (1.0 - ndcY) * h);
    return prevPx - curPx;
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
    float2 prevPx = float2(0.5 * (ndcX + 1.0) * w, 0.5 * (1.0 - ndcY) * h);
    return prevPx - curPx;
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

float albedoAt(uint i) { return asfloat(lights[params[5u] * 20u + i]); }
uint recvMask(uint inst) { return lights[params[5u] * 20u + ALBEDO_WORDS + 2u * inst]; }

uint emitterLightGroup(float packed) { return uint(floor(max(packed, 0.0) * 0.5)) & 7u; }
float emitterSpreadCos(float packed) { return packed - float(emitterLightGroup(packed) * 2u); }

float areaSpreadFactor(float cosOut, float packed)
{
    float cosHalf = emitterSpreadCos(packed);
    if (cosHalf <= 0.0)
        return 1.0;
    if (cosOut <= cosHalf)
        return 0.0;
    float t = saturate((cosOut - cosHalf) / max(1.0 - cosHalf, 1.0e-4));
    float norm = 1.0 / max(1.0 - cosHalf * cosHalf, 1.0e-4);
    return t * norm;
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

// Packs perceptual (rough, metallic) into an exact fp16 integer in [0, 2047] for `gi_trace`
// when textured or promoted from a translucent layer; returns -1.0 when scalar material words suffice.
float packRoughMetal(float rough, float metallic, bool active)
{
    if (!active)
        return -1.0;
    uint qr = uint(clamp(sqrt(saturate(rough)) * 63.0 + 0.5, 0.0, 63.0));
    uint qm = uint(clamp(saturate(metallic) * 31.0 + 0.5, 0.0, 31.0));
    return float(qm * 64u + qr);
}

uint sampleAlias(StructuredBuffer<float> table, uint base, uint n, float u)
{
    float x = u * float(n);
    uint i = min(uint(x), n - 1u);
    float f = x - float(i);
    return f < table[base + 2u * i] ? i : asuint(table[base + 2u * i + 1u]);
}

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

float G1(float cosT, float alpha)
{
    float a2 = alpha * alpha;
    float c2 = cosT * cosT;
    return 2.0 * cosT / (cosT + sqrt(a2 + (1.0 - a2) * c2));
}

float G1Aniso(float3 v, float ax, float ay)
{
    float vz = max(abs(v.z), 1.0e-5);
    return 2.0 * vz / (vz + sqrt(ax * ax * v.x * v.x + ay * ay * v.y * v.y + vz * vz));
}

float D(float hz, float alpha)
{
    float a2 = alpha * alpha;
    float d = hz * hz * (a2 - 1.0) + 1.0;
    return a2 / (PI * d * d);
}

float DAniso(float3 h, float ax, float ay)
{
    float hx = h.x / ax;
    float hy = h.y / ay;
    float d = hx * hx + hy * hy + h.z * h.z;
    return 1.0 / (PI * ax * ay * d * d);
}

float3 schlick(float3 f0, float c)
{
    float m = 1.0 - c;
    float m2 = m * m;
    return f0 + (1.0 - f0) * (m2 * m2 * m);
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

float sheenAlbedo(float cosO, float r)
{
    float x = clamp(cosO, 0.0, 1.0) * float(SHEEN_ALBEDO_N - 1u);
    float y = clamp(r, 0.0, 1.0) * float(SHEEN_ALBEDO_N - 1u);
    uint ix = min(uint(x), SHEEN_ALBEDO_N - 2u);
    uint iy = min(uint(y), SHEEN_ALBEDO_N - 2u);
    float fx = x - float(ix);
    float fy = y - float(iy);
    uint o = SHEEN_ALBEDO_BASE + iy * SHEEN_ALBEDO_N + ix;
    float a = lerp(albedoAt(o), albedoAt(o + 1u), fx);
    float b = lerp(albedoAt(o + SHEEN_ALBEDO_N), albedoAt(o + SHEEN_ALBEDO_N + 1u), fx);
    return lerp(a, b, fy);
}

float sheenCore(float woz, float wiz, float hz, float alpha)
{
    float invA = 1.0 / alpha;
    float sin2 = max(1.0 - hz * hz, 1.0e-7);
    float d = (2.0 + invA) * pow(sin2, 0.5 * invA) / (2.0 * PI);
    float g = 1.0 / (4.0 * max(woz + wiz - woz * wiz, 1.0e-4));
    return d * g * wiz;
}

struct Surface
{
    float3 albedo;
    float metallic;
    float alpha;
    float alphaX;
    float alphaY;
    float transmission;
    float ior;
    float eta;
    float dispersion;
    float fSel;
    float coat;
    float coatAlpha;
    float coatP;
    float3 sheenColor;
    float sheenAlpha;
    float sheenP;
};

struct Lobes
{
    float3 diffuse;
    float3 specular;
};

float3 multiscatterFactor(Surface s, float cosO)
{
    if (params[10u] == 0u)
        return float3(1.0);
    float aEff = sqrt(0.5 * (s.alphaX * s.alphaX + s.alphaY * s.alphaY));
    float e = max(ggxAlbedo(cosO, aEff), 0.1);
    return 1.0 + s.albedo * ((1.0 - e) / e);
}

Lobes evalLobes(Surface s, float3 woL, float3 wiL)
{
    float3 hh = normalize(woL + wiL);
    float woh = max(dot(woL, hh), 0.0);
    float core = DAniso(hh, s.alphaX, s.alphaY) * G1Aniso(woL, s.alphaX, s.alphaY) * G1Aniso(wiL, s.alphaX, s.alphaY) / (4.0 * woL.z);
    float t = s.transmission;
    Lobes l;
    float3 dielSpec;
    if (t > 0.0 && s.dispersion > 1.0e-4)
    {
        float h = (s.ior - 1.0) * 0.025 * s.dispersion;
        float iorR = max(s.ior - h, 1.0);
        float iorG = max(s.ior, 1.0);
        float iorB = max(s.ior + h, 1.0);
        bool outSide = s.eta >= 1.0 || s.ior <= 1.0;
        float3 fT = float3(
            fresnelDielectric(woh, outSide ? iorR : 1.0 / iorR),
            fresnelDielectric(woh, outSide ? iorG : 1.0 / iorG),
            fresnelDielectric(woh, outSide ? iorB : 1.0 / iorB));
        float3 fO = float3(
            fresnelDielectric(woh, iorR),
            fresnelDielectric(woh, iorG),
            fresnelDielectric(woh, iorB));
        dielSpec = (1.0 - s.metallic) * (t * fT + (1.0 - t) * fO) * core;
    }
    else
    {
        dielSpec = float3((1.0 - s.metallic) * (t * fresnelDielectric(woh, s.eta) + (1.0 - t) * fresnelDielectric(woh, s.ior)) * core);
    }
    l.specular = s.metallic * schlick(s.albedo, woh) * multiscatterFactor(s, woL.z) * core + dielSpec;
    l.diffuse = (1.0 - s.metallic) * (1.0 - t) * (1.0 - s.fSel) * s.albedo * (wiL.z / PI);
    if (s.sheenP > 0.0)
    {
        l.specular = (1.0 - s.sheenP) * l.specular + s.sheenColor * sheenCore(woL.z, wiL.z, hh.z, s.sheenAlpha);
        l.diffuse *= 1.0 - s.sheenP;
    }
    if (s.coat > 0.0)
    {
        float coreC = D(hh.z, s.coatAlpha) * G1(woL.z, s.coatAlpha) * G1(wiL.z, s.coatAlpha) / (4.0 * woL.z);
        l.specular = (1.0 - s.coatP) * l.specular + s.coat * fresnelDielectric(woh, 1.5) * coreC;
        l.diffuse *= 1.0 - s.coatP;
    }
    return l;
}

float opacityAt(uint instIdx, uint prim, float2 bary)
{
    uint mi = instances[instIdx * 16u + 2u] * 44u;
    float op = materials[mi + 22u];
    uint tex = uint(materials[mi + 23u]);
    if (tex > 0u && op > 0.0)
    {
        uint tri = instances[instIdx * 16u + 1u] + 3u * prim;
        uint vo = instances[instIdx * 16u];
        uint i0 = indices[tri] + vo;
        uint i1 = indices[tri + 1u] + vo;
        uint i2 = indices[tri + 2u] + vo;
        float2 uv0 = float2(uvs[8u * i0], uvs[8u * i0 + 1u]);
        float2 uv1 = float2(uvs[8u * i1], uvs[8u * i1 + 1u]);
        float2 uv2 = float2(uvs[8u * i2], uvs[8u * i2 + 1u]);
        float2 uv = uv0 + bary.x * (uv1 - uv0) + bary.y * (uv2 - uv0);
        op *= texHeap.textures[NonUniformResourceIndex(tex - 1u)]
            .SampleLevel(texHeap.linearSampler, uv, 0.0)
            .x;
    }
    return op;
}

float shadowTransmittance(float3 o, float3 d, float tmax)
{
    if (params[9u] == 0u)
    {
        // Fast loop-free single-shot opaque shadow ray (keeps RT register pressure minimal).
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
    for (uint layer = 0u; layer < 8u; layer++)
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
        float op = opacityAt(q.CommittedInstanceIndex(), q.CommittedPrimitiveIndex(), q.CommittedTriangleBarycentrics());
        trans *= (1.0 - clamp(op, 0.0, 1.0));
        if (trans < 0.005)
            return 0.0;
        float adv = q.CommittedRayT() + 1.0e-4;
        o += d * adv;
        tmax -= adv;
        if (tmax <= 0.0)
            return trans;
    }
    return 0.0;
}

struct SlotAccum
{
    float3 u;
    float w;
    float wr;
    float3 s;
    float3 wdWi;
    float wdLit;
};

void accumSlot(inout SlotAccum slots[4], uint slot, float3 u, float3 s, float3 wi, float lit, float r)
{
    if (any(isnan(u)) || any(isinf(u)) || any(isnan(s)) || any(isinf(s)))
        return;
    uint idx = min(slot, 3u);
    float w = lum(u);
    float wd = w + lum(s);
    slots[idx].u += u;
    slots[idx].w += w;
    slots[idx].wr += w * r;
    slots[idx].s += s;
    slots[idx].wdWi += wd * wi;
    slots[idx].wdLit += wd * lit;
}

void writeLightingZero(uint pixel, float3 emission)
{
    uint lo = LIGHTING_STRIDE * pixel;
    for (uint i = 0u; i < 12u; i++)
        lightingOut[lo + i] = 0.0;
    lightingOut[lo + 12u] = emission.x;
    lightingOut[lo + 13u] = emission.y;
    lightingOut[lo + 14u] = emission.z;
    for (uint i = 15u; i < LIGHTING_STRIDE; i++)
        lightingOut[lo + i] = 0.0;
}

void writeLightingFull(
    uint pixel,
    float3 directDiffuse,
    float3 indirectDiffuse,
    float3 specular,
    float3 emission,
    float visLit,
    float visTotal,
    SlotAccum slots[4],
    uint slotMask,
    float3 lightGroups[8])
{
    uint lo = LIGHTING_STRIDE * pixel;
    lightingOut[lo] = directDiffuse.x;
    lightingOut[lo + 1u] = directDiffuse.y;
    lightingOut[lo + 2u] = directDiffuse.z;
    lightingOut[lo + 3u] = indirectDiffuse.x;
    lightingOut[lo + 4u] = indirectDiffuse.y;
    lightingOut[lo + 5u] = indirectDiffuse.z;
    lightingOut[lo + 6u] = specular.x;
    lightingOut[lo + 7u] = specular.y;
    lightingOut[lo + 8u] = specular.z;
    lightingOut[lo + 9u] = 0.0;
    lightingOut[lo + 10u] = 0.0;
    lightingOut[lo + 11u] = 0.0;
    lightingOut[lo + 12u] = emission.x;
    lightingOut[lo + 13u] = emission.y;
    lightingOut[lo + 14u] = emission.z;
    lightingOut[lo + 15u] = visLit;
    lightingOut[lo + 16u] = visTotal;
    for (uint slot = 0u; slot < 4u; slot++)
    {
        if ((slotMask & (1u << slot)) == 0u)
            continue;
        uint o = lo + 17u + SLOT_WORDS * slot;
        lightingOut[o] = slots[slot].u.x;
        lightingOut[o + 1u] = slots[slot].u.y;
        lightingOut[o + 2u] = slots[slot].u.z;
        lightingOut[o + 3u] = slots[slot].w;
        lightingOut[o + 4u] = slots[slot].wr;
        lightingOut[o + 5u] = slots[slot].s.x;
        lightingOut[o + 6u] = slots[slot].s.y;
        lightingOut[o + 7u] = slots[slot].s.z;
        lightingOut[o + 8u] = slots[slot].wdWi.x;
        lightingOut[o + 9u] = slots[slot].wdWi.y;
        lightingOut[o + 10u] = slots[slot].wdWi.z;
        lightingOut[o + 11u] = slots[slot].wdLit;
    }
    for (uint g = 0u; g < 8u; g++)
    {
        uint go = lo + 65u + g * 3u;
        lightingOut[go] = lightGroups[g].x;
        lightingOut[go + 1u] = lightGroups[g].y;
        lightingOut[go + 2u] = lightGroups[g].z;
    }
}

[shader("compute")]
[numthreads(8, 8, 1)]
void resolve_direct(uint3 tid : SV_DispatchThreadID)
{
    uint w = params[0u];
    uint h = params[1u];
    if (tid.x >= w || tid.y >= h)
        return;

    uint pixel = tid.y * w + tid.x;
    bool skipLighting = (params[47u] & 1u) != 0u;
    bool needExtra = (params[47u] & 2u) != 0u;
    bool writeLighting = writeLightingCompiled && !skipLighting && (params[12u] != 0u);
    uint vbufW = max(params[48u], 1u);
    uint vbufH = max(params[49u], 1u);
    float2 jitter = float2(pf(50u), pf(51u));

    float tanHalf = pf(2u);
    bool isOrtho = (params[58u] & 1u) != 0u;
    float pixelAspect = pf(59u) > 0.0 ? pf(59u) : 1.0;
    float aspect = (float(vbufW) / float(vbufH)) * pixelAspect;
    uint2 vbufCoord = (vbufW == w && vbufH == h)
        ? tid.xy
        : uint2(
            min(((tid.x * 2u + 1u) * vbufW) / (2u * w), vbufW - 1u),
            min(((tid.y * 2u + 1u) * vbufH) / (2u * h), vbufH - 1u));
    float2 pxNativeRay = float2(float(vbufCoord.x) + 0.5 - jitter.x, float(vbufCoord.y) + 0.5 - jitter.y);
    float2 pxUnjittered = float2(float(tid.x) + 0.5, float(tid.y) + 0.5);
    float3 org, camDir;
    float3 rayDir = pixelRay(pxNativeRay, vbufW, vbufH, tanHalf, aspect, isOrtho, org, camDir);
    bool hasPrev = (params[3u] != 0u);
    bool hasEnv = (params[7u] > 0u && params[8u] > 0u);
    float3 sky = float3(pf(14u), pf(15u), pf(16u));

    uint2 vis = vbuffer.Load(int3(vbufCoord, 0));

    // Sky / miss path.
    if (vis.x == INVALID_VIS)
    {
        float2 motion = hasPrev ? projectPrevDir(rayDir, float(w), float(h), aspect, pxUnjittered) : float2(0.0);
        if (!skipLighting)
        {
            float3 bg = float3(0.0);
            if (params[11u] == 0u)
                bg = hasEnv ? envRadiance(rayDir) : sky;
            beautyOut[3u * pixel] = bg.x;
            beautyOut[3u * pixel + 1u] = bg.y;
            beautyOut[3u * pixel + 2u] = bg.z;
            texDirectOut[tid.xy] = float4(0.0, 0.0, 0.0, 1.0);
            texIndirectOut[tid.xy] = float4(0.0, 0.0, 0.0, 0.0);
            texSpecOut[tid.xy] = float4(0.0, 0.0, 0.0, 0.0);
            texEmissiveOut[tid.xy] = float4(bg, 0.0);
            if (writeLightingCompiled && writeLighting)
                writeLightingZero(pixel, bg);
        }
        texGuideOut[tid.xy] = float4(0.0, 0.0, 0.0, 0.0);
        texIdsOut[tid.xy] = uint2(0u, 0u);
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
        motionOut[2u * pixel] = motion.x;
        motionOut[2u * pixel + 1u] = motion.y;
        if (needExtra)
        {
            uvSdfOut[3u * pixel] = 0.0;
            uvSdfOut[3u * pixel + 1u] = 0.0;
            uvSdfOut[3u * pixel + 2u] = -1.0;
            tangentOut[3u * pixel] = 0.0;
            tangentOut[3u * pixel + 1u] = 0.0;
            tangentOut[3u * pixel + 2u] = 0.0;
        }
        return;
    }

    // Reconstruct hit geometry from Visibility Buffer (instanceId, primId).
    uint instance = vis.x;
    uint prim = vis.y;
    uint inst = instance * 16u;
    if (((instances[inst + 3u] >> 24u) & 0x20u) != 0u)
    {
        beautyOut[3u * pixel] = 0.0;
        beautyOut[3u * pixel + 1u] = 0.0;
        beautyOut[3u * pixel + 2u] = 0.0;
        coverage[pixel] = 0.0;
        objectIds[pixel] = 0u;
        materialIds[pixel] = 0u;
        texDirectOut[tid.xy] = float4(0.0);
        texIndirectOut[tid.xy] = float4(0.0);
        texSpecOut[tid.xy] = float4(0.0, 0.0, 0.0, -1.0);
        texEmissiveOut[tid.xy] = float4(0.0);
        texGuideOut[tid.xy] = float4(0.0);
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

    float3 p = b0 * p0 + b1 * p1 + b2 * p2;
    float depth = max(hitT, 0.0) * (-camDir.z);

    uint texBase = uint(materials[mi + 10u]);
    uint texMR = uint(materials[mi + 11u]);
    uint texEm = uint(materials[mi + 12u]);
    uint texNm = uint(materials[mi + 13u]);
    uint texOpHead = uint(materials[mi + 23u]);
    uint texAnisoHead = uint(materials[mi + 34u]);
    uint texCoat = uint(materials[mi + 36u]);
    uint texCoatRough = uint(materials[mi + 37u]);
    uint texSheenCol = uint(materials[mi + 38u]);
    uint texSheenRough = uint(materials[mi + 39u]);
    uint texTrans = uint(materials[mi + 40u]);
    uint texSss = uint(materials[mi + 41u]);
    bool hasAnyTex = (texBase | texMR | texEm | texNm | texOpHead | texAnisoHead | texCoat | texCoatRough | texSheenCol | texSheenRough | texTrans | texSss) != 0u;
    bool needUv = hasAnyTex || needExtra || materials[mi + 32u] > 1.0e-4;

    float2 d1 = float2(0.0);
    float2 d2 = float2(0.0);
    float2 uv = float2(0.0);
    float2 dUVdx = float2(0.0);
    float2 dUVdy = float2(0.0);
    float maxGrad = 0.5;
    if (needUv)
    {
        float2 uv0 = float2(uvs[8u * i0], uvs[8u * i0 + 1u]);
        float2 uv1 = float2(uvs[8u * i1], uvs[8u * i1 + 1u]);
        float2 uv2 = float2(uvs[8u * i2], uvs[8u * i2 + 1u]);
        d1 = uv1 - uv0;
        d2 = uv2 - uv0;
        uv = uv0 + b1 * d1 + b2 * d2;
        if (hasAnyTex)
        {
            // Analytic screen-space UV partial derivatives from neighbor pixel rays for hardware SampleGrad.
            float3 orgX, orgY, camDirX, camDirY;
            float3 rayDirX = pixelRay(pxNativeRay + float2(1.0, 0.0), vbufW, vbufH, tanHalf, aspect, isOrtho, orgX, camDirX);
            float3 rayDirY = pixelRay(pxNativeRay + float2(0.0, 1.0), vbufW, vbufH, tanHalf, aspect, isOrtho, orgY, camDirY);
            float tX, tY;
            float2 baryX, baryY;
            bool okX = intersectTriPlane(orgX, rayDirX, p0, e1, e2, tX, baryX);
            bool okY = intersectTriPlane(orgY, rayDirY, p0, e1, e2, tY, baryY);
            dUVdx = okX ? ((uv0 + baryX.x * d1 + baryX.y * d2) - uv) : float2(0.0);
            dUVdy = okY ? ((uv0 + baryY.x * d1 + baryY.y * d2) - uv) : float2(0.0);
            // Clamp extreme grazing derivatives so mip selection stays sharp on silhouettes.
            float lx = length(dUVdx);
            if (lx > maxGrad) dUVdx *= (maxGrad / lx);
            float ly = length(dUVdy);
            if (ly > maxGrad) dUVdy *= (maxGrad / ly);
        }
    }

    // Geometric and shading normals (view-facing, matching Verion), transforming vertex normals once
    // for both smooth shading and the Hanika shadow terminator offset.
    float3 ng = normalize(cross(e1, e2));
    bool outside = dot(ng, rayDir) <= 0.0;
    float3 nOut = outside ? ng : -ng;
    float3 ns = ng;
    float3 vn0 = vertexNormal(i0);
    float3 vn1 = vertexNormal(i1);
    float3 vn2 = vertexNormal(i2);
    float3 nsObj = b0 * vn0 + b1 * vn1 + b2 * vn2;
    float3 wn0 = float3(0.0);
    float3 wn1 = float3(0.0);
    float3 wn2 = float3(0.0);
    bool hasSmoothNormals = dot(nsObj, nsObj) > 1.0e-12;
    if (hasSmoothNormals)
    {
        NormalXform nxf = makeNormalXform(xf);
        wn0 = xformNormal(nxf, vn0);
        wn1 = xformNormal(nxf, vn1);
        wn2 = xformNormal(nxf, vn2);
        ns = normalize(b0 * wn0 + b1 * wn1 + b2 * wn2);
        if (dot(ns, ng) < 0.0)
            ns = -ns;
    }
    float3 n = outside ? ns : -ns;
    float3 nPreBump = n;
    float3 gbufNormal = n;

    // Sample textures with hardware SampleGrad.
    uint matFlags = asuint(materials[mi + 35u]);
    float3 albedo = float3(materials[mi], materials[mi + 1u], materials[mi + 2u]);
    if ((matFlags & 1u) != 0u)
    {
        float3 vc0 = float3(uvs[8u * i0 + 4u], uvs[8u * i0 + 5u], uvs[8u * i0 + 6u]);
        float3 vc1 = float3(uvs[8u * i1 + 4u], uvs[8u * i1 + 5u], uvs[8u * i1 + 6u]);
        float3 vc2 = float3(uvs[8u * i2 + 4u], uvs[8u * i2 + 5u], uvs[8u * i2 + 6u]);
        albedo *= b0 * vc0 + b1 * vc1 + b2 * vc2;
    }
    float2 texRM = float2(1.0);
    float3 texEmission = float3(1.0);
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
        albedo *= texHeap.textures[NonUniformResourceIndex(texBase - 1u)]
            .SampleGrad(texHeap.linearSampler, baseUv, dUVdx, dUVdy)
            .rgb;
    }
    if (texMR > 0u)
    {
        texRM = texHeap.textures[NonUniformResourceIndex(texMR - 1u)]
            .SampleGrad(texHeap.linearSampler, uv, dUVdx, dUVdy)
            .yz;
    }
    if (texEm > 0u)
    {
        texEmission = texHeap.textures[NonUniformResourceIndex(texEm - 1u)]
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
            n = outside ? ns : -ns;
            gbufNormal = n;
        }
    }

    float sss = materials[mi + 24u];
    if (texSss > 0u && sss > 0.0)
    {
        sss = clamp(
            sss * texHeap.textures[NonUniformResourceIndex(texSss - 1u)]
                .SampleGrad(texHeap.linearSampler, uv, dUVdx, dUVdy)
                .x,
            0.0,
            1.0);
    }
    float3 sssDiffLen = float3(0.0);
    float sssDiffMax = 0.0;
    float3 nSss = n;
    float sssWrap = 0.0;
    float3 sssRadNorm = float3(1.0);
    if (sss > 0.001)
    {
        float3 sssRad = float3(materials[mi + 25u], materials[mi + 26u], materials[mi + 27u]);
        float3 aSss = clamp(albedo, float3(0.001), float3(0.999));
        // Chiang et al. 2016 single-scattering albedo and multi-scatter diffusion length (meters per channel).
        float3 sssAlpha = 1.0 - exp(aSss * (-5.09406 + aSss * (2.61188 - aSss * 4.31805)));
        sssDiffLen = sssRad * rsqrt(max(float3(1.0) - sssAlpha, float3(0.015))) * 1.15;
        sssDiffMax = max(sssDiffLen.x, max(sssDiffLen.y, sssDiffLen.z));
        float sssSoft = clamp(sss * (0.18 + sssDiffMax * 0.65), 0.0, 0.50);
        nSss = normalize(lerp(n, nPreBump, sssSoft));
        if (sssSoft > 0.01)
        {
            gbufNormal = normalize(lerp(n, nPreBump, sssSoft * 0.55));
        }
        sssWrap = clamp(sss * (0.22 + 0.55 * sssDiffMax), 0.0, 0.55);
        sssRadNorm = sssDiffMax > 1.0e-5 ? (sssDiffLen / sssDiffMax) : float3(1.0);
    }
    float3 volAbs = float3(materials[mi + 28u], materials[mi + 29u], materials[mi + 30u]);
    float volDensity = materials[mi + 31u];

    float primOp = materials[mi + 22u];
    uint texOp = uint(materials[mi + 23u]);
    if (texOp > 0u && primOp > 0.0)
    {
        primOp *= texHeap.textures[NonUniformResourceIndex(texOp - 1u)]
            .SampleGrad(texHeap.linearSampler, uv, dUVdx, dUVdy)
            .x;
    }
    primOp = clamp(primOp, 0.0, 1.0);

    float3 wo = -rayDir;
    float woN = dot(n, wo);
    if (woN < 0.05)
        n = normalize(n + wo * (0.05 - woN));

    // Motion vector (unjittered, matching gbuffer.slang).
    float2 motion = float2(0.0);
    if (hasPrev)
    {
        float3 pObjPrev = b0 * prevVertexPos(i0) + b1 * prevVertexPos(i1) + b2 * prevVertexPos(i2);
        float3 pWorldPrev = prevTransformPoint(instance, pObjPrev);
        motion = projectPrevPoint(pWorldPrev, float(w), float(h), aspect, pxUnjittered);
    }

    // Write Verion-compatible G-Buffer AOVs. When running at internal upscaling resolution
    // (`vbufW != w || vbufH != h`), native `resolve_gbuffer` writes full G-Buffer so internal
    // resolve only needs albedoDepth, motion, texGuide and texIds.
    bool fullGbuf = (vbufW == w && vbufH == h);
    albedoDepth[4u * pixel] = albedo.x;
    albedoDepth[4u * pixel + 1u] = albedo.y;
    albedoDepth[4u * pixel + 2u] = albedo.z;
    albedoDepth[4u * pixel + 3u] = depth;
    motionOut[2u * pixel] = motion.x;
    motionOut[2u * pixel + 1u] = motion.y;
    texGuideOut[tid.xy] = float4(gbufNormal, depth);
    texIdsOut[tid.xy] = uint2(instance + 1u, matIdx + 1u);
    if (fullGbuf)
    {
        normalsOut[3u * pixel] = gbufNormal.x;
        normalsOut[3u * pixel + 1u] = gbufNormal.y;
        normalsOut[3u * pixel + 2u] = gbufNormal.z;
        objectIds[pixel] = instance + 1u;
        materialIds[pixel] = matIdx + 1u;
        coverage[pixel] = 1.0;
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

    if (skipLighting)
        return;

    // Build Verion Surface parameters.
    float3 emission = float3(materials[mi + 3u], materials[mi + 4u], materials[mi + 5u]) * texEmission;
    float metallic = materials[mi + 6u] * texRM.y;
    float rough = materials[mi + 7u] * texRM.x;
    float transmission = materials[mi + 8u];
    if (texTrans > 0u && transmission > 0.0)
    {
        transmission = clamp(
            transmission * texHeap.textures[NonUniformResourceIndex(texTrans - 1u)]
                .SampleGrad(texHeap.linearSampler, uv, dUVdx, dUVdy)
                .x,
            0.0,
            1.0);
    }
    float ior = materials[mi + 9u];
    float alpha = max(rough * rough, 1.0e-3);
    float eta = outside ? ior : 1.0 / ior;

    float3 T, B;
    float aniso = clamp(materials[mi + 32u], 0.0, 1.0);
    float alphaX = alpha;
    float alphaY = alpha;
    if (aniso > 1.0e-4)
    {
        float detA = d1.x * d2.y - d2.x * d1.y;
        float3 tgA = abs(detA) > 1.0e-20 ? ((e1 * d2.y - e2 * d1.y) / detA) : float3(0.0);
        tgA = tgA - n * dot(n, tgA);
        if (dot(tgA, tgA) > 1.0e-12)
        {
            T = normalize(tgA);
            B = cross(n, T);
        }
        else
        {
            basis(n, T, B);
        }
        float anisoRot = materials[mi + 33u];
        float cs = cos(anisoRot);
        float sn = sin(anisoRot);
        float2 dir2 = float2(cs, sn);
        uint texAniso = uint(materials[mi + 34u]);
        if (texAniso > 0u)
        {
            float3 aTex = texHeap.textures[NonUniformResourceIndex(texAniso - 1u)]
                .SampleGrad(texHeap.linearSampler, uv, dUVdx, dUVdy)
                .rgb;
            float2 mapDir = aTex.xy * 2.0 - 1.0;
            float mLen = length(mapDir);
            if (mLen > 1.0e-4)
            {
                mapDir /= mLen;
                dir2 = float2(cs * mapDir.x - sn * mapDir.y, sn * mapDir.x + cs * mapDir.y);
            }
            aniso = clamp(aniso * aTex.z, 0.0, 1.0);
        }
        T = normalize(dir2.x * T + dir2.y * B);
        B = cross(n, T);
        alphaX = max(lerp(alpha, 1.0, aniso * aniso), 1.0e-3);
        alphaY = alpha;
    }
    else
    {
        basis(n, T, B);
    }
    float3 woL = float3(dot(wo, T), dot(wo, B), max(dot(wo, n), 1.0e-4));
    float fSel = fresnelDielectric(woL.z, ior);

    Surface surf;
    surf.albedo = albedo;
    surf.metallic = metallic;
    surf.alpha = alpha;
    surf.alphaX = alphaX;
    surf.alphaY = alphaY;
    surf.transmission = transmission;
    surf.ior = ior;
    surf.eta = eta;
    surf.dispersion = materials[mi + 21u];
    surf.fSel = fSel;
    float coatVal = materials[mi + 15u];
    if (texCoat > 0u && coatVal > 0.0)
    {
        coatVal = clamp(
            coatVal * texHeap.textures[NonUniformResourceIndex(texCoat - 1u)]
                .SampleGrad(texHeap.linearSampler, uv, dUVdx, dUVdy)
                .x,
            0.0,
            1.0);
    }
    float coatRoughVal = materials[mi + 16u];
    if (texCoatRough > 0u && coatRoughVal > 0.0)
    {
        coatRoughVal = clamp(
            coatRoughVal * texHeap.textures[NonUniformResourceIndex(texCoatRough - 1u)]
                .SampleGrad(texHeap.linearSampler, uv, dUVdx, dUVdy)
                .y,
            0.0,
            1.0);
    }
    surf.coat = outside ? coatVal : 0.0;
    surf.coatAlpha = max(coatRoughVal * coatRoughVal, 1.0e-3);
    surf.coatP = surf.coat * fresnelDielectric(woL.z, 1.5);
    float3 sheenColVal = float3(materials[mi + 18u], materials[mi + 19u], materials[mi + 20u]);
    if (texSheenCol > 0u && any(sheenColVal > 0.0))
    {
        sheenColVal *= texHeap.textures[NonUniformResourceIndex(texSheenCol - 1u)]
            .SampleGrad(texHeap.linearSampler, uv, dUVdx, dUVdy)
            .rgb;
    }
    surf.sheenColor = outside ? sheenColVal : float3(0.0);
    float sheenMax = max(surf.sheenColor.x, max(surf.sheenColor.y, surf.sheenColor.z));
    float sheenRoughVal = materials[mi + 17u];
    if (texSheenRough > 0u && sheenRoughVal > 0.0)
    {
        sheenRoughVal *= texHeap.textures[NonUniformResourceIndex(texSheenRough - 1u)]
            .SampleGrad(texHeap.linearSampler, uv, dUVdx, dUVdy)
            .x;
    }
    float sheenR = max(sheenRoughVal, 0.07);
    surf.sheenAlpha = sheenR * sheenR;
    surf.sheenP = sheenMax > 0.0 ? sheenMax * sheenAlbedo(woL.z, sheenR) : 0.0;

    float3 directDiffuse = float3(0.0);
    float3 indirectDiffuse = float3(0.0);
    float3 specular = float3(0.0);
    float visLit = 0.0;
    float visTotal = 0.0;
    SlotAccum slots[4];
    float3 lightGroups[8];
    for (uint g = 0u; g < 8u; g++)
        lightGroups[g] = float3(0.0);
    if (writeLightingCompiled)
    {
        for (uint k = 0u; k < 4u; k++)
        {
            slots[k].u = float3(0.0);
            slots[k].w = 0.0;
            slots[k].wr = 0.0;
            slots[k].s = float3(0.0);
            slots[k].wdWi = float3(0.0);
            slots[k].wdLit = 0.0;
        }
    }
    // Shadow rays leave from the smooth surface the vertex normals describe, not the flat facet.
    float3 shadowOrg = (hasSmoothNormals
        ? shadingPointOffset(p, p0, p1, p2, wn0, wn1, wn2, b1, b2, nOut)
        : p) + nOut * 1.0e-4;
    uint mask = recvMask(instance);

    // 1. Hardware RayQuery Direct Lighting: Delta Lights (Point / Directional / Spot / Virtual Main).
    //    When Aerion RC ReSTIR-DI / MegaLights is enabled (`params[47] & 4`) and `lightCount > 8`,
    //    use M=16 Reservoir-based Importance Sampling (RIS) to trace O(1) = 1 shadow ray per pixel
    //    regardless of total dynamic light count!
    uint lightCount = params[5u];
    bool useRestirDi = ((params[47u] & 4u) != 0u) && (lightCount > 8u);
    if (useRestirDi)
    {
        uint rSeed = pixel * 1664525u + params[4u] * 1013904223u + 374761393u;
        uint M = min(lightCount, 16u);
        float wSum = 0.0;
        float selPHat = 0.0;
        float3 selWi = float3(0.0, 1.0, 0.0);
        float selDist = 0.0;
        float3 selCd = float3(0.0);
        float3 selCs = float3(0.0);
        float selC = 0.0;
        uint selGroup = 0u;
        uint selSlot = 0u;
        bool selVirt = false;
        bool hasSssVol = sss > 0.001 && sssDiffMax > 1.0e-4 && outside;
        float3 kD = surf.albedo * ((1.0 - surf.metallic) * (1.0 - surf.transmission) * (1.0 - surf.fSel) * (1.0 - surf.coatP) / PI);

        for (uint cand = 0u; cand < M; cand++)
        {
            rSeed = pcgHash(rSeed + cand * 7919u);
            uint li = rSeed % lightCount;
            uint o = li * 20u;
            uint kind = lights[o];
            bool virt = (kind == 3u);
            if (virt && !writeLighting)
                continue;
            if ((lights[o + 14u] & mask) == 0u)
                continue;

            float3 col = float3(asfloat(lights[o + 1u]), asfloat(lights[o + 2u]), asfloat(lights[o + 3u])) * asfloat(lights[o + 4u]);
            float3 vec = float3(asfloat(lights[o + 5u]), asfloat(lights[o + 6u]), asfloat(lights[o + 7u]));
            float3 wi;
            float dist;
            float3 liRad;
            if (kind == 1u || virt)
            {
                wi = -normalize(vec);
                dist = 1.0e30;
                liRad = col;
            }
            else
            {
                float3 toL = vec - p;
                float d2 = max(dot(toL, toL), 1.0e-8);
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
            float c = dot(n, wi);
            float cSssRaw = dot(nSss, wi);
            float cWrap = sss > 0.001 ? max(0.0, (cSssRaw + sssWrap) / ((1.0 + sssWrap) * (1.0 + 0.5 * sssWrap))) : max(c, 0.0);
            if (c > 0.0 || (hasSssVol && cWrap > 0.0))
            {
                Lobes l;
                l.diffuse = float3(0.0);
                l.specular = float3(0.0);
                if (c > 0.0)
                {
                    float3 wiL = float3(dot(wi, T), dot(wi, B), c);
                    l = evalLobes(surf, woL, wiL);
                }
                if (hasSssVol && cWrap > 0.0)
                {
                    float3 tint = lerp(float3(1.0), 0.72 + 0.28 * sssRadNorm, sss * (1.0 - saturate(cSssRaw)));
                    l.diffuse = lerp(l.diffuse, kD * cWrap * tint, sss);
                }
                float3 cd = l.diffuse * liRad;
                float3 cs = l.specular * liRad;
                float pHat = lum(cd + cs);
                float wCand = pHat * float(lightCount);
                wSum += wCand;
                rSeed = pcgHash(rSeed);
                float uSel = float(rSeed >> 8u) * (1.0 / 16777216.0);
                if (wCand > 0.0 && uSel * wSum < wCand)
                {
                    selPHat = pHat;
                    selWi = wi;
                    selDist = dist;
                    selCd = cd;
                    selCs = cs;
                    selC = c;
                    selGroup = lights[o + 17u] & 7u;
                    selSlot = lights[o + 13u];
                    selVirt = virt;
                }
            }
        }
        if (selPHat > 1.0e-7 && wSum > 0.0)
        {
            float W = wSum / (float(M) * selPHat);
            float tr = shadowTransmittance(shadowOrg, selWi, selDist * (1.0 - 1.0e-3));
            if (!selVirt)
            {
                directDiffuse += selCd * (W * tr);
                specular += selCs * (W * tr);
                if (writeLightingCompiled && writeLighting)
                    lightGroups[selGroup] += (selCd + selCs) * (W * tr);
            }
            if (writeLightingCompiled && writeLighting && selC > 0.0)
            {
                float vv = selVirt ? 0.0 : lum((selCd + selCs) * W);
                visTotal += vv;
                visLit += tr * vv;
                accumSlot(slots, selSlot, (selCd * W) / selC, (selCs * W) / selC, selWi, tr, tr * selC);
            }
        }
    }
    else
    for (uint li = 0u; li < lightCount; li++)
    {
        uint o = li * 20u;
        uint kind = lights[o];
        bool virt = (kind == 3u);
        if (virt && !writeLighting)
            continue;
        if ((lights[o + 14u] & mask) == 0u)
            continue;

        float3 col = float3(asfloat(lights[o + 1u]), asfloat(lights[o + 2u]), asfloat(lights[o + 3u])) * asfloat(lights[o + 4u]);
        float3 vec = float3(asfloat(lights[o + 5u]), asfloat(lights[o + 6u]), asfloat(lights[o + 7u]));
        float lRadius = asfloat(lights[o + 16u]);
        float3 wi;
        float dist;
        float3 liRad;
        if (kind == 1u || virt)
        {
            wi = -normalize(vec);
            if (kind == 1u && lRadius > 1.0e-5)
            {
                float2 bnL = stBlueNoise2(tid.xy, params[4u], 64u + li);
                float cosMax = cos(min(lRadius, 0.5 * PI - 1.0e-3));
                float cosT = lerp(cosMax, 1.0, bnL.x);
                float sinT = sqrt(max(1.0 - cosT * cosT, 0.0));
                float phi = 2.0 * PI * bnL.y;
                float3 lt, lb;
                basis(wi, lt, lb);
                wi = normalize(lt * (cos(phi) * sinT) + lb * (sin(phi) * sinT) + wi * cosT);
            }
            dist = 1.0e30;
            liRad = col;
        }
        else
        {
            float3 toL = vec - p;
            float d2 = max(dot(toL, toL), 1.0e-8);
            dist = sqrt(d2);
            wi = toL / dist;
            if (lRadius > 1.0e-5 && dist > lRadius)
            {
                float2 bnL = stBlueNoise2(tid.xy, params[4u], 64u + li);
                float r = lRadius * sqrt(bnL.x);
                float phi = 2.0 * PI * bnL.y;
                float3 lt, lb;
                basis(wi, lt, lb);
                float3 samplePos = vec + (lt * cos(phi) + lb * sin(phi)) * r;
                float3 toS = samplePos - p;
                float ds2 = max(dot(toS, toS), 1.0e-8);
                dist = sqrt(ds2);
                wi = toS / dist;
            }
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
        float c = dot(n, wi);
        float cSssRaw = dot(nSss, wi);
        float cWrap = sss > 0.001 ? max(0.0, (cSssRaw + sssWrap) / ((1.0 + sssWrap) * (1.0 + 0.5 * sssWrap))) : max(c, 0.0);
        bool hasSssVol = sss > 0.001 && sssDiffMax > 1.0e-4 && outside;
        float3 kD = surf.albedo * ((1.0 - surf.metallic) * (1.0 - surf.transmission) * (1.0 - surf.fSel) * (1.0 - surf.coatP) / PI);
        if (c > 0.0 || (hasSssVol && cWrap > 0.0))
        {
            float tr = shadowTransmittance(shadowOrg, wi, dist * (1.0 - 1.0e-3));
            Lobes l;
            l.diffuse = float3(0.0);
            l.specular = float3(0.0);
            if (c > 0.0)
            {
                float3 wiL = float3(dot(wi, T), dot(wi, B), c);
                l = evalLobes(surf, woL, wiL);
            }
            if (hasSssVol && cWrap > 0.0)
            {
                float3 tint = lerp(float3(1.0), 0.72 + 0.28 * sssRadNorm, sss * (1.0 - saturate(cSssRaw)));
                l.diffuse = lerp(l.diffuse, kD * cWrap * tint, sss);
            }
            float3 cd = l.diffuse * liRad;
            float3 cs = l.specular * liRad;
            if (!virt)
            {
                directDiffuse += cd * tr;
                specular += cs * tr;
                if (writeLightingCompiled && writeLighting)
                    lightGroups[lights[o + 17u] & 7u] += (cd + cs) * tr;
            }
            if (writeLightingCompiled && writeLighting && c > 0.0)
            {
                float vv = virt ? 0.0 : lum(cd + cs);
                visTotal += vv;
                visLit += tr * vv;
                accumSlot(slots, lights[o + 13u], cd / c, cs / c, wi, tr, tr * c);
            }
        }
    }

    // 2. Hardware RayQuery Direct Lighting: Emissive Area Lights (emissive triangles).
    uint emitterCount = params[6u];
    if (emitterCount > 0u)
    {
        uint frameSeed = pixel * 1973u + params[4u] * 9277u + 26699u;
        if (emitterCount <= 8u && emitterCount <= max(params[45u], 1u))
        {
            // Small emitter sets (e.g. Cornell Box ceiling quad): evaluate every triangle directly.
            uint perTri = max(params[45u] / emitterCount, 1u);
            float invS = 1.0 / float(perTri);
            for (uint lo = 0u; lo < emitterCount; lo++)
            {
                uint e = lo * 16u;
                if ((asuint(emitters[e + 14u]) & mask) == 0u)
                    continue;
                float3 a = float3(emitters[e], emitters[e + 1u], emitters[e + 2u]);
                float3 b = float3(emitters[e + 3u], emitters[e + 4u], emitters[e + 5u]);
                float3 cTri = float3(emitters[e + 6u], emitters[e + 7u], emitters[e + 8u]);
                float3 le = float3(emitters[e + 9u], emitters[e + 10u], emitters[e + 11u]);
                float area = emitters[e + 12u];
                float3 en = normalize(cross(b - a, cTri - a));

                for (uint s = 0u; s < perTri; s++)
                {
                    float2 bn = stBlueNoise2(tid.xy, params[4u], lo * 8u + s);
                    float u1 = bn.x;
                    float u2 = bn.y;
                    float su = sqrt(u1);
                    float3 xl = a * (1.0 - su) + b * (su * (1.0 - u2)) + cTri * (su * u2);
                    float3 toL = xl - p;
                    float d2 = max(dot(toL, toL), 1.0e-6);
                    float dist = sqrt(d2);
                    float3 wi = toL / dist;
                    float cosi = dot(n, wi);
                    float cosl = abs(dot(en, wi));
                    float sp = areaSpreadFactor(cosl, emitters[e + 15u]);
                    if (cosi > 0.0 && cosl > 1.0e-5 && sp > 0.0)
                    {
                        float tr = shadowTransmittance(shadowOrg, wi, dist * (1.0 - 1.0e-3));
                        float3 wiL = float3(dot(wi, T), dot(wi, B), cosi);
                        Lobes l = evalLobes(surf, woL, wiL);
                        float g = (area * cosl * sp / d2) * invS;
                        float3 cd = l.diffuse * le * g;
                        float3 cs = l.specular * le * g;
                        if (tr > 0.0)
                        {
                            directDiffuse += cd * tr;
                            specular += cs * tr;
                            if (writeLightingCompiled && writeLighting)
                                lightGroups[emitterLightGroup(emitters[e + 15u])] += (cd + cs) * tr;
                        }
                        if (writeLightingCompiled && writeLighting)
                        {
                            float vv = lum(cd + cs);
                            visTotal += vv;
                            visLit += tr * vv;
                            accumSlot(slots, 3u, cd / cosi, cs / cosi, wi, tr, tr * cosi);
                        }
                    }
                }
            }
        }
        else
        {
            // Larger emitter tables: O(1) alias importance sampling.
            uint nSamples = max(params[45u], 1u);
            float invN = 1.0 / float(nSamples);
            for (uint s = 0u; s < nSamples; s++)
            {
                float2 bn0 = stBlueNoise2(tid.xy, params[4u], s * 2u);
                float2 bn1 = stBlueNoise2(tid.xy, params[4u], s * 2u + 1u);
                float ue = bn0.x;
                float u1 = bn1.x;
                float u2 = bn1.y;
                uint lo = sampleAlias(emitCdf, 0u, emitterCount, ue);
                uint e = lo * 16u;
                if ((asuint(emitters[e + 14u]) & mask) == 0u)
                    continue;
                float3 a = float3(emitters[e], emitters[e + 1u], emitters[e + 2u]);
                float3 b = float3(emitters[e + 3u], emitters[e + 4u], emitters[e + 5u]);
                float3 cTri = float3(emitters[e + 6u], emitters[e + 7u], emitters[e + 8u]);
                float3 le = float3(emitters[e + 9u], emitters[e + 10u], emitters[e + 11u]);
                float area = emitters[e + 12u];
                float selPdf = max(emitters[e + 13u], 1.0e-8);
                float3 en = normalize(cross(b - a, cTri - a));
                float su = sqrt(u1);
                float3 xl = a * (1.0 - su) + b * (su * (1.0 - u2)) + cTri * (su * u2);
                float3 toL = xl - p;
                float d2 = max(dot(toL, toL), 1.0e-6);
                float dist = sqrt(d2);
                float3 wi = toL / dist;
                float cosi = dot(n, wi);
                float cosl = abs(dot(en, wi));
                float sp = areaSpreadFactor(cosl, emitters[e + 15u]);
                if (cosi > 0.0 && cosl > 1.0e-5 && sp > 0.0)
                {
                    float tr = shadowTransmittance(shadowOrg, wi, dist * (1.0 - 1.0e-3));
                    float3 wiL = float3(dot(wi, T), dot(wi, B), cosi);
                    Lobes l = evalLobes(surf, woL, wiL);
                    float g = (area * cosl * sp / (d2 * selPdf)) * invN;
                    float3 cd = l.diffuse * le * g;
                    float3 cs = l.specular * le * g;
                    if (tr > 0.0)
                    {
                        directDiffuse += cd * tr;
                        specular += cs * tr;
                        if (writeLightingCompiled && writeLighting)
                            lightGroups[emitterLightGroup(emitters[e + 15u])] += (cd + cs) * tr;
                    }
                    if (writeLightingCompiled && writeLighting)
                    {
                        float vv = lum(cd + cs);
                        visTotal += vv;
                        visLit += tr * vv;
                        accumSlot(slots, 3u, cd / cosi, cs / cosi, wi, tr, tr * cosi);
                    }
                }
            }
        }
    }

    // 3. Environment / Sky ambient fill (placeholder until A4 Spatial Hash Grid GI).
    float envScale = pf(46u);
    if (envScale > 0.0 && (hasEnv || any(sky > 0.0)))
    {
        float3 envDiff = hasEnv
            ? (0.5 * envRadiance(n) + 0.25 * envRadiance(normalize(n + T)) + 0.25 * envRadiance(normalize(n + B)))
            : sky;
        float3 reflDir = reflect(-wo, n);
        float3 envSpec = hasEnv ? envRadiance(reflDir) : sky;
        float3 f0 = lerp(float3(fSel), albedo, metallic);
        float3 kS = clamp(schlick(f0, woL.z) * (1.0 - rough * 0.65) + float3(surf.coatP), float3(0.0), float3(1.0));
        float3 kD = (1.0 - metallic) * (1.0 - transmission) * (1.0 - fSel);
        indirectDiffuse += envScale * kD * albedo * envDiff;
        specular += envScale * kS * envSpec;
        if (writeLightingCompiled && writeLighting)
            lightGroups[0u] += envScale * (kD * albedo * envDiff + kS * envSpec);
    }

    // 4. Noise-free multi-layer alpha compositing + Beer-Lambert water depth absorption via hardware
    // RayQuery for translucent primary hits. Zero cost on opaque pixels (`primOp >= 0.995`).
    float giWeight = 1.0;
    bool hasTexturedRM = (texMR > 0u);
    float packedRough = rough;
    float packedMetal = metallic;
    if (primOp < 0.995)
    {
        bool isVolWater = (volDensity > 0.0 && outside);
        // Estimate front translucent layer's ambient GI when `gi_trace` runs (`envScale == 0.0`),
        // so thin clouds & mist fade continuously from alpha 0..1 with zero binary GI cutoff.
        if (envScale <= 0.0 && !isVolWater && (hasEnv || any(sky > 0.0)))
        {
            float3 envDiff = hasEnv
                ? (0.5 * envRadiance(n) + 0.25 * envRadiance(normalize(n + T)) + 0.25 * envRadiance(normalize(n + B)))
                : sky;
            float3 kD = (1.0 - metallic) * (1.0 - transmission) * (1.0 - fSel);
            indirectDiffuse += kD * albedo * envDiff * 0.85;
        }
        directDiffuse *= primOp;
        indirectDiffuse *= primOp;
        specular *= primOp;
        emission *= primOp;
        float3 remain = float3(1.0 - primOp);
        float3 curOrg = p + rayDir * max(1.0e-3, hitT * 1.0e-4);
        float curT = hitT;
        // Volume water keeps primary water guide (`giWeight = 1.0`) so `gi_trace` renders crisp
        // rippled reflections; thin alpha cards (clouds/wakes/birds) always promote the surface behind.
        bool promotedGuide = isVolWater;
        giWeight = isVolWater ? 1.0 : 0.0;
        bool inWater = isVolWater;
        float3 waterSigmaA = ((float3(1.0) - volAbs) * 0.34 + 0.05) * volDensity;
        float3 wSunScatter = float3(0.0);
        if (isVolWater)
        {
            for (uint sli = 0u; sli < lightCount; sli++)
            {
                uint so = sli * 20u;
                if (lights[so] == 1u)
                {
                    float3 sWi = -normalize(float3(asfloat(lights[so + 5u]), asfloat(lights[so + 6u]), asfloat(lights[so + 7u])));
                    if (sWi.y > 0.0)
                    {
                        float sTr = shadowTransmittance(p + nOut * 2.0e-3, sWi, 1.0e30);
                        float3 sCol = float3(asfloat(lights[so + 1u]), asfloat(lights[so + 2u]), asfloat(lights[so + 3u])) * asfloat(lights[so + 4u]);
                        wSunScatter += clamp(sCol * (0.012 * sWi.y * sTr), float3(0.0), float3(0.28));
                    }
                    break;
                }
            }
        }
        float3 waterBodyColor = volAbs * (0.045 * (hasEnv ? envRadiance(float3(0.0, 1.0, 0.0)) : sky) + wSunScatter);
        float3 lOrgX, lOrgY, lCamDirX, lCamDirY;
        float3 rayDirX = pixelRay(pxNativeRay + float2(1.0, 0.0), vbufW, vbufH, tanHalf, aspect, isOrtho, lOrgX, lCamDirX);
        float3 rayDirY = pixelRay(pxNativeRay + float2(0.0, 1.0), vbufW, vbufH, tanHalf, aspect, isOrtho, lOrgY, lCamDirY);

        for (uint layer = 0u; layer < 4u && max(remain.x, max(remain.y, remain.z)) > 0.02; layer++)
        {
            RayDesc cRay;
            cRay.Origin = curOrg;
            cRay.Direction = rayDir;
            cRay.TMin = 0.0;
            cRay.TMax = 1.0e30;
            RayQuery<RAY_FLAG_FORCE_OPAQUE> cq;
            cq.TraceRayInline(scene, 0, 0x01, cRay);
            while (cq.Proceed()) { }
            if (cq.CommittedStatus() != COMMITTED_TRIANGLE_HIT)
            {
                if (inWater)
                {
                    // Deep water with no seabed below absorbs all deep light -> rich emerald volume body.
                    indirectDiffuse += remain * waterBodyColor;
                }
                else if (params[11u] == 0u)
                {
                    emission += remain * (hasEnv ? envRadiance(rayDir) : sky);
                }
                if (!promotedGuide)
                {
                    texIdsOut[tid.xy] = uint2(0u, 0u);
                    texGuideOut[tid.xy] = float4(0.0, 0.0, 0.0, 0.0);
                    giWeight = 0.0;
                }
                break;
            }

            uint lInstIdx = cq.CommittedInstanceIndex();
            uint lPrim = cq.CommittedPrimitiveIndex();
            float2 lBary = cq.CommittedTriangleBarycentrics();
            float stepT = cq.CommittedRayT();
            curT += stepT;
            float3 lP = curOrg + rayDir * stepT;
            curOrg = lP + rayDir * max(1.0e-3, stepT * 1.0e-4);

            uint lInst = lInstIdx * 16u;
            uint lVo = instances[lInst];
            uint lTri = instances[lInst + 1u] + 3u * lPrim;
            uint lMatIdx = instances[lInst + 2u];
            uint lMi = lMatIdx * 44u;
            uint li0 = indices[lTri] + lVo;
            uint li1 = indices[lTri + 1u] + lVo;
            uint li2 = indices[lTri + 2u] + lVo;
            float lb1 = lBary.x;
            float lb2 = lBary.y;
            float lb0 = 1.0 - lb1 - lb2;

            float2 luv0 = float2(uvs[8u * li0], uvs[8u * li0 + 1u]);
            float2 luv1 = float2(uvs[8u * li1], uvs[8u * li1 + 1u]);
            float2 luv2 = float2(uvs[8u * li2], uvs[8u * li2 + 1u]);
            float2 ld1 = luv1 - luv0;
            float2 ld2 = luv2 - luv0;
            float2 luv = luv0 + lb1 * ld1 + lb2 * ld2;

            float opL = materials[lMi + 22u];
            uint lTexOp = uint(materials[lMi + 23u]);
            if (lTexOp > 0u && opL > 0.0)
            {
                opL *= texHeap.textures[NonUniformResourceIndex(lTexOp - 1u)]
                    .SampleLevel(texHeap.linearSampler, luv, 0.0)
                    .x;
            }
            opL = clamp(opL, 0.0, 1.0);
            if (opL < 0.005)
                continue;

            if (inWater)
            {
                // Beer-Lambert shallow-to-deep underwater absorption + emerald volume in-scattering.
                float3 wTrans = exp(-waterSigmaA * stepT);
                indirectDiffuse += remain * (float3(1.0) - wTrans) * waterBodyColor;
                remain *= wTrans;
                inWater = false;
            }

            float3 lp0 = transformPoint(lInst + 4u, vertexPos(li0));
            float3 lp1 = transformPoint(lInst + 4u, vertexPos(li1));
            float3 lp2 = transformPoint(lInst + 4u, vertexPos(li2));
            float3 le1 = lp1 - lp0;
            float3 le2 = lp2 - lp0;

            uint lTexBase = uint(materials[lMi + 10u]);
            uint lTexMR = uint(materials[lMi + 11u]);
            uint lTexEm = uint(materials[lMi + 12u]);
            uint lTexNm = uint(materials[lMi + 13u]);
            float2 ldUVdx = float2(0.0);
            float2 ldUVdy = float2(0.0);
            if ((lTexBase | lTexMR | lTexEm | lTexNm) != 0u)
            {
                float ltX, ltY;
                float2 lbX, lbY;
                bool lokX = intersectTriPlane(lOrgX, rayDirX, lp0, le1, le2, ltX, lbX);
                bool lokY = intersectTriPlane(lOrgY, rayDirY, lp0, le1, le2, ltY, lbY);
                ldUVdx = lokX ? ((luv0 + lbX.x * ld1 + lbX.y * ld2) - luv) : float2(0.0);
                ldUVdy = lokY ? ((luv0 + lbY.x * ld1 + lbY.y * ld2) - luv) : float2(0.0);
                float llx = length(ldUVdx);
                if (llx > maxGrad) ldUVdx *= (maxGrad / llx);
                float lly = length(ldUVdy);
                if (lly > maxGrad) ldUVdy *= (maxGrad / lly);
            }

            float3 lNg = normalize(cross(le1, le2));
            bool lOut = dot(lNg, rayDir) <= 0.0;
            float3 lNout = lOut ? lNg : -lNg;
            float3 lNs = lNg;
            float3 lNsObj = lb0 * vertexNormal(li0) + lb1 * vertexNormal(li1) + lb2 * vertexNormal(li2);
            if (dot(lNsObj, lNsObj) > 1.0e-12)
            {
                lNs = normalize(transformNormal(lInst + 4u, lNsObj));
                if (dot(lNs, lNg) < 0.0)
                    lNs = -lNs;
            }
            float3 lN = lOut ? lNs : -lNs;
            float3 lNpre = lN;

            float3 lAlb = float3(materials[lMi], materials[lMi + 1u], materials[lMi + 2u]);
            float2 lTexRM = float2(1.0);
            float3 lTexEmCol = float3(1.0);
            if (lTexBase > 0u)
                lAlb *= texHeap.textures[NonUniformResourceIndex(lTexBase - 1u)].SampleGrad(texHeap.linearSampler, luv, ldUVdx, ldUVdy).rgb;
            if (lTexMR > 0u)
                lTexRM = texHeap.textures[NonUniformResourceIndex(lTexMR - 1u)].SampleGrad(texHeap.linearSampler, luv, ldUVdx, ldUVdy).yz;
            if (lTexEm > 0u)
                lTexEmCol = texHeap.textures[NonUniformResourceIndex(lTexEm - 1u)].SampleGrad(texHeap.linearSampler, luv, ldUVdx, ldUVdy).rgb;
            if (lTexNm > 0u)
            {
                float detL = ld1.x * ld2.y - ld2.x * ld1.y;
                float3 dPduL = (le1 * ld2.y - le2 * ld1.y) / detL;
                float3 dPdvL = (le2 * ld1.x - le1 * ld2.x) / detL;
                float3 tgL = dPduL - lNs * dot(lNs, dPduL);
                if (abs(detL) > 1.0e-20 && dot(tgL, tgL) > 1.0e-20)
                {
                    tgL = normalize(tgL);
                    float3 btL = cross(lNs, tgL);
                    if (dot(btL, dPdvL) > 0.0)
                        btL = -btL;
                    float3 ntL = texHeap.textures[NonUniformResourceIndex(lTexNm - 1u)].SampleGrad(texHeap.linearSampler, luv, ldUVdx, ldUVdy).rgb * 2.0 - 1.0;
                    lNs = normalize(ntL.x * materials[lMi + 14u] * tgL + ntL.y * materials[lMi + 14u] * btL + ntL.z * lNs);
                    lN = lOut ? lNs : -lNs;
                }
            }
            float lSss = materials[lMi + 24u];
            float3 lSssRad = float3(materials[lMi + 25u], materials[lMi + 26u], materials[lMi + 27u]);
            float lSssAvgR = (lSssRad.x + lSssRad.y + lSssRad.z) * (1.0 / 3.0);
            float lSssSoft = clamp(lSss * lSssAvgR * 8.0, 0.0, 0.72);
            float3 lNsss = lSss > 0.001 ? normalize(lerp(lN, lNpre, lSssSoft)) : lN;
            float lSssWrap = clamp(lSss * (0.28 + 4.8 * lSssAvgR), 0.0, 0.72);
            float lVolDens = materials[lMi + 31u];
            float3 lVolAbs = float3(materials[lMi + 28u], materials[lMi + 29u], materials[lMi + 30u]);

            float lWoN = dot(lN, wo);
            if (lWoN < 0.05)
                lN = normalize(lN + wo * (0.05 - lWoN));

            float3 lT, lB;
            basis(lN, lT, lB);
            float3 lWoL = float3(dot(wo, lT), dot(wo, lB), max(dot(wo, lN), 1.0e-4));
            float lMetal = materials[lMi + 6u] * lTexRM.y;
            float lRough = materials[lMi + 7u] * lTexRM.x;
            float lTrans = materials[lMi + 8u];
            float lIor = materials[lMi + 9u];
            float lEta = lOut ? lIor : 1.0 / lIor;
            float lFSel = fresnelDielectric(lWoL.z, lEta);

            Surface lSurf;
            lSurf.albedo = lAlb;
            lSurf.metallic = lMetal;
            lSurf.alpha = max(lRough * lRough, 1.0e-3);
            lSurf.alphaX = lSurf.alpha;
            lSurf.alphaY = lSurf.alpha;
            lSurf.transmission = lTrans;
            lSurf.ior = lIor;
            lSurf.eta = lEta;
            lSurf.dispersion = materials[lMi + 21u];
            lSurf.fSel = lFSel;
            lSurf.coat = lOut ? materials[lMi + 15u] : 0.0;
            lSurf.coatAlpha = max(materials[lMi + 16u] * materials[lMi + 16u], 1.0e-3);
            lSurf.coatP = lSurf.coat * fresnelDielectric(lWoL.z, 1.5);
            lSurf.sheenColor = lOut ? float3(materials[lMi + 18u], materials[lMi + 19u], materials[lMi + 20u]) : float3(0.0);
            float lSheenMax = max(lSurf.sheenColor.x, max(lSurf.sheenColor.y, lSurf.sheenColor.z));
            float lSheenR = max(materials[lMi + 17u], 0.07);
            lSurf.sheenAlpha = lSheenR * lSheenR;
            lSurf.sheenP = lSheenMax > 0.0 ? lSheenMax * sheenAlbedo(lWoL.z, lSheenR) : 0.0;

            float3 lDirect = float3(0.0);
            float3 lIndirect = float3(0.0);
            float3 lSpec = float3(0.0);
            float3 lEmit = float3(materials[lMi + 3u], materials[lMi + 4u], materials[lMi + 5u]) * lTexEmCol;
            float3 lShOrg = lP + lNout * 1.0e-4;
            uint lMask = recvMask(lInstIdx);

            for (uint li = 0u; li < lightCount; li++)
            {
                uint o = li * 20u;
                uint kind = lights[o];
                if (kind == 3u || (lights[o + 14u] & lMask) == 0u)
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
                    float3 toL = vec - lP;
                    float d2 = max(dot(toL, toL), 1.0e-8);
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
                float c = dot(lN, wi);
                float lcWrap = lSss > 0.001 ? max(0.0, (dot(lNsss, wi) + lSssWrap) / ((1.0 + lSssWrap) * (1.0 + lSssWrap))) : max(c, 0.0);
                if (c > 0.0 || (lSss > 0.001 && lcWrap > 0.0))
                {
                    float tr = shadowTransmittance(lShOrg, wi, dist * (1.0 - 1.0e-3));
                    float lLift = lSss > 0.001 ? (lSss * clamp(lSssAvgR * 2.6, 0.0, 0.22)) : 0.0;
                    float dTr = lSss > 0.001 ? lerp(tr, max(tr, lLift), lSss * 0.70) : tr;
                    Lobes l;
                    l.diffuse = float3(0.0);
                    l.specular = float3(0.0);
                    if (c > 0.0)
                    {
                        float3 wiL = float3(dot(wi, lT), dot(wi, lB), c);
                        l = evalLobes(lSurf, lWoL, wiL);
                    }
                    if (lSss > 0.001 && lcWrap > 0.0)
                    {
                        float3 lkD = lAlb * ((1.0 - lMetal) * (1.0 - lTrans) * (1.0 - lFSel) * (1.0 - lSurf.coatP) / PI);
                        l.diffuse = lerp(l.diffuse, lkD * lcWrap, lSss);
                    }
                    lDirect += l.diffuse * liRad * dTr;
                    lSpec += l.specular * liRad * tr;
                }
            }
            if ((envScale > 0.0 || promotedGuide) && (hasEnv || any(sky > 0.0)))
            {
                float eW = envScale > 0.0 ? envScale : 0.75;
                float3 envDiff = hasEnv
                    ? (0.5 * envRadiance(lNsss) + 0.25 * envRadiance(normalize(lNsss + lT)) + 0.25 * envRadiance(normalize(lNsss + lB)))
                    : sky;
                float3 envSpec = hasEnv ? envRadiance(reflect(-wo, lN)) : sky;
                float3 lf0 = lerp(float3(lFSel), lAlb, lMetal);
                float3 lkS = clamp(schlick(lf0, lWoL.z) * (1.0 - lRough * 0.65) + float3(lSurf.coatP), float3(0.0), float3(1.0));
                float3 lkD = (1.0 - lMetal) * (1.0 - lTrans) * (1.0 - lFSel);
                lIndirect += eW * lkD * lAlb * envDiff;
                if (envScale > 0.0)
                    lSpec += eW * lkS * envSpec;
            }

            float3 wL = remain * opL;
            directDiffuse += wL * lDirect;
            indirectDiffuse += wL * lIndirect;
            specular += wL * lSpec;
            emission += wL * lEmit;
            remain *= (1.0 - opL);

            if (!promotedGuide && (opL >= 0.35 || lVolDens > 0.0))
            {
                float lDepth = max(curT, 0.0) * (-camDir.z);
                float3 lGuideN = lSss > 0.001 ? normalize(lerp(lN, lNpre, clamp(lSss * 0.65, 0.0, 0.75))) : lN;
                float3 compAlb = lerp(lAlb, albedo, primOp);
                albedoDepth[4u * pixel] = compAlb.x;
                albedoDepth[4u * pixel + 1u] = compAlb.y;
                albedoDepth[4u * pixel + 2u] = compAlb.z;
                albedoDepth[4u * pixel + 3u] = lDepth;
                texGuideOut[tid.xy] = float4(lGuideN, lDepth);
                texIdsOut[tid.xy] = uint2(lInstIdx + 1u, lMatIdx + 1u);
                if (fullGbuf)
                {
                    normalsOut[3u * pixel] = lGuideN.x;
                    normalsOut[3u * pixel + 1u] = lGuideN.y;
                    normalsOut[3u * pixel + 2u] = lGuideN.z;
                    objectIds[pixel] = lInstIdx + 1u;
                    materialIds[pixel] = lMatIdx + 1u;
                }
                // For a volume water layer behind a thin cloud/wake, give reflections weight `remain_before`.
                giWeight = (lVolDens > 0.0) ? lum(wL / max(opL, 1.0e-3)) : lum(wL);
                hasTexturedRM = true;
                packedRough = lRough;
                packedMetal = lMetal;
                promotedGuide = true;
            }
            if (lVolDens > 0.0 && lOut && opL < 0.995)
            {
                inWater = true;
                waterSigmaA = ((float3(1.0) - lVolAbs) * 0.34 + 0.05) * lVolDens;
                float3 lSunSc = float3(0.0);
                for (uint sli = 0u; sli < lightCount; sli++)
                {
                    uint so = sli * 20u;
                    if (lights[so] == 1u)
                    {
                        float3 sWi = -normalize(float3(asfloat(lights[so + 5u]), asfloat(lights[so + 6u]), asfloat(lights[so + 7u])));
                        if (sWi.y > 0.0)
                        {
                            float sTr = shadowTransmittance(lP + lNout * 2.0e-3, sWi, 1.0e30);
                            float3 sCol = float3(asfloat(lights[so + 1u]), asfloat(lights[so + 2u]), asfloat(lights[so + 3u])) * asfloat(lights[so + 4u]);
                            lSunSc += clamp(sCol * (0.012 * sWi.y * sTr), float3(0.0), float3(0.28));
                        }
                        break;
                    }
                }
                waterBodyColor = lVolAbs * (0.045 * (hasEnv ? envRadiance(float3(0.0, 1.0, 0.0)) : sky) + lSunSc);
            }
            if (opL >= 0.995)
                break;
        }
    }

    float3 total = directDiffuse + indirectDiffuse + specular + emission;
    beautyOut[3u * pixel] = total.x;
    beautyOut[3u * pixel + 1u] = total.y;
    beautyOut[3u * pixel + 2u] = total.z;
    float visRatio = visTotal > 1.0e-6 ? clamp(visLit / visTotal, 0.0, 1.0) : 1.0;
    texDirectOut[tid.xy] = float4(directDiffuse, visRatio);
    texIndirectOut[tid.xy] = float4(indirectDiffuse, giWeight);
    texSpecOut[tid.xy] = float4(specular, packRoughMetal(packedRough, packedMetal, hasTexturedRM));
    texEmissiveOut[tid.xy] = float4(emission, 0.0);

    if (writeLightingCompiled && writeLighting)
    {
        uint slotMask = (params[47u] >> 8u) & 0xFu;
        writeLightingFull(pixel, directDiffuse, indirectDiffuse, specular, emission, visLit, visTotal, slots, slotMask, lightGroups);
    }
}
