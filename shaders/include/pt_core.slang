// Path tracing core shared by the megakernel (pathtrace.slang) and the wavefront kernels
// (wf_*.slang, REQ-GPU-005): bindings 0..17, the BSDF, and one path split into generate, trace,
// shade and finish, so both forms run the same code and the same random numbers.
// Flat word buffers only; layouts are documented next to each binding and mirrored in
// crates/verion-gpu-metal/src/renderer.rs. Kernels that include this file declare their own
// bindings after it (18 on).

#include "ggx_albedo.slang"
#include "sheen_albedo.slang"
#include "dielectric_albedo.slang"
#include "tex_heap.slang"
#include "terminator.slang"
#include "hair_bsdf.slang"
#ifdef HAS_GUIDE_GRID
#include "guiding.slang"
#endif
#ifdef HAS_SCENE_EXT
#include "volume.slang"
#include "shader_graph.slang"
#endif

RaytracingAccelerationStructure scene;
StructuredBuffer<float> positions;  // xyz per vertex, all meshes concatenated
StructuredBuffer<uint> indices;     // triangle vertex indices, all meshes concatenated
StructuredBuffer<uint> instances;   // 16 words: vertex offset, index offset, material, emitter base + 1 (0 = not emissive), 12 floats (row-major 3x4)
StructuredBuffer<float> materials;  // 24 words: base color rgb, emission rgb, metallic, roughness, transmission, ior,
                                    // base color / metallic-roughness / emission / normal texture + 1 (0 = none), normal scale,
                                    // clearcoat, clearcoat roughness, sheen roughness, sheen color rgb, dispersion, opacity, opacity texture + 1 (0 = none; its red channel multiplies opacity)
StructuredBuffer<uint> lights;      // 16 words: kind (0 point, 1 directional, 2 spot), color rgb, intensity, position or travel direction xyz,
                                    // spot axis xyz, spot falloff scale, spot falloff offset, 3 pad (floats as bits)
                                    // (14 light-link mask, 15 IES profile offset + 1 or 0). After the light table: the albedo tables
                                    // (`albedoAt`), then one link mask per instance, then the IES profiles (see `iesFactor`).
StructuredBuffer<uint> params;      // 0 width, 1 height, 2 tan(fov/2), 3 aperture radius, 4 focus distance (floats as bits),
                                    // 5 light count, 6 sample index, 7 max depth, 8..19 camera-to-world 3x4, 20..22 sky rgb, 23 emitter count, 24 env width (0 = none), 25 env height, 26 env pdf scale w*h / (2 pi^2 W), 27 pixel cone angle, 28 lighting AOV enable, 29 multiple-scattering compensation enable,
                                    // 30 / 31 wavefront depth and path count, 32 adaptive sampling enable, 33 adaptive threshold
                                    // (float), 34 adaptive minimum samples, 35 megakernel samples per dispatch, 36 ReSTIR DI enable,
                                    // 37 ReSTIR initial candidates per pixel, 38 ReSTIR history cap (samples a reused reservoir counts for),
                                    // 39 / 40 lens shift x and y (floats, half-image extents), 41 virtual main light present, 42 transparent background, 43 seed (offsets the random streams),
                                    // 44 neural radiance cache on, 45..47 its cube minimum, 48 its inverse extent (floats), 49..80 its fallback tiles (bits), 81 has_translucent,
                                    // 82 Russian roulette start depth, 83 indirect radiance clamp (float, 0 = off), 84 ReSTIR spatial radius (px), 85 ReSTIR spatial neighbours,
                                    // 86..97 previous camera-to-world 3x4 (floats), 98 shutter fraction in [0, 1] (0 = no camera motion blur),
                                    // 99 ReSTIR cross-frame temporal history valid for sample 0 (1 = cur^1 holds reprojected previous frame),
                                    // 100 camFlags (bit 0 = orthographic), 101 clipNear (f32, <= 0 off), 102 clipFar (f32, <= 0 inf),
                                    // 103 apertureBlades (< 3 circular, >= 3 N-gon), 104 apertureRotation (f32 rad),
                                    // 105 pixelAspect (f32, default 1.0), 106 regionX, 107 regionY, 108 fullWidth, 109 fullHeight
RWStructuredBuffer<float> accum;    // running radiance sum, xyz per pixel
StructuredBuffer<float> emitters;   // 16 words per emissive world-space triangle: p0, p1, p2, radiance rgb, area, selection pdf, 2 pad
StructuredBuffer<float> emitCdf;    // O(1) alias table (prob, alias_bits) per emitter triangle
StructuredBuffer<float> envPixels;  // environment map rgb per texel (scale applied), latitude-longitude, row-major from the top
StructuredBuffer<float> envMarginal; // O(1) alias table over rows of luminance * sin(theta)
StructuredBuffer<float> envCond;    // O(1) alias table per row within columns
StructuredBuffer<float> uvs;        // uv per vertex, all meshes concatenated (zero when a mesh has none)
StructuredBuffer<uint> texInfo;     // 4 words per texture: 0, width, height, mip level count
StructuredBuffer<float> vnormals;   // xyz per vertex, all meshes concatenated (zero when a mesh has none)
RWStructuredBuffer<float> lighting; // used only when params[28] != 0; 65 floats per pixel, running sums of the first-hit
                                    // lighting split: direct diffuse, indirect diffuse, specular, transmission, emission (rgb each),
                                    // then lit and total direct-light luminance (visibility = lit / total), then 4 light slots of
                                    // 12 floats: sum of u (rgb), sum of lum(u), sum of lum(u) * r, sum of s (rgb), sum of
                                    // wd * wi (xyz), sum of wd * lit. u and s are a light's diffuse and specular contribution
                                    // divided by cos, r is cos * visibility, wi points toward the light, lit is 1 when the light
                                    // reaches the point, and wd = lum(u) + lum(s). The physical diffuse is u * r.
                                    // Slots 0..2 hold point / directional / spot lights by index (later ones share slot 2);
                                    // slot 3 holds emissive triangles and the environment map.
RWStructuredBuffer<float> pixelStats; // used only when params[32] != 0; 3 floats per pixel: samples taken, sum of
                                      // luminance, sum of squared luminance (adaptive sampling, REQ-ACC-007)

// Fixed when the pipeline is created: false compiles ReSTIR out, so a renderer without it pays nothing
// for its registers. params[36] still picks DI and GI at run time when this is true.
[SpecializationConstant] const bool restirCompiled = true;
// Likewise for the neural radiance cache (M7): false compiles its query and the path cut out.
[SpecializationConstant] const bool nrcCompiled = true;
// Likewise for volumetric Random-Walk SSS and Beer-Lambert volume absorption: false compiles them
// out completely so non-SSS scenes pay zero register overhead.
[SpecializationConstant] const bool sssCompiled = true;
// Likewise for Stylized / LightingAOV splitting: false compiles out the 5-way Parts accumulators
// (15 live registers), visibility tracking, and slot writes in Physical / Reference renders.
[SpecializationConstant] const bool lightingCompiled = true;
// Scene-driven BSDF specialization constants (4..6) and deferred wavefront shadow queue (7).
[SpecializationConstant] const bool transmissionCompiled = true;
[SpecializationConstant] const bool layeredBsdfCompiled = true;
[SpecializationConstant] const bool alphaCompiled = true;
[SpecializationConstant] const bool deferredShadowCompiled = false;
[SpecializationConstant] const bool volumesCompiled = false;
[SpecializationConstant] const bool shaderGraphCompiled = false;

RWStructuredBuffer<float> restir;   // used only when params[36] != 0 (ReSTIR, REQ-ACC-002): 80 floats per pixel: two halves of
                                    // 28, the current frame's and the previous one's, swapped by sample parity, then 24 of scratch.
                                    // A half: 0 emitter + 1 (bits, 0 = none), 1..3 DI sample point, 4 DI contribution weight W,
                                    // 5 DI sample count M, 6 roughness alpha, 7 packed (objectId<<16 | materialId) (bits),
                                    // 8..10 shading point, 11..13 shading normal, 14 usable as a neighbour (bits, 1 or 0),
                                    // 15 ray hit depth; GI: 16..18 the second hit's point, 19..21 its normal, 22..24 the radiance
                                    // leaving it toward the shading point, 25 W, 26 M, 27 valid (bits).
                                    // Scratch (GI, this frame): 0 resampled weight sum, 1 its count, 2 its target, 3..5 its contribution,
                                    // 6..8 point, 9..11 normal, 12..14 radiance, 15..17 throughput after the first bounce, 18..20 radiance
                                    // gathered at the first hit, 21 the first bounce's density, 22 the path hit a surface at depth 1 (bits)

static const float PI = 3.14159265358979;
static const uint LIGHTING_STRIDE = 89;
static const uint SLOT_WORDS = 12;

uint pcg(uint v)
{
    uint s = v * 747796405u + 2891336453u;
    uint w = ((s >> ((s >> 28u) + 4u)) ^ s) * 277803737u;
    return (w >> 22u) ^ w;
}

struct Rng
{
    uint state;
    [mutating] float next()
    {
        state = pcg(state);
        return float(state >> 8) * (1.0 / 16777216.0); // [0, 1)
    }
};

// Cranley-Patterson randomized Kronecker / R2 quasirandom sequence: uses algebraically
// independent irrational lattice vectors per `pairId` (plastic constant phi_2, golden ratio,
// sqrt(2..13) fractional constants) so pixel jitter, lens, NEE, and BSDF dimensions are
// jointly low-discrepancy and decorrelated in 2 integer ops (zero loops, 100% unbiased).
float2 r2Qmc(uint sampleIdx, uint pixelSeed, uint pairId)
{
    static const uint2 LATTICE[8] = {
        uint2(0xC13FA9A9u, 0x91E10DA5u), // R2 plastic constant (1/phi2, 1/phi2^2)
        uint2(0x9E3779B9u, 0x6A09E667u), // (1/phi, frac(sqrt(2)))
        uint2(0xBB67AE85u, 0x3C6EF372u), // (frac(sqrt(3)), frac(sqrt(5)))
        uint2(0xA54FF53Au, 0x510E527Fu), // (frac(sqrt(7)), frac(sqrt(11)))
        uint2(0x9B05688Cu, 0x1F83D9ABu), // (frac(sqrt(13)), frac(sqrt(17)))
        uint2(0x5BE0CD19u, 0xD1B54A32u), // (frac(sqrt(19)), frac(1/phi3))
        uint2(0xA2F9836Eu, 0x4E441529u), // (frac(sqrt(23)), frac(sqrt(29)))
        uint2(0x71374491u, 0xB5C0FBCFu)  // (frac(cbrt(2)), frac(cbrt(3)))
    };
    uint2 step = LATTICE[pairId & 7u];
    uint h1 = pcg(pixelSeed ^ (pairId * 0x9E3779B9u + 0x243F6A88u));
    uint h2 = pcg(h1 ^ 0x85EBCA6Bu);
    uint x = h1 + sampleIdx * step.x;
    uint y = h2 + sampleIdx * step.y;
    return float2(float(x >> 8u), float(y >> 8u)) * (1.0 / 16777216.0);
}

float pf(uint i) { return asfloat(params[i]); }

float3 clampIndirect(uint depth, float3 c)
{
    float limit = asfloat(params[83]);
    if (depth > 0 && limit > 0.0)
    {
        float m = max(c.x, max(c.y, c.z));
        if (m > limit)
            c *= limit / m;
    }
    return c;
}

// The neural radiance cache (REQ-ACC-004) shares binding 19 with ReSTIR, which it excludes: its parameters sit where
// the reservoirs would. params[44] switches it on, 45..47 are the cube's minimum, 48 its inverse extent.
#define nrcP restir
float4 nrcBounds() { return float4(pf(45), pf(46), pf(47), pf(48)); }
// Params 49..80 hold one bit per tile of a 32 x 32 grid over the image: set where nrc_validate found the cache
// unreliable, so the physical path tracer takes over there.
bool nrcFallback(uint pixel)
{
    uint w = params[0];
    uint tile = (pixel / w * 32u / params[1]) * 32u + pixel % w * 32u / w;
    return ((params[49 + tile / 32u] >> (tile % 32u)) & 1u) != 0;
}
#include "nrc_net.slang"

float3 vertexPos(uint v) { return float3(positions[3 * v], positions[3 * v + 1], positions[3 * v + 2]); }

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
    xf.r0 = float4(asfloat(instances[base]), asfloat(instances[base + 1]), asfloat(instances[base + 2]), asfloat(instances[base + 3]));
    xf.r1 = float4(asfloat(instances[base + 4]), asfloat(instances[base + 5]), asfloat(instances[base + 6]), asfloat(instances[base + 7]));
    xf.r2 = float4(asfloat(instances[base + 8]), asfloat(instances[base + 9]), asfloat(instances[base + 10]), asfloat(instances[base + 11]));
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
    float s = dot(xf.r0.xyz, c0) < 0.0 ? -1.0 : 1.0; // a mirroring transform flips the cofactor direction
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

// Object-space normal to world space: inverse transpose of the 3x3 part, written with cofactors
// (rows of the inverse transpose are cross products of the other two rows, divided by det).
float3 transformNormal(uint base, float3 n)
{
    return xformNormal(makeNormalXform(loadInstXform(base)), n);
}

float3 vertexNormal(uint v) { return float3(vnormals[3 * v], vnormals[3 * v + 1], vnormals[3 * v + 2]); }

float3 cosineLocal(float u1, float u2)
{
    float r = sqrt(u1);
    float phi = 2.0 * PI * u2;
    return float3(r * cos(phi), r * sin(phi), sqrt(max(0.0, 1.0 - u1)));
}

float G1(float cosT, float alpha)
{
    float c2 = cosT * cosT;
    float tan2 = (1.0 - c2) / max(c2, 1.0e-8);
    return 2.0 / (1.0 + sqrt(1.0 + alpha * alpha * tan2));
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
    float m = 1.0 - saturate(c);
    float m2 = m * m;
    return f0 + (1.0 - f0) * (m2 * m2 * m);
}

// Unpolarized dielectric Fresnel. eta = n_transmitted / n_incident; 1 at total internal reflection.
float fresnelDielectric(float cosi, float eta)
{
    float s2 = (1.0 - cosi * cosi) / (eta * eta);
    if (s2 >= 1.0)
        return 1.0;
    float cost = sqrt(1.0 - s2);
    float rs = (cosi - eta * cost) / (cosi + eta * cost);
    float rp = (eta * cosi - cost) / (eta * cosi + cost);
    return 0.5 * (rs * rs + rp * rp);
}

#include "spectral.slang"

void basis(float3 n, out float3 t, out float3 b)
{
    float3 a = abs(n.x) > 0.9 ? float3(0, 1, 0) : float3(1, 0, 0);
    b = normalize(cross(n, a));
    t = cross(b, n);
}

// Visible-normal sampling of Anisotropic GGX (Heitz 2018) in the local frame (z = normal), wo.z > 0.
float3 sampleVndfAniso(float3 wo, float ax, float ay, float u1, float u2)
{
    float3 vh = normalize(float3(ax * wo.x, ay * wo.y, wo.z));
    float lensq = vh.x * vh.x + vh.y * vh.y;
    float3 t1 = lensq > 0.0 ? float3(-vh.y, vh.x, 0.0) * rsqrt(lensq) : float3(1, 0, 0);
    float3 t2 = cross(vh, t1);
    float r = sqrt(u1);
    float phi = 2.0 * PI * u2;
    float a = r * cos(phi);
    float b = r * sin(phi);
    float s = 0.5 * (1.0 + vh.z);
    b = (1.0 - s) * sqrt(1.0 - a * a) + s * b;
    float3 nh = a * t1 + b * t2 + sqrt(max(0.0, 1.0 - a * a - b * b)) * vh;
    return normalize(float3(ax * nh.x, ay * nh.y, max(0.0, nh.z)));
}

float3 sampleVndf(float3 wo, float alpha, float u1, float u2)
{
    return sampleVndfAniso(wo, alpha, alpha, u1, u2);
}



float lum(float3 c) { return dot(c, float3(0.2126, 0.7152, 0.0722)); }

// Light linking: per instance, after the light table, a pair of masks: the lights that shine on it and the
// group it emits as when it is an area light. A light reaches an instance when their masks share a bit.
// The albedo tables (crates/verion-gpu/tables) follow the light table in `lights`, then the link masks and IES profiles.
// They are read from the buffer, not declared as `static const` arrays: those become per-thread local memory, and the
// driver reserves it for every thread that can be resident (about 3 GB on an RTX 3080).
static const uint ALBEDO_GGX = 0;
static const uint ALBEDO_SHEEN = GGX_ALBEDO_N * GGX_ALBEDO_N;
static const uint ALBEDO_DIEL = ALBEDO_SHEEN + SHEEN_ALBEDO_N * SHEEN_ALBEDO_N;
static const uint ALBEDO_WORDS = ALBEDO_DIEL + DIEL_ALBEDO_N * DIEL_ALBEDO_N * DIEL_ALBEDO_N_IOR * 2;
float albedoAt(uint i) { return asfloat(lights[params[5] * 20 + i]); }

uint recvMask(uint inst) { return lights[params[5] * 20 + ALBEDO_WORDS + 2 * inst]; }
uint emitMask(uint inst) { return lights[params[5] * 20 + ALBEDO_WORDS + 2 * inst + 1]; }

// Unpacks `(group, cosHalf)` from `emitters[e + 15]`.
uint emitterLightGroup(float packed) { return uint(floor(max(packed, 0.0) * 0.5)) & 7u; }
float emitterSpreadCos(float packed) { return packed - float(emitterLightGroup(packed) * 2u); }

// Energy-conserving directional spread falloff for area light triangles (`cosHalf <= 0` = hemisphere).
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

void addLightGroup(uint pixel, uint group, float3 rad)
{
    if (any(isnan(rad)) || any(isinf(rad)))
        return;
    uint o = LIGHTING_STRIDE * pixel + 65u + (group & 7u) * 3u;
    lighting[o] += rad.x;
    lighting[o + 1u] += rad.y;
    lighting[o + 2u] += rad.z;
}

// IES profile at word offset `po` of `lights`: nine frame floats (rows x, y, z of the light's world
// frame), then 361 horizontal rows of 181 vertical samples at one degree. `d` points from the light.
float iesFactor(uint po, float3 d)
{
    float3 l = float3(dot(d, float3(asfloat(lights[po]), asfloat(lights[po + 1]), asfloat(lights[po + 2]))),
                      dot(d, float3(asfloat(lights[po + 3]), asfloat(lights[po + 4]), asfloat(lights[po + 5]))),
                      dot(d, float3(asfloat(lights[po + 6]), asfloat(lights[po + 7]), asfloat(lights[po + 8]))));
    float th = degrees(acos(clamp(-l.z, -1.0, 1.0)));
    float ph = (abs(l.x) + abs(l.y) > 1.0e-7) ? degrees(atan2(l.y, l.x)) : 0.0;
    if (ph < 0.0)
        ph += 360.0;
    uint i = min(uint(th), 179u);
    uint j = min(uint(ph), 359u);
    float ft = th - float(i);
    float fp = ph - float(j);
    uint t = po + 9;
    float a0 = lerp(asfloat(lights[t + j * 181 + i]), asfloat(lights[t + j * 181 + i + 1]), ft);
    float a1 = lerp(asfloat(lights[t + (j + 1) * 181 + i]), asfloat(lights[t + (j + 1) * 181 + i + 1]), ft);
    return lerp(a0, a1, fp);
}

// Adds one light's potential diffuse `u` and specular `s` (unshadowed, without cos), its direction `wi`,
// whether it reaches the point (`lit`) and the diffuse response `r` to its slot.
void addSlot(uint pixel, uint slot, float3 u, float3 s, float3 wi, float lit, float r)
{
    if (any(isnan(u)) || any(isinf(u)) || any(isnan(s)) || any(isinf(s)))
        return; // one bad sample must not poison the running sum
    uint o = LIGHTING_STRIDE * pixel + 17 + SLOT_WORDS * slot;
    float w = lum(u);
    float wd = w + lum(s);
    lighting[o] += u.x;
    lighting[o + 1] += u.y;
    lighting[o + 2] += u.z;
    lighting[o + 3] += w;
    lighting[o + 4] += w * r;
    lighting[o + 5] += s.x;
    lighting[o + 6] += s.y;
    lighting[o + 7] += s.z;
    lighting[o + 8] += wd * wi.x;
    lighting[o + 9] += wd * wi.y;
    lighting[o + 10] += wd * wi.z;
    lighting[o + 11] += wd * lit;
}

float3 envTexel(uint i, uint j)
{
    uint o = 3 * (j * params[24] + i);
    return float3(envPixels[o], envPixels[o + 1], envPixels[o + 2]);
}

// +y is up and the image center faces -z.
void envCoords(float3 d, out uint i, out uint j)
{
    uint w = params[24];
    uint h = params[25];
    float u = atan2(d.x, -d.z) * (0.5 / PI) + 0.5;
    float v = acos(clamp(d.y, -1.0, 1.0)) / PI;
    i = min(uint(u * w), w - 1);
    j = min(uint(v * h), h - 1);
}

float3 envRadiance(float3 d)
{
    uint i, j;
    envCoords(d, i, j);
    return envTexel(i, j);
}

// Smooth wrap-U / clamp-V bilinear HDRI lookup for direct camera background rays (`depth == 0`)
// so environment skies show zero texel blockiness while NEE/MIS keeps piecewise-constant parity.
float3 envRadianceBilinear(float3 d)
{
    uint w = params[24];
    uint h = params[25];
    float u = atan2(d.x, -d.z) * (0.5 / PI) + 0.5;
    float v = acos(clamp(d.y, -1.0, 1.0)) / PI;
    float fx = u * float(w) - 0.5;
    float fy = clamp(v * float(h) - 0.5, 0.0, float(h - 1u));
    int i0 = int(floor(fx));
    int j0 = int(floor(fy));
    float tx = fx - float(i0);
    float ty = fy - float(j0);
    uint x0 = uint((i0 % int(w) + int(w)) % int(w));
    uint x1 = (x0 + 1u) % w;
    uint y0 = uint(clamp(j0, 0, int(h - 1u)));
    uint y1 = min(y0 + 1u, h - 1u);
    float3 c00 = envTexel(x0, y0);
    float3 c10 = envTexel(x1, y0);
    float3 c01 = envTexel(x0, y1);
    float3 c11 = envTexel(x1, y1);
    return lerp(lerp(c00, c10, tx), lerp(c01, c11, tx), ty);
}

// Solid-angle density of sampling direction d: the sin(theta) of the lat-long Jacobian cancels
// against the sin(theta) weight of the distribution.
float envPdf(float3 d)
{
    uint i, j;
    envCoords(d, i, j);
    return lum(envTexel(i, j)) * pf(26);
}

uint sampleAlias(StructuredBuffer<float> table, uint base, uint n, float u)
{
    float x = u * float(n);
    uint i = min(uint(x), n - 1u);
    float f = x - float(i);
    return f < table[base + 2u * i] ? i : asuint(table[base + 2u * i + 1u]);
}

float3 envSample(float u1, float u2, float u3, float u4, out float pdf, out float3 le)
{
    uint w = params[24];
    uint h = params[25];
    uint j = sampleAlias(envMarginal, 0u, h, u1);
    uint i = sampleAlias(envCond, j * w * 2u, w, u2);
    float phi = ((i + u3) / w - 0.5) * 2.0 * PI;
    float theta = ((j + u4) / h) * PI;
    float st = sin(theta);
    le = envTexel(i, j);
    pdf = lum(le) * pf(26);
    return float3(st * sin(phi), cos(theta), -st * cos(phi));
}


// Repeat-wrapped hardware trilinear lookup. `footprint` is the width of the ray cone in uv units.
float3 sampleTexture(uint tex, float2 uv, float footprint)
{
    uint ti = tex * 4u;
    uint w = texInfo[ti + 1u];
    uint h = texInfo[ti + 2u];
    uint levels = texInfo[ti + 3u];
    float lod = clamp(log2(max(footprint * float(max(w, h)), 1.0e-8)), 0.0, float(levels - 1u));
    return texHeap.textures[NonUniformResourceIndex(tex)].SampleLevel(texHeap.linearSampler, uv, lod).rgb;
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
    float eta;  // relative index n_transmitted / n_incident on the viewer's side
    float fSel; // chance the dielectric base lobe reflects specularly
    float fSelEval; // multiscatter-aware dielectric specular energy share (equals fSel when multiscatter is off)
    float tComp; // multiple-scattering compensation of rough transmission (1 = off)
    float coat;      // clear coat strength, 0 = none
    float coatAlpha; // GGX alpha of the coat
    float3 sheenColor;
    float sheenAlpha;
    float sheenP;    // chance the sampler takes the sheen lobe: max(sheenColor) * E(view); the base keeps 1 - sheenP
    float coatP;     // chance the sampler takes the coat lobe: coat * Fresnel at the view angle; the base keeps 1 - coatP
    float coatAtten; // multiscatter-aware coat attenuation of the base (equals coatP when multiscatter is off)
    float iridescence;          // thin-film blend weight in [0, 1] (KHR_materials_iridescence)
    float iridescenceIor;       // thin-film refractive index (>= 1.0)
    float iridescenceThickness; // thin-film thickness in nm
};

struct Lobes
{
    float3 diffuse;
    float3 specular;
};

// Single-scattering GGX directional albedo E(cos wo, alpha) for F = 1, bilinear in the generated
// table (indexed by sqrt(alpha) and cos wo).
float ggxAlbedo(float cosO, float alpha)
{
    float x = saturate(cosO) * (GGX_ALBEDO_N - 1);
    float y = saturate(sqrt(alpha)) * (GGX_ALBEDO_N - 1);
    uint x0 = min(uint(x), GGX_ALBEDO_N - 2);
    uint y0 = min(uint(y), GGX_ALBEDO_N - 2);
    float fx = x - x0;
    float fy = y - y0;
    float a = lerp(albedoAt(ALBEDO_GGX + y0 * GGX_ALBEDO_N + x0), albedoAt(ALBEDO_GGX + y0 * GGX_ALBEDO_N + x0 + 1), fx);
    float b = lerp(albedoAt(ALBEDO_GGX + (y0 + 1) * GGX_ALBEDO_N + x0), albedoAt(ALBEDO_GGX + (y0 + 1) * GGX_ALBEDO_N + x0 + 1), fx);
    return lerp(a, b, fy);
}

// Energy a rough metal's single-scattering GGX loses to light that bounces between microfacets:
// the specular lobe is scaled by 1 + F0 * (1 / E(cos wo) - 1), which restores a white furnace to 1
// for F = 1 (Fdez-Aguera 2019). Depends on the view direction only, so it is not reciprocal.
// 1 when the compensation is off.
float3 multiscatterFactor(Surface s, float cosO)
{
    if (params[29] == 0)
        return float3(1.0);
    float aEff = sqrt(0.5 * (s.alphaX * s.alphaX + s.alphaY * s.alphaY));
    return 1.0 + s.albedo * (1.0 / max(ggxAlbedo(cosO, aEff), 0.05) - 1.0);
}

// Single-scattering albedo of a rough dielectric interface (reflection plus transmission), trilinear in
// the generated table over (cos wo, roughness, ior), for a path entering (`outside`) or leaving the medium.
float dielectricAlbedo(float cosO, float rough, float ior, bool outside)
{
    float x = saturate(cosO) * (DIEL_ALBEDO_N - 1);
    float y = saturate(rough) * (DIEL_ALBEDO_N - 1);
    float z = clamp((ior - 1.0) * 4.0, 0.0, float(DIEL_ALBEDO_N_IOR - 1) - 1.0e-3);
    uint x0 = min(uint(x), DIEL_ALBEDO_N - 2);
    uint y0 = min(uint(y), DIEL_ALBEDO_N - 2);
    uint z0 = uint(z);
    float fx = x - x0;
    float fy = y - y0;
    float fz = z - z0;
    uint base = (outside ? 0 : DIEL_ALBEDO_N_IOR) * DIEL_ALBEDO_N * DIEL_ALBEDO_N;
    float c[2];
    for (uint k = 0; k < 2; k++)
    {
        uint o = base + ((z0 + k) * DIEL_ALBEDO_N + y0) * DIEL_ALBEDO_N + x0;
        float a = lerp(albedoAt(ALBEDO_DIEL + o), albedoAt(ALBEDO_DIEL + o + 1), fx);
        float b = lerp(albedoAt(ALBEDO_DIEL + o + DIEL_ALBEDO_N), albedoAt(ALBEDO_DIEL + o + DIEL_ALBEDO_N + 1), fx);
        c[k] = lerp(a, b, fy);
    }
    return lerp(c[0], c[1], fz);
}

// Directional albedo of the sheen lobe (color 1), bilinear in the generated table (r, cos wo).
float sheenAlbedo(float cosO, float r)
{
    float x = saturate(cosO) * (SHEEN_ALBEDO_N - 1);
    float y = saturate(r) * (SHEEN_ALBEDO_N - 1);
    uint x0 = min(uint(x), SHEEN_ALBEDO_N - 2);
    uint y0 = min(uint(y), SHEEN_ALBEDO_N - 2);
    float fx = x - x0;
    float fy = y - y0;
    float a = lerp(albedoAt(ALBEDO_SHEEN + y0 * SHEEN_ALBEDO_N + x0), albedoAt(ALBEDO_SHEEN + y0 * SHEEN_ALBEDO_N + x0 + 1), fx);
    float b = lerp(albedoAt(ALBEDO_SHEEN + (y0 + 1) * SHEEN_ALBEDO_N + x0), albedoAt(ALBEDO_SHEEN + (y0 + 1) * SHEEN_ALBEDO_N + x0 + 1), fx);
    return lerp(a, b, fy);
}

// Sheen BRDF times cos(wi): the Charlie distribution (Estevez and Kulla) with the Neubelt visibility,
// as in KHR_materials_sheen. Color is the caller's.
float sheenCore(float woz, float wiz, float hz, float alpha)
{
    float sinH = sqrt(max(1.0 - hz * hz, 0.0));
    float d = (2.0 + 1.0 / alpha) * pow(sinH, 1.0 / alpha) / (2.0 * PI);
    float v = 1.0 / (4.0 * (wiz + woz - wiz * woz));
    return d * v * wiz;
}

// f * cos(wi) of the reflective lobes, split into the diffuse base and the specular lobes.
// Rough transmission is not included.
Lobes evalLobes(Surface s, float3 woL, float3 wiL)
{
    float3 hh = normalize(woL + wiL);
    float woh = max(dot(woL, hh), 0.0);
    // The cosine cancels against the 1 / (4 cos wi cos wo) of the microfacet BRDF.
    float core = layeredBsdfCompiled
        ? (DAniso(hh, s.alphaX, s.alphaY) * G1Aniso(woL, s.alphaX, s.alphaY) * G1Aniso(wiL, s.alphaX, s.alphaY) / (4.0 * woL.z))
        : (D(hh.z, s.alpha) * G1(woL.z, s.alpha) * G1(wiL.z, s.alpha) / (4.0 * woL.z));
    float t = transmissionCompiled ? s.transmission : 0.0;
    float3 fMetal = schlick(s.albedo, woh);
    float3 fDielOpaque = float3(fresnelDielectric(woh, s.ior));
    float3 fDielTrans = transmissionCompiled ? float3(fresnelDielectric(woh, s.eta)) : fDielOpaque;
    if (layeredBsdfCompiled && s.iridescence > 0.0)
    {
        float3 fIrid = evalThinFilmFresnelRgb(woh, s.iridescenceIor, s.iridescenceThickness, s.ior, s.metallic, s.albedo);
        fMetal = lerp(fMetal, fIrid, s.iridescence);
        fDielOpaque = lerp(fDielOpaque, fIrid, s.iridescence);
        fDielTrans = lerp(fDielTrans, fIrid, s.iridescence);
    }
    Lobes l;
    l.specular = s.metallic * fMetal * multiscatterFactor(s, woL.z) * core
        + (1.0 - s.metallic) * (t * fDielTrans * s.tComp + (1.0 - t) * fDielOpaque) * core;
    l.diffuse = (1.0 - s.metallic) * (1.0 - t) * (1.0 - s.fSelEval) * s.albedo * (wiL.z / PI);
    // Layers, outermost last: base, sheen scaled so the pair keeps energy, then the coat.
    if (layeredBsdfCompiled && s.sheenP > 0.0)
    {
        l.specular = (1.0 - s.sheenP) * l.specular + s.sheenColor * sheenCore(woL.z, wiL.z, hh.z, s.sheenAlpha);
        l.diffuse *= 1.0 - s.sheenP;
    }
    if (layeredBsdfCompiled && s.coat > 0.0)
    {
        // Clear coat (IOR 1.5): energy-conserving base attenuation (`coatAtten`) plus GGX coat lobe.
        float coreC = D(hh.z, s.coatAlpha) * G1(woL.z, s.coatAlpha) * G1(wiL.z, s.coatAlpha) / (4.0 * woL.z);
        l.specular = (1.0 - s.coatAtten) * l.specular + s.coat * fresnelDielectric(woh, 1.5) * coreC;
        l.diffuse *= 1.0 - s.coatAtten;
    }
    return l;
}

// Walter et al. (2007) rough dielectric microfacet BTDF * |wiL.z| with adjoint radiance scaling
// (1/eta)^2 for delta-light NEE when `wiL.z < 0` (backlit frosted glass, jade, lamp shades).
float3 evalTransmissive(Surface s, float3 woL, float3 wiL)
{
    if (!transmissionCompiled || s.transmission <= 0.0 || s.metallic >= 1.0 || s.alpha < 0.002 || wiL.z >= 0.0)
        return float3(0.0);
    if (abs(s.eta - 1.0) < 1.0e-4)
        return float3(0.0);
    float3 ht = -(woL + s.eta * wiL);
    float hLen2 = dot(ht, ht);
    if (hLen2 < 1.0e-12)
        return float3(0.0);
    ht *= rsqrt(hLen2);
    if (ht.z < 0.0)
        ht = -ht;
    float vh = dot(woL, ht);
    float lh = dot(wiL, ht);
    if (vh <= 0.0 || lh >= 0.0)
        return float3(0.0);
    float denom = vh + s.eta * lh;
    float denom2 = denom * denom;
    if (denom2 < 1.0e-6)
        return float3(0.0);
    float F = fresnelDielectric(vh, s.eta);
    float dg = layeredBsdfCompiled
        ? (DAniso(ht, s.alphaX, s.alphaY) * G1Aniso(woL, s.alphaX, s.alphaY) * G1Aniso(wiL, s.alphaX, s.alphaY))
        : (D(ht.z, s.alpha) * G1(woL.z, s.alpha) * G1(abs(wiL.z), s.alpha));
    float btdfCos = (vh * abs(lh) / max(woL.z, 1.0e-4)) * ((1.0 - F) * dg) / denom2;
    float layerAtten = (1.0 - s.metallic) * s.transmission
        * (layeredBsdfCompiled ? ((1.0 - s.sheenP) * (1.0 - s.coatAtten)) : 1.0);
    return s.albedo * (layerAtten * s.tComp * btdfCos);
}

float3 evalReflective(Surface s, float3 woL, float3 wiL)
{
    Lobes l = evalLobes(s, woL, wiL);
    return l.specular + l.diffuse;
}

// Radiance split by what produced it (REQ-STY-006). Indirect light is filed under the lobe the
// path took at its first bounce; `total` is the beauty and is the sum of the parts.
struct Parts
{
    float3 total;
    float3 directDiffuse;
    float3 indirectDiffuse;
    float3 specular;
    float3 transmission;
    float3 emission;

    // Light reached by emission or the sky: seen directly, or through the first bounce's lobe.
    [mutating] void add(uint depth, uint cls, float3 c)
    {
        c = clampIndirect(depth, c);
        total += c;
        if (lightingCompiled)
            file(depth, cls, c);
    }

    // Next-event estimate with its diffuse and specular halves (c is their sum).
    [mutating] void addLight(uint depth, uint cls, float3 c, float3 cd, float3 cs)
    {
        if (depth > 0)
        {
            float3 clamped = clampIndirect(depth, c);
            total += clamped;
            if (lightingCompiled)
                file(depth, cls, clamped);
        }
        else
        {
            total += c;
            if (lightingCompiled)
            {
                directDiffuse += cd;
                specular += cs;
            }
        }
    }

    [mutating] void file(uint depth, uint cls, float3 c)
    {
        if (depth == 0)
            emission += c;
        else if (cls == 0)
            indirectDiffuse += c;
        else if (cls == 1)
            specular += c;
        else
            transmission += c;
    }
};

// Density of choosing wiL through the reflective lobes of the sampler below. Used for MIS only:
// NEE and BSDF sampling share this function, so an approximate value still gives an unbiased image.
float reflectivePdf(Surface s, float3 woL, float3 wiL)
{
    float3 hh = normalize(woL + wiL);
    float woh = max(dot(woL, hh), 0.0);
    float spec = layeredBsdfCompiled
        ? (G1Aniso(woL, s.alphaX, s.alphaY) * DAniso(hh, s.alphaX, s.alphaY) / (4.0 * woL.z))
        : (G1(woL.z, s.alpha) * D(hh.z, s.alpha) / (4.0 * woL.z));
    float t = transmissionCompiled ? s.transmission : 0.0;
    float pSpec = s.metallic + (1.0 - s.metallic) * (t * (transmissionCompiled ? fresnelDielectric(woh, s.eta) : 0.0) + (1.0 - t) * s.fSel);
    float pDiff = (1.0 - s.metallic) * (1.0 - t) * (1.0 - s.fSel) * wiL.z / PI;
    float q = pSpec * spec + pDiff;
    if (layeredBsdfCompiled && s.sheenP > 0.0)
        q = (1.0 - s.sheenP) * q + s.sheenP * wiL.z / PI; // the sheen lobe is sampled by cosine
    if (layeredBsdfCompiled && s.coat > 0.0)
    {
        float specC = G1(woL.z, s.coatAlpha) * D(hh.z, s.coatAlpha) / (4.0 * woL.z);
        q = (1.0 - s.coatP) * q + s.coatP * specC;
    }
    return q;
}

// Opacity of the triangle `prim` of instance `instIdx` at barycentrics `bary` (weights of vertices 1 and 2): the
// material factor times the opacity texture's red channel at the hit's UV (finest level, so a cutout stays sharp).
float opacityAt(uint instIdx, uint prim, float2 bary)
{
    uint mi = instances[instIdx * 16 + 2] * 56;
    float op = materials[mi + 22];
    uint tex = uint(materials[mi + 23]);
    if (tex > 0 && op > 0.0)
    {
        uint tri = instances[instIdx * 16 + 1] + 3 * prim;
        uint vo = instances[instIdx * 16];
        float2 uv0 = float2(uvs[8 * (indices[tri] + vo)], uvs[8 * (indices[tri] + vo) + 1]);
        float2 uv1 = float2(uvs[8 * (indices[tri + 1] + vo)], uvs[8 * (indices[tri + 1] + vo) + 1]);
        float2 uv2 = float2(uvs[8 * (indices[tri + 2] + vo)], uvs[8 * (indices[tri + 2] + vo) + 1]);
        op *= sampleTexture(tex - 1, uv0 + bary.x * (uv1 - uv0) + bary.y * (uv2 - uv0), 0.0).x;
    }
    return op;
}

// Shadow ray. A translucent occluder (opacity < 1) stops it with chance `opacity`; the roll is a hash of
// the ray, so it needs no random stream and differs between samples because the ray does.
bool occluded(float3 o, float3 d, float tmax)
{
    if (!alphaCompiled || params[81] == 0)
    {
        RayDesc ray;
        ray.Origin = o;
        ray.Direction = d;
        ray.TMin = 0.0;
        ray.TMax = tmax;
        RayQuery<RAY_FLAG_FORCE_OPAQUE | RAY_FLAG_ACCEPT_FIRST_HIT_AND_END_SEARCH> q;
        q.TraceRayInline(scene, 0, 0x10, ray);
        while (q.Proceed()) { }
        return q.CommittedStatus() == COMMITTED_TRIANGLE_HIT;
    }
    for (uint layer = 0; layer < 8; layer++)
    {
        RayDesc ray;
        ray.Origin = o;
        ray.Direction = d;
        ray.TMin = 0.0;
        ray.TMax = tmax;
        RayQuery<RAY_FLAG_FORCE_OPAQUE> q;
        q.TraceRayInline(scene, 0, 0x10, ray);
        while (q.Proceed()) { }
        if (q.CommittedStatus() != COMMITTED_TRIANGLE_HIT)
            return false;
        float opacity = opacityAt(q.CommittedInstanceIndex(), q.CommittedPrimitiveIndex(), q.CommittedTriangleBarycentrics());
        if (opacity >= 1.0)
            return true;
        uint h = asuint(o.x) * 73856093u ^ asuint(o.y) * 19349663u ^ asuint(o.z) * 83492791u
            ^ asuint(d.x) * 2654435761u ^ asuint(d.y) * 40503u ^ asuint(d.z) * 2246822519u ^ layer * 3266489917u;
        h ^= h >> 16;
        h *= 0x7feb352du;
        h ^= h >> 15;
        h *= 0x846ca68bu;
        h ^= h >> 16;
        if (float(h >> 8) * (1.0 / 16777216.0) < opacity)
            return true;
        float adv = q.CommittedRayT() + 1.0e-4;
        o += d * adv;
        tmax -= adv;
        if (tmax <= 0.0)
            return false;
    }
    return true;
}

// Colored shadow transmittance supporting both stochastic opacity cutouts AND Cycles-style
// Transparent Shadows (`matFlags & 4u`, colored Fresnel transmission through thin glass panes).
float3 shadowTransmittance(float3 o, float3 d, float tmax)
{
    if (!alphaCompiled || params[81] == 0)
    {
        RayDesc ray;
        ray.Origin = o;
        ray.Direction = d;
        ray.TMin = 0.0;
        ray.TMax = tmax;
        RayQuery<RAY_FLAG_FORCE_OPAQUE | RAY_FLAG_ACCEPT_FIRST_HIT_AND_END_SEARCH> q;
        q.TraceRayInline(scene, 0, 0x10, ray);
        while (q.Proceed()) { }
        return q.CommittedStatus() == COMMITTED_TRIANGLE_HIT ? float3(0.0) : float3(1.0);
    }
    float3 tr = float3(1.0);
    for (uint layer = 0u; layer < 8u; layer++)
    {
        RayDesc ray;
        ray.Origin = o;
        ray.Direction = d;
        ray.TMin = 0.0;
        ray.TMax = tmax;
        RayQuery<RAY_FLAG_FORCE_OPAQUE> q;
        q.TraceRayInline(scene, 0, 0x10, ray);
        while (q.Proceed()) { }
        if (q.CommittedStatus() != COMMITTED_TRIANGLE_HIT)
            return tr;
        uint hitInst = q.CommittedInstanceIndex();
        uint hitPrim = q.CommittedPrimitiveIndex();
        float2 bary = q.CommittedTriangleBarycentrics();
        uint mi = instances[hitInst * 16u + 2u] * 56u;
        uint matFlags = asuint(materials[mi + 35u]);
        float trans = transmissionCompiled ? materials[mi + 8u] : 0.0;
        float metallic = materials[mi + 6u];
        if (transmissionCompiled && (matFlags & 4u) != 0u && trans > 0.0 && metallic < 1.0)
        {
            // Thin glass Transparent Shadow: attenuate by base color and Fresnel transmission.
            float3 glassTint = float3(materials[mi], materials[mi + 1u], materials[mi + 2u]);
            float ior = max(materials[mi + 9u], 1.0);
            float3 nTri = triOutwardNormal(hitInst, hitPrim);
            float cosN = max(abs(dot(nTri, d)), 0.05);
            float F = fresnelDielectric(cosN, ior);
            tr *= glassTint * (trans * (1.0 - metallic) * (1.0 - F));
            if (max(tr.x, max(tr.y, tr.z)) <= 1.0e-3)
                return float3(0.0);
        }
        else
        {
            float opacity = opacityAt(hitInst, hitPrim, bary);
            if (opacity >= 1.0)
                return float3(0.0);
            uint h = asuint(o.x) * 73856093u ^ asuint(o.y) * 19349663u ^ asuint(o.z) * 83492791u
                ^ asuint(d.x) * 2654435761u ^ asuint(d.y) * 40503u ^ asuint(d.z) * 2246822519u ^ layer * 3266489917u;
            h ^= h >> 16u;
            h *= 0x7feb352du;
            h ^= h >> 15u;
            h *= 0x846ca68bu;
            h ^= h >> 16u;
            if (float(h >> 8u) * (1.0 / 16777216.0) < opacity)
                return float3(0.0);
        }
        float adv = q.CommittedRayT() + 1.0e-4;
        o += d * adv;
        tmax -= adv;
        if (tmax <= 0.0)
            return tr;
    }
    return float3(0.0);
}

// Compact 16-bit octahedral unit normal encoding so Light Tree MIS PDF evaluation on the next
// bounce uses the exact bit-identical normal as Light Tree sampling at the previous bounce.
uint packOct16(float3 n)
{
    float inv = 1.0 / max(abs(n.x) + abs(n.y) + abs(n.z), 1.0e-8);
    float2 p = n.xy * inv;
    if (n.z < 0.0)
    {
        float2 s = float2(p.x >= 0.0 ? 1.0 : -1.0, p.y >= 0.0 ? 1.0 : -1.0);
        p = (1.0 - abs(p.yx)) * s;
    }
    int ix = int(round(clamp(p.x, -1.0, 1.0) * 32767.0));
    int iy = int(round(clamp(p.y, -1.0, 1.0) * 32767.0));
    return (uint(ix + 32767) & 0xFFFFu) | ((uint(iy + 32767) & 0xFFFFu) << 16u);
}

float3 unpackOct16(uint packed)
{
    float x = (float(int(packed & 0xFFFFu) - 32767)) * (1.0 / 32767.0);
    float y = (float(int((packed >> 16u) & 0xFFFFu) - 32767)) * (1.0 / 32767.0);
    float3 n = float3(x, y, 1.0 - abs(x) - abs(y));
    if (n.z < 0.0)
    {
        float2 s = float2(n.x >= 0.0 ? 1.0 : -1.0, n.y >= 0.0 ? 1.0 : -1.0);
        n.xy = (1.0 - abs(n.yx)) * s;
    }
    return normalize(n);
}

uint packUnorm2x16(float a, float b)
{
    uint ia = uint(round(saturate(a) * 65535.0));
    uint ib = uint(round(saturate(b) * 65535.0));
    return (ia & 0xFFFFu) | ((ib & 0xFFFFu) << 16u);
}

float2 unpackUnorm2x16(uint packed)
{
    return float2(float(packed & 0xFFFFu), float((packed >> 16u) & 0xFFFFu)) * (1.0 / 65535.0);
}

// SAOH Spatial Light Tree (Conty Estevez & Kulla 2018), packed in `emitCdf` starting at
// `2 * emitterCount` (16 floats/node), followed by `emitterCount` 32-bit root-to-leaf trails.
static const uint LT_NODE_WORDS = 16u;
static const uint LT_LEAF_SENTINEL = 0x80000000u;
static const uint LT_ANALYTIC_TAG = 0x80000000u;
static const uint LT_FLAG_OMNI = 1u;
static const uint LT_FLAG_TWO_SIDED = 2u;

float lightTreeImportance(uint treeBase, uint nodeIdx, float3 p, float3 n, bool isTransmissive)
{
    uint o = treeBase + nodeIdx * LT_NODE_WORDS;
    float3 bmin = float3(emitCdf[o], emitCdf[o + 1u], emitCdf[o + 2u]);
    float energy = emitCdf[o + 3u];
    float3 bmax = float3(emitCdf[o + 4u], emitCdf[o + 5u], emitCdf[o + 6u]);
    float cosThetaO = emitCdf[o + 7u];
    float3 axis = float3(emitCdf[o + 8u], emitCdf[o + 9u], emitCdf[o + 10u]);
    float cosThetaE = emitCdf[o + 11u];
    uint flags = asuint(emitCdf[o + 14u]);
    float sinThetaO = emitCdf[o + 15u];

    if (energy <= 0.0)
        return 0.0;
    float3 c = 0.5 * (bmin + bmax);
    float3 ext = 0.5 * (bmax - bmin);
    float r = length(ext) * 1.002 + 1.0e-4;
    float3 dvec = c - p;
    float dist2 = dot(dvec, dvec);
    float dist = sqrt(max(dist2, 1.0e-12));
    float invDist = 1.0 / dist;
    float3 ddir = dvec * invDist;
    float dMin2 = max(dist2, r * r);

    float sinU = 1.0;
    float cosU = 0.0;
    if (dist > r)
    {
        sinU = min(r * invDist, 1.0);
        cosU = sqrt(max(0.0, 1.0 - sinU * sinU));
    }

    float cosIPrime = 1.0;
    if (!isTransmissive && dist > r)
    {
        float cosI = clamp(dot(n, ddir), -1.0, 1.0);
        if (cosI < cosU)
        {
            float sinI = sqrt(max(0.0, 1.0 - cosI * cosI));
            cosIPrime = max(cosI * cosU + sinI * sinU, 0.0);
        }
    }
    if (cosIPrime <= 0.0)
        return 0.0;

    float emitFactor = 1.0;
    if ((flags & LT_FLAG_OMNI) == 0u && dist > r)
    {
        float cosT = ((flags & LT_FLAG_TWO_SIDED) != 0u)
            ? clamp(abs(dot(axis, ddir)), 0.0, 1.0)
            : clamp(-dot(axis, ddir), -1.0, 1.0);
        float cosT1 = 1.0;
        float sinT1 = 0.0;
        if (cosT < cosU)
        {
            float sinT = sqrt(max(0.0, 1.0 - cosT * cosT));
            cosT1 = clamp(cosT * cosU + sinT * sinU, -1.0, 1.0);
            sinT1 = sqrt(max(0.0, 1.0 - cosT1 * cosT1));
        }
        float cosTPrime = 1.0;
        if (cosT1 < cosThetaO)
            cosTPrime = clamp(cosT1 * cosThetaO + sinT1 * sinThetaO, -1.0, 1.0);
        if (cosTPrime <= cosThetaE)
            return 0.0;
        emitFactor = max(cosTPrime, 1.0e-4);
    }
    return energy * cosIPrime * emitFactor / dMin2;
}

bool lightTreeSample(uint treeBase, float3 p, float3 n, bool isTransmissive, float u, out uint taggedId, out float pdf)
{
    uint node = 0u;
    pdf = 1.0;
    taggedId = 0u;
    for (uint step = 0u; step < 34u; step++)
    {
        uint o = treeBase + node * LT_NODE_WORDS;
        uint rightOrLeaf = asuint(emitCdf[o + 13u]);
        if ((rightOrLeaf & LT_LEAF_SENTINEL) != 0u)
        {
            float imp = lightTreeImportance(treeBase, node, p, n, isTransmissive);
            if (imp <= 0.0)
                return false;
            taggedId = asuint(emitCdf[o + 12u]);
            return true;
        }
        uint left = asuint(emitCdf[o + 12u]);
        uint right = rightOrLeaf;
        float wl = lightTreeImportance(treeBase, left, p, n, isTransmissive);
        float wr = lightTreeImportance(treeBase, right, p, n, isTransmissive);
        float sum = wl + wr;
        if (sum <= 0.0)
            return false;
        float pl = wl / sum;
        if (u < pl)
        {
            u = min(u / max(pl, 1.0e-12), 0.999999);
            pdf *= pl;
            node = left;
        }
        else
        {
            u = min((u - pl) / max(1.0 - pl, 1.0e-12), 0.999999);
            pdf *= (1.0 - pl);
            node = right;
        }
    }
    return false;
}

float lightTreePdf(uint triIdx, float3 p, float3 n, bool isTransmissive)
{
    uint emitterCount = params[23];
    uint treeNodes = params[111];
    if (treeNodes == 0u || triIdx >= emitterCount)
        return 0.0;
    uint treeBase = 2u * emitterCount;
    uint trailBase = treeBase + treeNodes * LT_NODE_WORDS;
    uint trail = asuint(emitCdf[trailBase + triIdx]);
    uint node = 0u;
    float pdf = 1.0;
    for (uint step = 0u; step < 34u; step++)
    {
        uint o = treeBase + node * LT_NODE_WORDS;
        uint rightOrLeaf = asuint(emitCdf[o + 13u]);
        if ((rightOrLeaf & LT_LEAF_SENTINEL) != 0u)
            return pdf;
        uint left = asuint(emitCdf[o + 12u]);
        uint right = rightOrLeaf;
        float wl = lightTreeImportance(treeBase, left, p, n, isTransmissive);
        float wr = lightTreeImportance(treeBase, right, p, n, isTransmissive);
        float sum = wl + wr;
        if (sum <= 0.0)
            return 0.0;
        bool goRight = (trail & 1u) != 0u;
        trail >>= 1u;
        if (goRight)
        {
            pdf *= wr / sum;
            node = right;
        }
        else
        {
            pdf *= wl / sum;
            node = left;
        }
    }
    return 0.0;
}

struct ShadowRay
{
    bool valid;
    float3 org;
    float tmax;
    float3 dir;
    float3 contrib;
};

// Everything one path carries between bounces.
// Continuous visible-spectrum dispersion (660nm -> 440nm, Fraunhofer C/e/F Cauchy law).
// Smooth non-negative RGB sensitivity curves normalized to exact integral = 1.0 over u in [0, 1],
// preserving exact furnace energy conservation (E[W(u)] = (1, 1, 1)) with lower Monte Carlo
// variance (E[W^2] = 1.5..2.3) than discrete 3-channel RGB (3.0) while producing smooth continuous
// rainbow dispersion across red -> orange -> yellow -> green -> cyan -> blue -> violet.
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

// Exact Fraunhofer C (656.3nm) / e (546.1nm) / F (486.1nm) Cauchy dispersion law calibrated to
// KHR_materials_dispersion (`dispersion = 20 / V_d`, `n_F - n_C = (ior - 1) * 0.05 * dispersion`).
float dispersiveIor(float ior, float dispersion, float u)
{
    float lam = 660.0 - 220.0 * u;
    // 1/546.1^2 = 3.353171e-6, 1/486.1^2 - 1/656.3^2 = 1.910294e-6
    float cauchy = (1.0 / (lam * lam) - 3.353171e-6) / 1.910294e-6;
    return max(ior + (ior - 1.0) * 0.05 * dispersion * cauchy, 1.0);
}

struct PathState
{
    float3 org;
    float3 dir;
    float3 thr;
    uint rng;
    uint cls;      // lobe class of the first bounce: 0 diffuse, 1 specular, 2 transmission
    float lambda;  // normalized continuous spectral wavelength u in [0, 1] (700nm..400nm), < 0 until first dispersive hit
    float pathLen; // distance travelled so far, widens the texture-filter cone
    bool misPrev;  // the previous bounce was a reflection that light sampling also covers
    bool gi;       // the first hit takes part in ReSTIR GI: the rest of the path is resampled when it ends
    bool restir;   // the first hit took its emitter sample from ReSTIR: light sampling then has probability 1 at the next hit
    float qPrev;   // its density
    uint prevInst; // instance index + 1 of the last surface that scattered the path (0: none), for light linking
    uint prevN;    // packed oct16 shading normal at previous bounce for exact Light Tree MIS PDF
    float prevPTree; // category probability of Light Tree at previous bounce
    float prevPEnv;  // category probability of Environment Map at previous bounce
    bool prevTransmissive; // whether previous bounce used omnidirectional transmissive Light Tree importance
    float visLit;
    float visTotal;
    Parts parts;
};

// The closest hit of a ray; `hit` is false on a miss.
struct Hit
{
    bool hit;
    uint inst;
    uint prim;
    float t;
    float2 bary;
    bool hasBary;
};

// Exact uniform area sampling of a circular disk (`blades < 3`) or regular N-gon diaphragm (`blades >= 3`).
float2 sampleAperture(float2 q, float aperture, uint blades, float rot)
{
    if (blades < 3u)
    {
        float r = aperture * sqrt(q.x);
        float a = 2.0 * PI * q.y;
        return float2(r * cos(a), r * sin(a));
    }
    float fn = float(blades);
    float sectorF = min(floor(q.y * fn), fn - 1.0);
    float uTri = q.y * fn - sectorF;
    float dTheta = (2.0 * PI) / fn;
    float a0 = sectorF * dTheta + rot;
    float a1 = a0 + dTheta;
    float2 v0 = float2(cos(a0), sin(a0));
    float2 v1 = float2(cos(a1), sin(a1));
    return (aperture * sqrt(q.x)) * lerp(v0, v1, uTri);
}

// Thin-lens perspective or orthographic camera ray with jittered pixel position, for sample `sample`.
PathState generatePathFor(uint px, uint py, uint sample)
{
    uint w = params[0];
    uint h = params[1];
    uint pixel = py * w + px;
    uint fullW = params[108] > 0u ? params[108] : w;
    uint fullH = params[109] > 0u ? params[109] : h;
    float fpx = float(px + params[106]);
    float fpy = float(py + params[107]);
    Rng rng;
    rng.state = pcg(pixel ^ pcg(sample * 0x9E3779B9u + 0x7F4A7C15u + params[43] * 0x68E31DA4u));
    uint pixelSeed = pixel ^ (params[43] * 0x68E31DA4u);
    float2 qPix = r2Qmc(sample, pixelSeed, 0u);
    float t = pf(2);
    float pixelAspect = pf(105) > 0.0 ? pf(105) : 1.0;
    float aspect = (float(fullW) / float(fullH)) * pixelAspect;
    float u = (2.0 * (fpx + qPix.x) / float(fullW) - 1.0 + pf(39)) * aspect * t;
    float v = (1.0 - 2.0 * (fpy + qPix.y) / float(fullH) + pf(40)) * t;
    bool isOrtho = (params[100] & 1u) != 0u;
    float3 lens = isOrtho ? float3(u, v, 0.0) : float3(0.0);
    float3 dc;
    float aperture = pf(3);
    if (aperture > 0.0)
    {
        float2 qLens = r2Qmc(sample, pixelSeed, 1u);
        float2 lp = sampleAperture(qLens, aperture, params[103], pf(104));
        if (isOrtho)
        {
            float3 focal = float3(u, v, -pf(4));
            lens = float3(u + lp.x, v + lp.y, 0.0);
            dc = normalize(focal - lens);
        }
        else
        {
            float3 focal = float3(u, v, -1.0) * pf(4);
            lens = float3(lp.x, lp.y, 0.0);
            dc = normalize(focal - lens);
        }
    }
    else
    {
        dc = isOrtho ? float3(0.0, 0.0, -1.0) : normalize(float3(u, v, -1.0));
    }
    PathState s;
    float shutterFrac = pf(98);
    if (shutterFrac > 0.0)
    {
        float st = rng.next() * shutterFrac;
        float3 cx = lerp(
            float3(pf(8), pf(12), pf(16)),
            float3(pf(86), pf(90), pf(94)),
            st
        );
        float3 cy = lerp(
            float3(pf(9), pf(13), pf(17)),
            float3(pf(87), pf(91), pf(95)),
            st
        );
        float3 cz = lerp(
            float3(pf(10), pf(14), pf(18)),
            float3(pf(88), pf(92), pf(96)),
            st
        );
        float3 cp = lerp(
            float3(pf(11), pf(15), pf(19)),
            float3(pf(89), pf(93), pf(97)),
            st
        );
        cz = normalize(cz);
        cx = normalize(cross(cy, cz));
        cy = cross(cz, cx);
        s.org = cx * lens.x + cy * lens.y + cz * lens.z + cp;
        s.dir = normalize(cx * dc.x + cy * dc.y + cz * dc.z);
    }
    else
    {
        for (uint r = 0; r < 3; r++)
        {
            s.org[r] = asfloat(params[8 + 4 * r]) * lens.x + asfloat(params[9 + 4 * r]) * lens.y + asfloat(params[10 + 4 * r]) * lens.z + asfloat(params[11 + 4 * r]);
            s.dir[r] = asfloat(params[8 + 4 * r]) * dc.x + asfloat(params[9 + 4 * r]) * dc.y + asfloat(params[10 + 4 * r]) * dc.z;
        }
        s.dir = normalize(s.dir);
    }
    s.thr = float3(1.0);
    s.rng = rng.state;
    s.cls = 0;
    s.lambda = -1.0;
    s.pathLen = 0.0;
    s.misPrev = false;
    s.restir = false;
    s.gi = false;
    s.qPrev = 0.0;
    s.prevInst = 0;
    s.prevN = 0u;
    s.prevPTree = 0.0;
    s.prevPEnv = 0.0;
    s.prevTransmissive = false;
    s.visLit = 0.0;
    s.visTotal = 0.0;
    s.parts = (Parts)0;
    return s;
}

Hit traceClosestMasked(float3 org, float3 dir, float tMin, float tMax, uint rayMask)
{
    RayDesc ray;
    ray.Origin = org;
    ray.Direction = dir;
    ray.TMin = tMin;
    ray.TMax = tMax;
    RayQuery<RAY_FLAG_FORCE_OPAQUE> q;
    q.TraceRayInline(scene, 0, rayMask, ray);
    while (q.Proceed()) { }
    Hit h;
    h.hit = q.CommittedStatus() == COMMITTED_TRIANGLE_HIT;
    h.inst = h.hit ? q.CommittedInstanceIndex() : 0;
    h.prim = h.hit ? q.CommittedPrimitiveIndex() : 0;
    h.t = h.hit ? q.CommittedRayT() : 0.0;
    h.bary = h.hit ? q.CommittedTriangleBarycentrics() : float2(0.0);
    h.hasBary = true;
    return h;
}

Hit traceClosestRange(float3 org, float3 dir, float tMin, float tMax)
{
    return traceClosestMasked(org, dir, tMin, tMax, 0xFFu);
}

Hit traceClosest(float3 org, float3 dir)
{
    return traceClosestMasked(org, dir, 0.0, 1.0e30, 0xFFu);
}

Hit traceBounce(float3 org, float3 dir, uint cls)
{
    uint rayMask = (cls == 0u) ? 0x02u : ((cls == 1u) ? 0x04u : 0x08u);
    return traceClosestMasked(org, dir, 0.0, 1.0e30, rayMask);
}

Hit tracePrimary(float3 org, float3 dir)
{
    float clipNear = pf(101);
    float clipFar = pf(102);
    if (clipNear <= 0.0 && clipFar <= 0.0)
        return traceClosestMasked(org, dir, 0.0, 1.0e30, 0x01u);
    float3 camFwd = normalize(-float3(pf(10), pf(14), pf(18)));
    float cosFwd = max(dot(dir, camFwd), 1.0e-5);
    float tMin = clipNear > 0.0 ? (clipNear / cosFwd) : 0.0;
    float tMax = clipFar > 0.0 ? (clipFar / cosFwd) : 1.0e30;
    if (tMax <= tMin)
    {
        Hit empty = (Hit)0;
        return empty;
    }
    return traceClosestMasked(org, dir, tMin, tMax, 0x01u);
}

float3 triOutwardNormal(uint instIdx, uint primIdx)
{
    uint inst = instIdx * 16;
    uint tri = instances[inst + 1] + 3 * primIdx;
    uint vo = instances[inst];
    float3 p0 = transformPoint(inst + 4, vertexPos(indices[tri] + vo));
    float3 p1 = transformPoint(inst + 4, vertexPos(indices[tri + 1] + vo));
    float3 p2 = transformPoint(inst + 4, vertexPos(indices[tri + 2] + vo));
    float3 c = cross(p1 - p0, p2 - p0);
    float l2 = dot(c, c);
    return l2 > 1.0e-20 ? c * rsqrt(l2) : float3(0.0, 1.0, 0.0);
}

// Traces inside a single instance (`targetInst`) for up to `tMax`, ignoring other instances
// (so open terrain sheets sitting over water never stop at the water plane) and only exiting
// when crossing from inside to outside (`dot(rd, ngT) > 0`).
bool traceSameInstanceExit(
    uint targetInst,
    float3 ro,
    float3 rd,
    float tMax,
    out float tHit,
    out float3 nExit,
    out uint exitPrim,
    out float2 exitBary
)
{
    float walked = 0.0;
    tHit = 0.0;
    nExit = float3(0.0, 1.0, 0.0);
    exitPrim = 0u;
    exitBary = float2(0.0);
    for (uint hop = 0; hop < 4; hop++)
    {
        float rem = tMax - walked;
        if (rem <= 1.0e-5)
            return false;
        RayDesc r;
        r.Origin = ro + rd * walked;
        r.Direction = rd;
        r.TMin = 0.0;
        r.TMax = rem;
        RayQuery<RAY_FLAG_FORCE_OPAQUE> q;
        q.TraceRayInline(scene, 0, 0xFF, r);
        while (q.Proceed()) { }
        if (q.CommittedStatus() != COMMITTED_TRIANGLE_HIT)
            return false;
        float dt = q.CommittedRayT();
        if (q.CommittedInstanceIndex() == targetInst)
        {
            uint prim = q.CommittedPrimitiveIndex();
            float3 ngT = triOutwardNormal(targetInst, prim);
            if (dot(rd, ngT) > 0.0)
            {
                tHit = walked + dt;
                nExit = ngT;
                exitPrim = prim;
                exitBary = q.CommittedTriangleBarycentrics();
                return true;
            }
        }
        walked += dt + 2.0e-4;
    }
    return false;
}

// Smooth vertex normal + optional normal map at a Random-Walk SSS exit triangle so fine cliff/ice
// micro-relief stays crisp while subsurface radiance scatters volumetrically underneath.
float3 sssExitShadingNormal(uint instIdx, uint primIdx, float2 bary, float3 ngOut, float bumpWeight)
{
    uint inst = instIdx * 16;
    uint tri = instances[inst + 1] + 3 * primIdx;
    uint vo = instances[inst];
    uint i0 = indices[tri] + vo;
    uint i1 = indices[tri + 1] + vo;
    uint i2 = indices[tri + 2] + vo;
    float b1 = bary.x;
    float b2 = bary.y;
    float b0 = 1.0 - b1 - b2;
    float3 nsObj = b0 * vertexNormal(i0) + b1 * vertexNormal(i1) + b2 * vertexNormal(i2);
    float3 ns = ngOut;
    if (dot(nsObj, nsObj) > 1.0e-12)
    {
        ns = normalize(transformNormal(inst + 4, nsObj));
        if (dot(ns, ngOut) < 0.0)
            ns = -ns;
    }
    uint mi = instances[inst + 2] * 56;
    uint texNm = uint(materials[mi + 13]);
    if (texNm > 0 && bumpWeight > 0.01)
    {
        float3 p0 = transformPoint(inst + 4, vertexPos(i0));
        float3 p1 = transformPoint(inst + 4, vertexPos(i1));
        float3 p2 = transformPoint(inst + 4, vertexPos(i2));
        float3 e1 = p1 - p0;
        float3 e2 = p2 - p0;
        float2 uv0 = float2(uvs[8 * i0], uvs[8 * i0 + 1]);
        float2 uv1 = float2(uvs[8 * i1], uvs[8 * i1 + 1]);
        float2 uv2 = float2(uvs[8 * i2], uvs[8 * i2 + 1]);
        float2 uv = uv0 + b1 * (uv1 - uv0) + b2 * (uv2 - uv0);
        float2 d1 = uv1 - uv0;
        float2 d2 = uv2 - uv0;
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
            float3 nt = sampleTexture(texNm - 1, uv, 0.0) * 2.0 - 1.0;
            float sc = materials[mi + 14] * bumpWeight;
            ns = normalize(nt.x * sc * tg + nt.y * sc * bt + nt.z * ns);
        }
    }
    if (dot(ns, ngOut) < 0.05)
        ns = normalize(lerp(ns, ngOut, 0.35));
    return ns;
}

// Physical volumetric Random-Walk Subsurface Scattering (Chiang et al. 2016 / Cycles Random Walk).
// Uses single-scattering albedo inversion `alpha(A)` and unbiased channel-MIS free-flight sampling.
bool randomWalkSss(
    uint targetInst,
    float3 hitPos,
    float3 ngIn,
    float3 albedo,
    float3 sssRad,
    inout Rng rng,
    out float3 pExit,
    out float3 ngExitOut,
    out float3 nExitShade,
    out float3 rwThr
)
{
    pExit = hitPos;
    ngExitOut = ngIn;
    nExitShade = ngIn;
    rwThr = float3(1.0);
    float3 a = clamp(albedo, float3(0.001), float3(0.999));
    // Chiang et al. 2016 Eq. 4: maps desired diffuse reflectance `A` to isotropic single-scattering albedo.
    float3 sssAlpha = 1.0 - exp(a * (-5.09406 + a * (2.61188 - a * 4.31805)));
    // Invert the diffusion length l_d = 1 / (sigma_t * sqrt(3 * (1 - alpha))) so high-albedo snow
    // (alpha ~ 0.98) diffuses over the requested `sssRad` instead of 3-4x wider.
    float3 diffScale = clamp(sqrt(max(3.0 * (float3(1.0) - sssAlpha), float3(1.0e-4))), float3(0.18), float3(1.0));
    float3 sigmaT = 1.0 / max(sssRad * diffScale, float3(1.0e-4));
    float avgR = (sssRad.x + sssRad.y + sssRad.z) * (1.0 / 3.0);
    // Preserve high-frequency normal-mapped micro-relief on short-radius snow/ice while softening deep wax.
    float bumpW = clamp(1.0 - avgR * 4.5, 0.45, 0.95);

    // Enter just inside the geometric surface along a cosine-weighted inward hemisphere.
    float3 pos = hitPos - ngIn * 5.0e-4;
    float3 tIn, bIn;
    basis(-ngIn, tIn, bIn);
    float3 dLoc = cosineLocal(rng.next(), rng.next());
    float3 rd = normalize(dLoc.x * tIn + dLoc.y * bIn + dLoc.z * (-ngIn));

    for (uint step = 0; step < 48; step++)
    {
        float3 cw = max(rwThr, float3(0.0));
        float csum = cw.x + cw.y + cw.z;
        if (csum <= 1.0e-6)
            return false;
        float3 cpdf = cw / csum;
        float uc = rng.next();
        uint ch = uc < cpdf.x ? 0u : (uc < cpdf.x + cpdf.y ? 1u : 2u);
        float sigCh = sigmaT[ch];
        float tStep = -log(max(1.0 - rng.next(), 1.0e-6)) / sigCh;

        float tHit;
        float3 ngExit;
        uint exitPrim;
        float2 exitBary;
        if (traceSameInstanceExit(targetInst, pos, rd, tStep, tHit, ngExit, exitPrim, exitBary))
        {
            float3 tr = exp(-sigmaT * tHit);
            float pdfExit = dot(cpdf, tr);
            if (pdfExit <= 1.0e-8)
                return false;
            rwThr *= tr / pdfExit;
            pExit = pos + rd * tHit;
            ngExitOut = ngExit;
            nExitShade = sssExitShadingNormal(targetInst, exitPrim, exitBary, ngExit, bumpW);
            return true;
        }

        pos += rd * tStep;
        float3 tr = exp(-sigmaT * tStep);
        float pdfScat = dot(cpdf, sigmaT * tr);
        if (pdfScat <= 1.0e-8)
            return false;
        rwThr *= (sigmaT * sssAlpha * tr) / pdfScat;

        // Isotropic scattering phase function.
        float cosT = 1.0 - 2.0 * rng.next();
        float sinT = sqrt(max(0.0, 1.0 - cosT * cosT));
        float phi = 2.0 * PI * rng.next();
        rd = float3(sinT * cos(phi), sinT * sin(phi), cosT);

        // Unbiased Russian roulette after step 6 to keep walk cost low while remaining energy-conserving.
        if (step >= 6)
        {
            float pr = clamp(max(rwThr.x, max(rwThr.y, rwThr.z)), 0.05, 0.96);
            if (rng.next() > pr)
                return false;
            rwThr /= pr;
        }
    }
    return false;
}

// ReSTIR DI (REQ-ACC-002, ADR-0016). Surfaces rougher than this take emitter samples from
// reservoirs; sharper ones keep light sampling with BSDF MIS, which resolves their highlights better.
static const float RESTIR_MIN_ALPHA = 0.15;
static const int RESTIR_RADIUS = 6;   // pixels, for the neighbours of the previous frame
static const uint RESTIR_NEIGHBOURS = 2;

static const uint RESTIR_HALF = 28;
static const uint RESTIR_STRIDE = 80;
static const float RESTIR_MAX_JACOBIAN = 5.0;

uint restirBase(uint pixel, uint which) { return pixel * RESTIR_STRIDE + which * RESTIR_HALF; }
uint restirScratch(uint pixel) { return pixel * RESTIR_STRIDE + 2 * RESTIR_HALF; }

uint packObjMat(uint objId, uint matId) { return ((objId & 0xFFFFu) << 16u) | (matId & 0xFFFFu); }

// True when a stored neighbour reservoir `ro` is geometrically and materially compatible with `(p, n, pHitT, alpha)`.
bool restirCompatible(uint ro, float3 p, float3 n, float pHitT, float alpha, uint objMat, bool crossFrameCenter)
{
    if (asuint(restir[ro + 14]) == 0u)
        return false;
    float3 pn = float3(restir[ro + 11], restir[ro + 12], restir[ro + 13]);
    if (dot(pn, n) < 0.9)
        return false;
    if (abs(restir[ro + 6] - alpha) > 0.25)
        return false;
    if (crossFrameCenter)
    {
        float prevDepth = restir[ro + 15];
        return asuint(restir[ro + 7]) == objMat
            && abs(prevDepth - pHitT) <= 0.05 * max(pHitT, 0.01);
    }
    float3 pp = float3(restir[ro + 8], restir[ro + 9], restir[ro + 10]);
    return length(pp - p) <= 0.05 * max(pHitT, 0.01);
}

// Samples a non-zero integer offset within a disk of radius `spRadius`.
bool sampleDiskOffset(int spRadius, inout Rng rng, out int dx, out int dy)
{
    if (spRadius <= 0)
    {
        dx = 0;
        dy = 0;
        return false;
    }
    float angle = rng.next() * (2.0 * PI);
    float rad = sqrt(rng.next()) * float(spRadius);
    dx = int(round(cos(angle) * rad));
    dy = int(round(sin(angle) * rad));
    return dx != 0 || dy != 0;
}

// The light arriving from point `x` of emitter `e` at `p` without the BSDF: Le cos(light) / d^2,
// and the density plain light sampling has for it.
// False when the point is behind the surface or the light faces away.
bool restirLight(uint e, uint recv, float3 x, float3 p, float3 n, out float3 wi, out float dist, out float cosi, out float3 g, out float plsa)
{
    uint o = e * 16;
    float3 a = float3(emitters[o], emitters[o + 1], emitters[o + 2]);
    float3 b = float3(emitters[o + 3], emitters[o + 4], emitters[o + 5]);
    float3 c = float3(emitters[o + 6], emitters[o + 7], emitters[o + 8]);
    float3 toL = x - p;
    float d2 = dot(toL, toL);
    dist = sqrt(d2);
    wi = toL / max(dist, 1.0e-6);
    float cosl = abs(dot(normalize(cross(b - a, c - a)), wi));
    cosi = dot(n, wi);
    float sp = areaSpreadFactor(cosl, emitters[o + 15]);
    g = float3(emitters[o + 9], emitters[o + 10], emitters[o + 11]) * (sp * cosl / max(d2, 1.0e-12));
    // Density per solid angle of drawing this point by emitted power: what the BSDF-sampled hits
    // on emitters are weighed against, as in plain light sampling.
    plsa = emitters[o + 13] * d2 / (max(emitters[o + 12], 1.0e-30) * max(cosl, 1.0e-5));
    // Light linking: an area light linked away from this instance contributes nothing.
    return cosi > 0.0 && cosl > 1.0e-5 && sp > 0.0 && d2 > 1.0e-12 && (asuint(emitters[o + 14]) & recv) != 0;
}

// Power-heuristic weight of the light-sampling strategy, which the BSDF-sampled hits on emitters complement.
float restirMis(Surface surf, float3 woL, float3 wiL, float plsa)
{
    float qb = reflectivePdf(surf, woL, wiL);
    return plsa * plsa / max(plsa * plsa + qb * qb, 1.0e-30);
}

struct RestirPick
{
    bool valid;   // a sample was chosen
    uint e;       // its emitter
    float3 x;     // its point
    float W;      // contribution weight: the unshadowed, MIS-weighted contribution times W estimates the direct light
    bool occ;     // the chosen sample is hidden from the shading point
};

// Resamples the emitter light of the first hit: initial candidates by emitted power, then the
// pixel's reservoir and spatial neighbours from the previous sample (or motion-reprojected
// previous frame on sample 0 when `params[99] != 0`). Uses unbiased visibility-checked MIS (`Z`
// normalization over only the reused domains that can see the winning sample, Bitterli 2020 Alg. 6)
// and roughness/normal/position similarity checks to eliminate shadow-edge halos and bleeding.
RestirPick restirDI(uint pixel, uint recv, uint objMat, float3 p, float3 n, float pHitT, Surface surf, float3 T, float3 B, float3 woL, inout Rng rng)
{
    uint w = params[0];
    uint cur = params[6] & 1u;
    uint emitterCount = params[23];
    float cap = float(max(params[38], 1u));
    float mInit = float(max(params[37], 1u));
    float wsum = 0.0;
    float mTotal = 0.0;
    uint selE = 0;
    float3 selX = float3(0.0);
    float selPhat = 0.0;
    for (uint k = 0; k < max(params[37], 1u); k++)
    {
        float ue = rng.next();
        float ua = rng.next();
        float ub = rng.next();
        uint lo = sampleAlias(emitCdf, 0u, emitterCount, ue);
        uint o = lo * 16;
        float3 a = float3(emitters[o], emitters[o + 1], emitters[o + 2]);
        float3 b = float3(emitters[o + 3], emitters[o + 4], emitters[o + 5]);
        float3 c = float3(emitters[o + 6], emitters[o + 7], emitters[o + 8]);
        float su = sqrt(ua);
        float3 x = a * (1.0 - su) + b * (su * (1.0 - ub)) + c * (su * ub);
        float area = emitters[o + 12];
        float q = area > 0.0 ? emitters[o + 13] / area : 0.0; // density per unit area
        float3 wi, g;
        float dist, cosi, plsa;
        float phat = 0.0;
        if (q > 0.0 && restirLight(lo, recv, x, p, n, wi, dist, cosi, g, plsa))
        {
            float3 wiL = float3(dot(wi, T), dot(wi, B), cosi);
            phat = lum(evalReflective(surf, woL, wiL) * g) * restirMis(surf, woL, wiL, plsa);
        }
        float wgt = phat / max(q, 1.0e-30);
        mTotal += 1.0;
        if (phat > 0.0)
        {
            wsum += wgt;
            if (rng.next() * wsum < wgt)
            {
                selE = lo + 1;
                selX = x;
                selPhat = phat;
            }
        }
    }

    bool hasHistory = (params[6] > 0u) || (params[99] != 0u);
    if (hasHistory)
    {
        bool crossFrame = (params[6] == 0u) && (params[99] != 0u);
        int px = int(pixel % w);
        int py = int(pixel / w);
        // Temporal-only on cross-frame sample 0: `cur ^ 1` holds previous-frame world positions
        // `p_prev`, which can sit inside moved/deformed meshes for spatial neighbours (`k > 0`).
        // Spatial reuse runs from sample 1 onward using current-frame G-Buffer positions.
        uint spCount = crossFrame ? 0u : params[85];
        int spRadius = int(params[84]);
        // Deterministic neighbour RNG so unbiased Z replays the exact same spatial neighbours
        // without allocating per-thread arrays (which would hurt GPU occupancy).
        Rng nrng;
        nrng.state = pcg(pixel ^ pcg(params[6] * 0x9E3779B9u + 0x243F6A88u + params[43] * 0x68E31DA4u));
        for (uint k = 0; k < 1 + spCount; k++)
        {
            int nx = px;
            int ny = py;
            if (k > 0)
            {
                int dx, dy;
                if (!sampleDiskOffset(spRadius, nrng, dx, dy))
                    continue;
                nx += dx;
                ny += dy;
                if (nx < 0 || ny < 0 || nx >= int(w) || ny >= int(params[1]))
                    continue;
            }
            uint ro = restirBase(uint(ny) * w + uint(nx), cur ^ 1u);
            if (!restirCompatible(ro, p, n, pHitT, surf.alpha, objMat, crossFrame && k == 0))
                continue;
            float mc = min(restir[ro + 5], cap);
            if (mc <= 0.0)
                continue;
            uint ei = asuint(restir[ro]);
            mTotal += mc;
            if (ei == 0u)
                continue;
            float3 xc = float3(restir[ro + 1], restir[ro + 2], restir[ro + 3]);
            float3 wi, g;
            float dist, cosi, plsa;
            float phat = 0.0;
            if (restirLight(ei - 1, recv, xc, p, n, wi, dist, cosi, g, plsa))
            {
                float3 wiL = float3(dot(wi, T), dot(wi, B), cosi);
                phat = lum(evalReflective(surf, woL, wiL) * g) * restirMis(surf, woL, wiL, plsa);
            }
            float wgt = phat * restir[ro + 4] * mc;
            if (wgt > 0.0 && isfinite(wgt))
            {
                wsum += wgt;
                if (rng.next() * wsum < wgt)
                {
                    selE = ei;
                    selX = xc;
                    selPhat = phat;
                }
            }
        }
    }
    RestirPick r;
    r.valid = selE != 0 && selPhat > 0.0;
    r.e = selE;
    r.x = selX;
    r.W = 0.0;
    r.occ = false;
    if (r.valid)
    {
        float3 wi, g;
        float dist, cosi, plsa;
        restirLight(selE - 1, recv, selX, p, n, wi, dist, cosi, g, plsa);
        r.occ = occluded(p, wi, dist * (1.0 - 1.0e-3));
        if (!r.occ)
        {
            // Unbiased visibility-checked MIS normalization (Bitterli 2020 Alg. 6): count only
            // reused domains that can see the winning sample. Guard grazing angles (`qcosi > 0.01`)
            // and never let `zNorm` drop below `mInit` to prevent corner weight spikes.
            float zNorm = mInit;
            if (hasHistory)
            {
                bool crossFrame = (params[6] == 0u) && (params[99] != 0u);
                int px = int(pixel % w);
                int py = int(pixel / w);
                uint spCount = crossFrame ? 0u : params[85];
                int spRadius = int(params[84]);
                Rng nrng;
                nrng.state = pcg(pixel ^ pcg(params[6] * 0x9E3779B9u + 0x243F6A88u + params[43] * 0x68E31DA4u));
                for (uint k = 0; k < 1 + spCount; k++)
                {
                    int nx = px;
                    int ny = py;
                    if (k > 0)
                    {
                        int dx, dy;
                        if (!sampleDiskOffset(spRadius, nrng, dx, dy))
                            continue;
                        nx += dx;
                        ny += dy;
                        if (nx < 0 || ny < 0 || nx >= int(w) || ny >= int(params[1]))
                            continue;
                    }
                    uint ro = restirBase(uint(ny) * w + uint(nx), cur ^ 1u);
                    if (!restirCompatible(ro, p, n, pHitT, surf.alpha, objMat, crossFrame && k == 0))
                        continue;
                    float mc = min(restir[ro + 5], cap);
                    if (mc <= 0.0)
                        continue;
                    float3 qp = (crossFrame && k == 0) ? p : float3(restir[ro + 8], restir[ro + 9], restir[ro + 10]);
                    float3 qn = (crossFrame && k == 0) ? n : float3(restir[ro + 11], restir[ro + 12], restir[ro + 13]);
                    if (length(qp - p) < 1.0e-4)
                    {
                        zNorm += mc;
                        continue;
                    }
                    float3 qwi, qg;
                    float qdist, qcosi, qplsa;
                    if (restirLight(selE - 1, recv, selX, qp, qn, qwi, qdist, qcosi, qg, qplsa)
                        && !occluded(qp, qwi, qdist * (1.0 - 1.0e-3)))
                    {
                        zNorm += mc;
                    }
                }
            }
            float wOut = wsum / max(zNorm * selPhat, 1.0e-30);
            r.W = (isfinite(wOut) && wOut >= 0.0) ? wOut : 0.0;
        }
    }
    uint co = restirBase(pixel, cur);
    restir[co] = asfloat(selE);
    restir[co + 1] = selX.x;
    restir[co + 2] = selX.y;
    restir[co + 3] = selX.z;
    restir[co + 4] = r.occ ? 0.0 : r.W;
    restir[co + 5] = mTotal;
    return r;
}

// The shading point other pixels compare their own with before reusing this pixel's samples.
void restirGbuffer(uint pixel, float3 p, float3 n, float pHitT, float alpha, uint objMat)
{
    uint co = restirBase(pixel, params[6] & 1u);
    restir[co + 6] = alpha;
    restir[co + 7] = asfloat(objMat);
    restir[co + 8] = p.x;
    restir[co + 9] = p.y;
    restir[co + 10] = p.z;
    restir[co + 11] = n.x;
    restir[co + 12] = n.y;
    restir[co + 13] = n.z;
    restir[co + 14] = asfloat(1u);
    restir[co + 15] = pHitT;
}

// ReSTIR GI, first half (REQ-ACC-002): the previous frame's second-hit samples of this pixel and
// its neighbours, moved to this shading point (reconnection: the sample keeps its point and
// radiance, and its weight follows the change of solid angle). A candidate must see the point.
// The pixel's own path adds its candidate when it ends (`finishGI`).
void restirGIPrepare(uint pixel, uint objMat, float3 p, float3 n, float pHitT, Surface surf, float3 T, float3 B, float3 woL, inout Rng rng)
{
    uint w = params[0];
    uint cur = params[6] & 1u;
    float cap = float(max(params[38], 1u));
    float wsum = 0.0;
    float mTotal = 0.0;
    float pSel = 0.0;
    float3 cSel = float3(0.0);
    float3 xSel = float3(0.0);
    float3 nSel = float3(0.0);
    float3 lSel = float3(0.0);
    bool hasHistory = (params[6] > 0u) || (params[99] != 0u);
    if (hasHistory)
    {
        bool crossFrame = (params[6] == 0u) && (params[99] != 0u);
        int px = int(pixel % w);
        int py = int(pixel / w);
        // Temporal-only on cross-frame sample 0 (see `restirDI`).
        uint spCount = crossFrame ? 0u : params[85];
        int spRadius = int(params[84]);
        // Deterministic neighbour RNG so `giFinish` replays the exact same spatial neighbours for unbiased Z.
        Rng nrng;
        nrng.state = pcg(pixel ^ pcg(params[6] * 0x9E3779B9u + 0x517CC1B7u + params[43] * 0x68E31DA4u));
        for (uint k = 0; k < 1 + spCount; k++)
        {
            int nx = px;
            int ny = py;
            if (k > 0)
            {
                int dx, dy;
                if (!sampleDiskOffset(spRadius, nrng, dx, dy))
                    continue;
                nx += dx;
                ny += dy;
                if (nx < 0 || ny < 0 || nx >= int(w) || ny >= int(params[1]))
                    continue;
            }
            uint ro = restirBase(uint(ny) * w + uint(nx), cur ^ 1u);
            if (!restirCompatible(ro, p, n, pHitT, surf.alpha, objMat, crossFrame && k == 0))
                continue;
            float mq = min(restir[ro + 26], cap);
            if (mq <= 0.0)
                continue;
            mTotal += mq;
            if (asuint(restir[ro + 27]) == 0u)
                continue;
            float3 pq = float3(restir[ro + 8], restir[ro + 9], restir[ro + 10]);
            float3 x2 = float3(restir[ro + 16], restir[ro + 17], restir[ro + 18]);
            float3 n2 = float3(restir[ro + 19], restir[ro + 20], restir[ro + 21]);
            float3 l2 = float3(restir[ro + 22], restir[ro + 23], restir[ro + 24]);
            float3 toX = x2 - p;
            float dR = length(toX);
            float3 wi = toX / max(dR, 1.0e-6);
            float dQ = length(x2 - pq);
            float cosT = dot(n, wi);
            float cosR = abs(dot(n2, wi));
            float cosQ = abs(dot(n2, normalize(pq - x2)));
            if (cosT <= 0.0 || dR < 1.0e-3 || dQ < 1.0e-3 || cosR < 0.05 || cosQ < 0.05)
                continue;
            float jac = (cosR / cosQ) * (dQ * dQ) / (dR * dR);
            if (jac > RESTIR_MAX_JACOBIAN || jac < 1.0 / RESTIR_MAX_JACOBIAN)
                continue;
            float3 c = evalReflective(surf, woL, float3(dot(wi, T), dot(wi, B), cosT)) * l2;
            float phat = lum(c);
            if (phat <= 0.0 || !isfinite(phat) || occluded(p, wi, dR * (1.0 - 1.0e-3)))
                continue;
            float wgt = phat * restir[ro + 25] * mq * jac;
            if (!isfinite(wgt) || wgt <= 0.0)
                continue;
            wsum += wgt;
            if (rng.next() * wsum < wgt)
            {
                pSel = phat;
                cSel = c;
                xSel = x2;
                nSel = n2;
                lSel = l2;
            }
        }
    }
    uint so = restirScratch(pixel);
    restir[so] = wsum;
    restir[so + 1] = mTotal;
    restir[so + 2] = pSel;
    for (uint k = 0; k < 3; k++)
    {
        restir[so + 3 + k] = cSel[k];
        restir[so + 6 + k] = xSel[k];
        restir[so + 9 + k] = nSel[k];
        restir[so + 12 + k] = lSel[k];
    }
    restir[so + 22] = asfloat(0u);
}

// A pixel that takes no ReSTIR sample this frame must not look like a neighbour to the next one.
void restirClear(uint pixel)
{
    uint co = restirBase(pixel, params[6] & 1u);
    restir[co + 14] = asfloat(0u);
    restir[co + 27] = asfloat(0u);
}

// One bounce at `depth`: the miss or the hit's emission, light sampling and the next direction.
// When `deferredShadowCompiled` is true, NEE populates `shadowOut` for `wf_shadow` instead of
// tracing shadow rays inline inside `wf_shade`. Returns false when the path ends here.
#ifdef HAS_GUIDE_GRID
#ifdef HAS_SCENE_EXT
bool shadePathCoreGuided(inout PathState st, Hit hq, uint depth, uint pixel, uint sampleIdx, out ShadowRay shadowOut, RWStructuredBuffer<uint> guideGrid, StructuredBuffer<uint> sceneExt)
#else
bool shadePathCoreGuided(inout PathState st, Hit hq, uint depth, uint pixel, uint sampleIdx, out ShadowRay shadowOut, RWStructuredBuffer<uint> guideGrid)
#endif
#else
bool shadePathCore(inout PathState st, Hit hq, uint depth, uint pixel, uint sampleIdx, out ShadowRay shadowOut)
#endif
{
    shadowOut.valid = false;
    shadowOut.org = float3(0.0);
    shadowOut.tmax = 0.0;
    shadowOut.dir = float3(0.0);
    shadowOut.contrib = float3(0.0);
    float3 sky = float3(pf(20), pf(21), pf(22));
    bool lightingOn = lightingCompiled && params[28] != 0;
    uint lightCount = params[5];
    uint emitterCount = params[23];
    bool hasEnv = params[24] > 0;
    // Legacy probability used by Stylized lighting split and ReSTIR DI paths.
    float pEnv = hasEnv ? (emitterCount > 0 ? 0.5 : 1.0) : 0.0;
    Rng rng;
    rng.state = st.rng;
    float3 org = st.org;
    float3 dir = st.dir;
    float3 thr = st.thr;
    uint cls = st.cls;
    float lambda = st.lambda;
    bool alive = true;
    for (uint once = 0; once < 1; once++) // `break` ends the path, as in the megakernel's loop
    {
#ifdef HAS_SCENE_EXT
        if (volumesCompiled && params[116] > 0u)
        {
            uint volCount = params[116];
            uint volBase = params[117];
            float tSurf = hq.hit ? hq.t : 1.0e30;
            VolumeScatter vol = volumeSampleAll(sceneExt, volCount, volBase, org, dir, tSurf, rng.state);
            if (any(vol.emitted > 0.0))
            {
                float3 emC = clampIndirect(depth, thr * vol.emitted);
                st.parts.add(depth, cls, emC);
                if (lightingOn)
                    addLightGroup(pixel, 0u, emC);
            }
            if (vol.scattered)
            {
                float3 pVol = org + dir * vol.tScatter;
                st.pathLen += vol.tScatter;
                thr *= vol.albedo;

                // Volumetric Next-Event Estimation (SAOH Light Tree + Distant + Env) with Ratio Tracking.
                uint treeNodes = params[111];
                uint distantCount = params[113];
                uint treeBase = 2u * emitterCount;
                float3 nDummy = float3(0.0, 1.0, 0.0);
                float wTree = (treeNodes > 0u) ? lightTreeImportance(treeBase, 0u, pVol, nDummy, true) : 0.0;
                float wDistant = 0.0;
                if (distantCount > 0u)
                {
                    for (uint li = 0u; li < lightCount; li++)
                    {
                        uint o = li * 20u;
                        if (lights[o] != 1u)
                            continue;
                        float3 col = float3(asfloat(lights[o + 1u]), asfloat(lights[o + 2u]), asfloat(lights[o + 3u])) * asfloat(lights[o + 4u]);
                        wDistant += lum(col);
                    }
                }
                float wEnv = hasEnv ? max(pf(112), 1.0e-4) : 0.0;
                float wSum = wTree + wDistant + wEnv;
                float pTree = 0.0;
                float pDistant = 0.0;
                float pEnvCat = 0.0;
                if (wSum > 0.0)
                {
                    pTree = wTree / wSum;
                    pDistant = wDistant / wSum;
                    pEnvCat = wEnv / wSum;
                    uint nActive = (wTree > 0.0 ? 1u : 0u) + (wDistant > 0.0 ? 1u : 0u) + (wEnv > 0.0 ? 1u : 0u);
                    if (nActive > 1u)
                    {
                        float floorP = 0.15;
                        float freeMass = 1.0 - floorP * float(nActive);
                        pTree = wTree > 0.0 ? (floorP + freeMass * pTree) : 0.0;
                        pDistant = wDistant > 0.0 ? (floorP + freeMass * pDistant) : 0.0;
                        pEnvCat = wEnv > 0.0 ? (floorP + freeMass * pEnvCat) : 0.0;
                    }
                }
                st.prevN = packOct16(nDummy);
                st.prevPTree = pTree;
                st.prevPEnv = pEnvCat;
                st.prevTransmissive = true;

                if (wSum > 0.0)
                {
                    float chooseCat = rng.next();
                    float3 vDir = float3(0.0);
                    float vTMax = 0.0;
                    float3 vContrib = float3(0.0);
                    bool vHave = false;

                    if (chooseCat < pTree)
                    {
                        uint taggedId = 0u;
                        float leafPdf = 0.0;
                        if (lightTreeSample(treeBase, pVol, nDummy, true, rng.next(), taggedId, leafPdf) && leafPdf > 0.0)
                        {
                            float selPdf = pTree * leafPdf;
                            if ((taggedId & LT_ANALYTIC_TAG) != 0u)
                            {
                                uint li = taggedId & 0x7FFFFFFFu;
                                uint o = li * 20u;
                                float3 col = float3(asfloat(lights[o + 1u]), asfloat(lights[o + 2u]), asfloat(lights[o + 3u])) * asfloat(lights[o + 4u]);
                                float3 vec = float3(asfloat(lights[o + 5u]), asfloat(lights[o + 6u]), asfloat(lights[o + 7u]));
                                float3 toL = vec - pVol;
                                float d2 = max(dot(toL, toL), 1.0e-8);
                                float dist = sqrt(d2);
                                float3 wi = toL / dist;
                                float atten = 1.0;
                                if (lights[o] == 2u)
                                {
                                    float3 axis = float3(asfloat(lights[o + 8u]), asfloat(lights[o + 9u]), asfloat(lights[o + 10u]));
                                    float ang = saturate(dot(-wi, axis) * asfloat(lights[o + 11u]) + asfloat(lights[o + 12u]));
                                    atten = ang * ang;
                                }
                                atten *= iesFactor(lights[o + 15u], -wi);
                                if (atten > 0.0)
                                {
                                    float phase = evalHG(dot(dir, wi), vol.anisotropy);
                                    vDir = wi;
                                    vTMax = dist * (1.0 - 1.0e-3);
                                    vContrib = thr * col * (atten * phase / (d2 * selPdf));
                                    vHave = true;
                                }
                            }
                            else
                            {
                                uint e = taggedId * 16u;
                                float3 a = float3(emitters[e], emitters[e + 1u], emitters[e + 2u]);
                                float3 b = float3(emitters[e + 3u], emitters[e + 4u], emitters[e + 5u]);
                                float3 c = float3(emitters[e + 6u], emitters[e + 7u], emitters[e + 8u]);
                                float su = sqrt(rng.next());
                                float sv = rng.next();
                                float3 x = a * (1.0 - su) + b * (su * (1.0 - sv)) + c * (su * sv);
                                float3 nl = normalize(cross(b - a, c - a));
                                float3 toL = x - pVol;
                                float d2 = dot(toL, toL);
                                float dist = sqrt(max(d2, 1.0e-12));
                                float3 wi = toL / dist;
                                float cosl = abs(dot(nl, -wi));
                                float sp = areaSpreadFactor(cosl, emitters[e + 15u]);
                                if (cosl > 1.0e-4 && sp > 0.0)
                                {
                                    float area = max(emitters[e + 12u], 1.0e-12);
                                    float pl = selPdf * d2 / (area * cosl);
                                    float phase = evalHG(dot(dir, wi), vol.anisotropy);
                                    float wL = (pl * pl) / max(pl * pl + phase * phase, 1.0e-30);
                                    float3 le = float3(emitters[e + 9u], emitters[e + 10u], emitters[e + 11u]) * sp;
                                    vDir = wi;
                                    vTMax = dist * (1.0 - 1.0e-3);
                                    vContrib = thr * le * (phase * wL / max(pl, 1.0e-30));
                                    vHave = true;
                                }
                            }
                        }
                    }
                    else if (chooseCat < pTree + pDistant && wDistant > 0.0)
                    {
                        float uDist = rng.next() * wDistant;
                        float accW = 0.0;
                        for (uint li = 0u; li < lightCount; li++)
                        {
                            uint o = li * 20u;
                            if (lights[o] != 1u)
                                continue;
                            float3 col = float3(asfloat(lights[o + 1u]), asfloat(lights[o + 2u]), asfloat(lights[o + 3u])) * asfloat(lights[o + 4u]);
                            float wl = lum(col);
                            accW += wl;
                            if (uDist <= accW || li + 1u == lightCount)
                            {
                                float3 wi = -normalize(float3(asfloat(lights[o + 5u]), asfloat(lights[o + 6u]), asfloat(lights[o + 7u])));
                                float lRadius = asfloat(lights[o + 16u]);
                                if (lRadius > 1.0e-5)
                                {
                                    float cosMax = cos(min(lRadius, 0.5 * PI - 1.0e-3));
                                    float cosT = lerp(1.0, cosMax, rng.next());
                                    float sinT = sqrt(max(0.0, 1.0 - cosT * cosT));
                                    float phi = 2.0 * PI * rng.next();
                                    float3 lt, lb;
                                    basis(wi, lt, lb);
                                    wi = normalize((lt * cos(phi) + lb * sin(phi)) * sinT + wi * cosT);
                                }
                                float pPick = pDistant * (wl / max(wDistant, 1.0e-30));
                                float phase = evalHG(dot(dir, wi), vol.anisotropy);
                                vDir = wi;
                                vTMax = 1.0e30;
                                vContrib = thr * col * (phase / max(pPick, 1.0e-30));
                                vHave = true;
                                break;
                            }
                        }
                    }
                    else if (hasEnv && pEnvCat > 0.0)
                    {
                        float pdfE;
                        float3 leE;
                        float3 wi = envSample(rng.next(), rng.next(), rng.next(), rng.next(), pdfE, leE);
                        float pl = pEnvCat * pdfE;
                        if (pl > 1.0e-12)
                        {
                            float phase = evalHG(dot(dir, wi), vol.anisotropy);
                            float wL = (pl * pl) / max(pl * pl + phase * phase, 1.0e-30);
                            vDir = wi;
                            vTMax = 1.0e30;
                            vContrib = thr * leE * (phase * wL / pl);
                            vHave = true;
                        }
                    }

                    if (vHave && any(vContrib > 0.0))
                    {
                        float3 sTr = shadowTransmittance(pVol, vDir, vTMax)
                            * volumeRatioTransmittanceAll(sceneExt, volCount, volBase, pVol, vDir, vTMax, rng.state);
                        if (any(sTr > 0.0))
                        {
                            st.parts.add(depth, cls, clampIndirect(depth, vContrib * sTr));
                        }
                    }
                }

                // Unbiased Russian roulette inside multiple-scattering volumes.
                if (depth >= params[82])
                {
                    float pr = clamp(max(thr.x, max(thr.y, thr.z)), 0.05, 0.95);
                    if (rng.next() >= pr)
                    {
                        alive = false;
                        break;
                    }
                    thr /= pr;
                }

                float phasePdf;
                float3 nextDir = sampleHG(dir, vol.anisotropy, rng.next(), rng.next(), phasePdf);
                st.org = pVol;
                st.dir = nextDir;
                st.thr = thr;
                st.rng = rng.state;
                st.qPrev = phasePdf;
                st.misPrev = true;
                st.cls = 0u;
                return true;
            }
        }
#endif
        if (!hq.hit)
        {
            if (restirCompiled && depth == 0 && params[36] != 0)
                restirClear(pixel);
            // A transparent film shows nothing where a camera ray leaves the scene (the sky still lights it).
            if (depth == 0 && params[42] != 0)
            {
                alive = false;
                break;
            }
            // Uniform sky is reached by cosine sampling, so it needs no light sampling.
            st.parts.add(depth, cls, thr * sky);
            if (lightingOn)
                addLightGroup(pixel, params[110] & 7u, thr * sky);
            if (hasEnv)
            {
                float wB = 1.0;
                if (st.misPrev)
                {
                    float envPickP = (st.restir && depth == 1)
                        ? 1.0
                        : (lightingOn ? pEnv : st.prevPEnv);
                    float pl = envPickP * envPdf(dir);
                    float den = st.qPrev * st.qPrev + pl * pl;
                    wB = den > 0.0 ? st.qPrev * st.qPrev / den : 1.0;
                }
                float3 envCol = (depth == 0) ? envRadianceBilinear(dir) : envRadiance(dir);
                float3 envContrib = thr * envCol * wB;
                st.parts.add(depth, cls, envContrib);
                if (lightingOn)
                    addLightGroup(pixel, params[110] & 7u, envContrib);
            }
#ifdef HAS_GUIDE_GRID
            if (depth >= 1u && (params[114] & 4u) != 0u && ((pixel + sampleIdx) & 3u) == 0u)
            {
                float3 incBg = sky + (hasEnv ? envRadiance(dir) : float3(0.0));
                uint writeHalf = ((params[114] >> 1u) & 1u) ^ 1u;
                guideRecord(guideGrid, writeHalf, org, dir, pf(115), lum(incBg));
            }
#endif
            { alive = false; break; }
        }

        uint inst = hq.inst * 16;
        uint instFlags = instances[inst + 3] >> 24u;
        if (depth == 0 && (instFlags & 0x20u) != 0u)
        {
            // Holdout matte: occludes scene behind it with black / transparent cutout.
            alive = false;
            break;
        }
        uint tri = instances[inst + 1] + 3 * hq.prim;
        uint vo = instances[inst];
        uint i0 = indices[tri] + vo;
        uint i1 = indices[tri + 1] + vo;
        uint i2 = indices[tri + 2] + vo;
        InstXform xf = loadInstXform(inst + 4);
        float3 p0 = xformPoint(xf, vertexPos(i0));
        float3 p1 = xformPoint(xf, vertexPos(i1));
        float3 p2 = xformPoint(xf, vertexPos(i2));
        // Winding gives the outward normal (glTF is counter-clockwise); `ng` faces the viewer.
        float3 e1 = p1 - p0;
        float3 e2 = p2 - p0;
        float3 nOut = normalize(cross(e1, e2));
        float3 wo = -dir;
        bool outside = dot(nOut, wo) > 0.0;
        float3 ng = outside ? nOut : -nOut;
        float pHitT = hq.t;
        st.pathLen += pHitT;
        float3 hit = org + dir * pHitT;
        // Alpha: with chance 1 - opacity the surface lets the ray pass, unchanged and without shading.
        // Shadow rays follow the same rule in `occluded`.
        // Barycentric weights of vertices 1 and 2 at the hit (direct from RT hardware in megakernel).
        float b1;
        float b2;
        if (hq.hasBary)
        {
            b1 = hq.bary.x;
            b2 = hq.bary.y;
        }
        else
        {
            float3 e3 = hit - p0;
            float d11 = dot(e1, e1);
            float d12 = dot(e1, e2);
            float d22 = dot(e2, e2);
            float den = max(d11 * d22 - d12 * d12, 1.0e-20);
            b1 = (d22 * dot(e3, e1) - d12 * dot(e3, e2)) / den;
            b2 = (d11 * dot(e3, e2) - d12 * dot(e3, e1)) / den;
        }
        float b0 = 1.0 - b1 - b2;

        if (alphaCompiled && params[81] != 0)
        {
            float opacity = opacityAt(hq.inst, hq.prim, float2(b1, b2));
            if (opacity < 1.0 && rng.next() >= opacity)
            {
                uint miPass = instances[inst + 2] * 56;
                float volDens = materials[miPass + 31];
                if (sssCompiled && volDens > 0.0 && outside)
                {
                    float3 volAbs = float3(materials[miPass + 28], materials[miPass + 29], materials[miPass + 30]);
                    float3 sigmaA = ((float3(1.0) - volAbs) * 0.34 + 0.05) * volDens;
                    float3 wOrg = hit + dir * 1.0e-4;
                    float wDist = 0.0;
                    bool wHit = false;
                    for (uint wl = 0; wl < 6; wl++)
                    {
                        RayDesc wRay;
                        wRay.Origin = wOrg;
                        wRay.Direction = dir;
                        wRay.TMin = 0.0;
                        wRay.TMax = 1.0e30;
                        RayQuery<RAY_FLAG_FORCE_OPAQUE> wq;
                        wq.TraceRayInline(scene, 0, 0xFF, wRay);
                        while (wq.Proceed()) { }
                        if (wq.CommittedStatus() != COMMITTED_TRIANGLE_HIT)
                            break;
                        float stepT = wq.CommittedRayT();
                        wDist += stepT;
                        float wOp = opacityAt(wq.CommittedInstanceIndex(), wq.CommittedPrimitiveIndex(), wq.CommittedTriangleBarycentrics());
                        if (wOp < 0.005)
                        {
                            wOrg += dir * (stepT + 1.0e-4);
                            continue;
                        }
                        wHit = true;
                        break;
                    }
                    float3 wTrans = wHit ? exp(-sigmaA * wDist) : float3(0.0);
                    float3 wEnv = hasEnv ? envRadiance(float3(0.0, 1.0, 0.0)) : sky;
                    // Shadow-test primary directional Sun light so glaciers cast deep dark-teal shadows onto water.
                    float3 sunScatter = float3(0.0);
                    for (uint sli = 0; sli < lightCount; sli++)
                    {
                        uint so = sli * 20;
                        if (lights[so] == 1)
                        {
                            float3 sWi = -normalize(float3(asfloat(lights[so + 5]), asfloat(lights[so + 6]), asfloat(lights[so + 7])));
                            if (sWi.y > 0.0 && !occluded(hit + ng * 2.0e-3, sWi, 1.0e30))
                            {
                                float3 sCol = float3(asfloat(lights[so + 1]), asfloat(lights[so + 2]), asfloat(lights[so + 3])) * asfloat(lights[so + 4]);
                                sunScatter += clamp(sCol * (0.012 * sWi.y), float3(0.0), float3(0.28));
                            }
                            break;
                        }
                    }
                    float3 wBody = volAbs * (0.045 * wEnv + sunScatter);
                    st.parts.add(depth, cls, thr * (float3(1.0) - wTrans) * wBody);
                    if (!wHit)
                    {
                        alive = false;
                        break;
                    }
                    thr *= wTrans;
                }
                org = hit + dir * 1.0e-4;
                break;
            }
        }
        float3 p = offsetRayT(hit, ng, pHitT);
        if (depth == 1 && st.gi)
        {
            // The first bounce reached a surface: its point and facing normal are ReSTIR GI's candidate.
            uint co = restirBase(pixel, params[6] & 1u);
            for (uint k = 0; k < 3; k++)
            {
                restir[co + 16 + k] = hit[k];
                restir[co + 19 + k] = ng[k];
            }
            restir[restirScratch(pixel) + 22] = asfloat(1u);
        }

        // Shading normal: interpolated vertex normals, on the same side as the geometric normal.
        // Meshes without normals (zero vectors) shade with the geometric normal.
        float3 vn0 = vertexNormal(i0);
        float3 vn1 = vertexNormal(i1);
        float3 vn2 = vertexNormal(i2);
        float3 nsObj = b0 * vn0 + b1 * vn1 + b2 * vn2;
        float3 ns = nOut;
        if (dot(nsObj, nsObj) > 1.0e-12)
        {
            NormalXform nxf = makeNormalXform(xf);
            float3 n0 = xformNormal(nxf, vn0);
            float3 n1 = xformNormal(nxf, vn1);
            float3 n2 = xformNormal(nxf, vn2);
            ns = normalize(b0 * n0 + b1 * n1 + b2 * n2);
            if (dot(ns, nOut) < 0.0)
                ns = -ns;
            // Shadow and reflected rays leave from the smooth surface, not the flat facet.
            p = offsetRayT(shadingPointOffset(hit, p0, p1, p2, n0, n1, n2, b1, b2, ng), ng, pHitT);
        }
        float3 n = outside ? ns : -ns;
        float3 nPreBump = n;

        uint mi = instances[inst + 2] * 56;
        uint matFlags = asuint(materials[mi + 35]);
        float3 albedo = float3(materials[mi], materials[mi + 1], materials[mi + 2]);
        if ((matFlags & 1u) != 0u)
        {
            float3 c0 = float3(uvs[8 * i0 + 4], uvs[8 * i0 + 5], uvs[8 * i0 + 6]);
            float3 c1 = float3(uvs[8 * i1 + 4], uvs[8 * i1 + 5], uvs[8 * i1 + 6]);
            float3 c2 = float3(uvs[8 * i2 + 4], uvs[8 * i2 + 5], uvs[8 * i2 + 6]);
            albedo *= (1.0 - b1 - b2) * c0 + b1 * c1 + b2 * c2;
        }
        // Textures multiply the material factors. The filter footprint comes from the ray cone.
        uint texBase = uint(materials[mi + 10]);
        uint texMR = uint(materials[mi + 11]);
        uint texEm = uint(materials[mi + 12]);
        uint texNm = uint(materials[mi + 13]);
        float aniso = layeredBsdfCompiled ? clamp(materials[mi + 32], 0.0, 1.0) : 0.0;
        float anisoRot = layeredBsdfCompiled ? materials[mi + 33] : 0.0;
        uint texAniso = layeredBsdfCompiled ? uint(materials[mi + 34]) : 0u;
        uint texCoat = layeredBsdfCompiled ? uint(materials[mi + 36]) : 0u;
        uint texCoatRough = layeredBsdfCompiled ? uint(materials[mi + 37]) : 0u;
        uint texSheenCol = layeredBsdfCompiled ? uint(materials[mi + 38]) : 0u;
        uint texSheenRough = layeredBsdfCompiled ? uint(materials[mi + 39]) : 0u;
        uint texTrans = transmissionCompiled ? uint(materials[mi + 40]) : 0u;
        uint texSss = sssCompiled ? uint(materials[mi + 41]) : 0u;
        uint texIrid = layeredBsdfCompiled ? uint(materials[mi + 46]) : 0u;
        uint texIridThick = layeredBsdfCompiled ? uint(materials[mi + 47]) : 0u;
        uint texOccl = uint(materials[mi + 48]);
        float occlStrength = materials[mi + 49];
        float occlFactor = 1.0;
        float2 texRM = float2(1.0); // x = roughness (green), y = metallic (blue)
        float3 texEmission = float3(1.0);
        float3 anisoTexVal = float3(1.0, 0.5, 1.0); // RG=(1,0) -> (1.0, 0.5), B=1.0
        float texCoatMul = 1.0;
        float texCoatRoughMul = 1.0;
        float3 texSheenColMul = float3(1.0);
        float texSheenRoughMul = 1.0;
        float texTransMul = 1.0;
        float texSssMul = 1.0;
        float texIridMul = 1.0;
        float texIridThickVal = 1.0;
        float3 uvTg = float3(0.0);
        float3 uvHairT = float3(0.0);
        bool hasUvTg = false;
        bool hasHairT = false;
        bool isHairMat = layeredBsdfCompiled && (matFlags & 8u) != 0u;
        if (texBase + texMR + texEm + texNm + texAniso + texCoat + texCoatRough + texSheenCol + texSheenRough + texTrans + texSss + texIrid + texIridThick + texOccl > 0 || aniso > 1.0e-4 || isHairMat)
        {
            float2 uv0 = float2(uvs[8 * i0], uvs[8 * i0 + 1]);
            float2 uv1 = float2(uvs[8 * i1], uvs[8 * i1 + 1]);
            float2 uv2 = float2(uvs[8 * i2], uvs[8 * i2 + 1]);
            float2 uv = uv0 + b1 * (uv1 - uv0) + b2 * (uv2 - uv0);
            float2 d1 = uv1 - uv0;
            float2 d2 = uv2 - uv0;
            float uvPerWorld = sqrt(abs(d1.x * d2.y - d1.y * d2.x) / max(length(cross(e1, e2)), 1.0e-20));
            float footprint = st.pathLen * pf(27) / max(abs(dot(nOut, dir)), 0.1) * uvPerWorld;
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
                albedo *= sampleTexture(texBase - 1, baseUv, footprint);
            }
            if (texMR > 0)
                texRM = sampleTexture(texMR - 1, uv, footprint).yz;
            if (texEm > 0)
                texEmission = sampleTexture(texEm - 1, uv, footprint);
            if (layeredBsdfCompiled && texAniso > 0)
                anisoTexVal = sampleTexture(texAniso - 1, uv, footprint);
            if (layeredBsdfCompiled && texCoat > 0)
                texCoatMul = sampleTexture(texCoat - 1, uv, footprint).x;
            if (layeredBsdfCompiled && texCoatRough > 0)
                texCoatRoughMul = sampleTexture(texCoatRough - 1, uv, footprint).y;
            if (layeredBsdfCompiled && texSheenCol > 0)
                texSheenColMul = sampleTexture(texSheenCol - 1, uv, footprint);
            if (layeredBsdfCompiled && texSheenRough > 0)
                texSheenRoughMul = sampleTexture(texSheenRough - 1, uv, footprint).x;
            if (transmissionCompiled && texTrans > 0)
                texTransMul = sampleTexture(texTrans - 1, uv, footprint).x;
            if (sssCompiled && texSss > 0)
                texSssMul = sampleTexture(texSss - 1, uv, footprint).x;
            if (layeredBsdfCompiled && texIrid > 0)
                texIridMul = sampleTexture(texIrid - 1, uv, footprint).x;
            if (layeredBsdfCompiled && texIridThick > 0)
                texIridThickVal = sampleTexture(texIridThick - 1, uv, footprint).y;
            if (texOccl > 0)
                occlFactor = lerp(1.0, sampleTexture(texOccl - 1, uv, footprint).x, occlStrength);
            if (texNm > 0 || (layeredBsdfCompiled && aniso > 1.0e-4) || isHairMat)
            {
                // Tangent frame from the UV derivatives of this triangle; green points up the image (-v).
                float det = d1.x * d2.y - d2.x * d1.y;
                float3 dPdu = (e1 * d2.y - e2 * d1.y) / det;
                float3 dPdv = (e2 * d1.x - e1 * d2.x) / det;
                float3 tg = dPdu - ns * dot(ns, dPdu);
                if (isHairMat && abs(det) > 1.0e-20)
                {
                    float3 ht = dPdv - ns * dot(ns, dPdv);
                    if (dot(ht, ht) > 1.0e-20)
                    {
                        uvHairT = normalize(ht);
                        hasHairT = true;
                    }
                }
                if (abs(det) > 1.0e-20 && dot(tg, tg) > 1.0e-20)
                {
                    tg = normalize(tg);
                    uvTg = tg;
                    hasUvTg = true;
                    if (texNm > 0)
                    {
                        float3 bt = cross(ns, tg);
                        if (dot(bt, dPdv) > 0.0)
                            bt = -bt;
                        float3 nt = sampleTexture(texNm - 1, uv, footprint) * 2.0 - 1.0;
                        ns = normalize(nt.x * materials[mi + 14] * tg + nt.y * materials[mi + 14] * bt + nt.z * ns);
                        n = outside ? ns : -ns;
                    }
                }
            }
        }
        // A shading normal bent away from the viewer would put wo below the lobe's horizon and zero the
        // diffuse term (the Fresnel weight reaches 1); keep it a small angle on the viewer's side.
        float woN = dot(n, wo);
        if (woN < 0.05)
            n = normalize(n + wo * (0.05 - woN));

        float3 le = float3(materials[mi + 3], materials[mi + 4], materials[mi + 5]) * texEmission;
        float metallic = materials[mi + 6] * texRM.y;
        float rough = materials[mi + 7] * texRM.x;
#ifdef HAS_SCENE_EXT
        if (shaderGraphCompiled)
        {
            uint sgCount = asuint(materials[mi + 51]);
            if (sgCount > 0u)
            {
                uint sgProg = params[118] + asuint(materials[mi + 50]);
                float3 objPos = b0 * vertexPos(i0) + b1 * vertexPos(i1) + b2 * vertexPos(i2);
                float2 uv0Hit = b0 * float2(uvs[8 * i0], uvs[8 * i0 + 1])
                    + b1 * float2(uvs[8 * i1], uvs[8 * i1 + 1])
                    + b2 * float2(uvs[8 * i2], uvs[8 * i2 + 1]);
                ShaderGraphContext sgCtx;
                sgCtx.worldPos = hit;
                sgCtx.objectPos = objPos;
                sgCtx.uv0 = uv0Hit;
                sgCtx.normal = n;
                sgCtx.incoming = wo;
                sgCtx.depth = depth;
                sgCtx.cls = cls;
                evalShaderGraph(sceneExt, sgProg, sgCount, sgCtx, albedo, rough, metallic, le, n);
                float woNSg = dot(n, wo);
                if (woNSg < 0.05)
                    n = normalize(n + wo * (0.05 - woNSg));
            }
        }
#endif
        // Light linking: an area light linked away from the surface the path came from adds nothing.
        if (st.prevInst != 0 && (emitMask(hq.inst) & recvMask(st.prevInst - 1)) == 0)
            le = float3(0.0);
        if (any(le > 0.0))
        {
            float wB = 1.0;
            uint eb = instances[inst + 3] & 0x00FFFFFFu;
            float spHit = 1.0;
            if (eb != 0)
            {
                uint triIdx = eb - 1u + hq.prim;
                uint e = triIdx * 16u;
                float coslFront = dot(nOut, -dir);
                float cosl = max(abs(coslFront), 1.0e-4);
                spHit = areaSpreadFactor(cosl, emitters[e + 15]);
                if (st.misPrev)
                {
                    if (!lightingOn && !(st.restir && depth == 1) && params[111] > 0u)
                    {
                        if (cosl > 1.0e-5 && spHit > 0.0)
                        {
                            float pTri = lightTreePdf(triIdx, org, unpackOct16(st.prevN), st.prevTransmissive);
                            float pl = st.prevPTree * pTri * pHitT * pHitT / (max(emitters[e + 12], 1.0e-30) * cosl);
                            float den = st.qPrev * st.qPrev + pl * pl;
                            wB = den > 0.0 ? (st.qPrev * st.qPrev / den) : 1.0;
                        }
                    }
                    else
                    {
                        float pl = (st.restir && depth == 1 ? 1.0 : 1.0 - pEnv) * emitters[e + 13] * pHitT * pHitT / (emitters[e + 12] * cosl);
                        wB = st.qPrev * st.qPrev / (st.qPrev * st.qPrev + pl * pl);
                    }
                }
            }
            le *= spHit;
#ifdef HAS_GUIDE_GRID
            if (depth >= 1u && (params[114] & 4u) != 0u && ((pixel + sampleIdx) & 3u) == 0u)
            {
                uint writeHalf = ((params[114] >> 1u) & 1u) ^ 1u;
                guideRecord(guideGrid, writeHalf, org, dir, pf(115), lum(le));
            }
#endif
            float3 emitContrib = thr * le * wB;
            st.parts.add(depth, cls, emitContrib);
            if (lightingOn)
            {
                uint eGroup = eb != 0 ? emitterLightGroup(emitters[(eb - 1 + hq.prim) * 16 + 15]) : 0u;
                addLightGroup(pixel, eGroup, emitContrib);
            }
            if (depth == 1 && st.gi)
            {
                // Its weight depends on the first hit's view of the emitter, so it is not part of what
                // ReSTIR GI reuses elsewhere: count it with what the first hit gathered itself.
                uint so = restirScratch(pixel) + 18;
                for (uint k = 0; k < 3; k++)
                    restir[so + k] += (thr * le * wB)[k];
            }
        }
        float transmission = transmissionCompiled ? clamp(materials[mi + 8] * texTransMul, 0.0, 1.0) : 0.0;
        float ior = materials[mi + 9];

        if (isHairMat)
        {
            // Physically Based Hair BSDF (Chiang et al. 2016): full spherical R + TT + TRT + TR^2T+
            // scattering around the hair fiber tangent (`uvHairT`, from UV `+V`).
            float3 uAxis;
            float3 vAxis;
            float3 wAxis;
            if (hasHairT)
            {
                uAxis = normalize(uvHairT);
                float3 vp = n - uAxis * dot(n, uAxis);
                vAxis = dot(vp, vp) > 1.0e-10 ? normalize(vp) : normalize(cross(abs(uAxis.y) < 0.9 ? float3(0, 1, 0) : float3(1, 0, 0), uAxis));
                wAxis = cross(uAxis, vAxis);
            }
            else
            {
                basis(n, uAxis, wAxis);
                vAxis = n;
            }
            float3 woF = float3(dot(wo, uAxis), dot(wo, vAxis), dot(wo, wAxis));
            float woPerpLen = max(length(woF.yz), 1.0e-5);
            HairParams hp;
            hp.betaM = clamp(rough, 0.04, 1.0);
            hp.betaN = clamp(materials[mi + 54], 0.04, 1.0);
            hp.ior = max(ior, 1.05);
            hp.alphaRad = 0.034906585; // ~2 degrees cuticle scale tilt
            hp.h = clamp(-woF.z / woPerpLen, -0.98, 0.98);
            hp.coat = clamp(materials[mi + 55], 0.0, 1.0);
            hp.sigmaA = hairSigmaA(albedo, materials[mi + 52], materials[mi + 53], hp.betaN);

            // Hair NEE via SAOH Spatial Light Tree + Distant Lights + Environment Map.
            uint recvH = recvMask(hq.inst);
            uint treeNodes = params[111];
            uint distantCount = params[113];
            uint treeBase = 2u * emitterCount;
            uint packedNH = packOct16(n);
            float3 nTreeH = unpackOct16(packedNH);
            float wTree = (treeNodes > 0u) ? lightTreeImportance(treeBase, 0u, hit, nTreeH, true) : 0.0;
            float wDistant = 0.0;
            if (distantCount > 0u)
            {
                for (uint li = 0u; li < lightCount; li++)
                {
                    uint o = li * 20u;
                    if (lights[o] != 1u || (lights[o + 14u] & recvH) == 0u)
                        continue;
                    float3 col = float3(asfloat(lights[o + 1u]), asfloat(lights[o + 2u]), asfloat(lights[o + 3u])) * asfloat(lights[o + 4u]);
                    wDistant += lum(col);
                }
            }
            float wEnv = hasEnv ? max(pf(112), 1.0e-4) : 0.0;
            float wSum = wTree + wDistant + wEnv;
            float pTree = 0.0;
            float pDistant = 0.0;
            float pEnvCat = 0.0;
            if (wSum > 0.0)
            {
                pTree = wTree / wSum;
                pDistant = wDistant / wSum;
                pEnvCat = wEnv / wSum;
                uint nActive = (wTree > 0.0 ? 1u : 0u) + (wDistant > 0.0 ? 1u : 0u) + (wEnv > 0.0 ? 1u : 0u);
                if (nActive > 1u)
                {
                    float floorP = 0.15;
                    float freeMass = 1.0 - floorP * float(nActive);
                    pTree = wTree > 0.0 ? (floorP + freeMass * pTree) : 0.0;
                    pDistant = wDistant > 0.0 ? (floorP + freeMass * pDistant) : 0.0;
                    pEnvCat = wEnv > 0.0 ? (floorP + freeMass * pEnvCat) : 0.0;
                }
            }
            st.prevN = packedNH;
            st.prevPTree = pTree;
            st.prevPEnv = pEnvCat;
            st.prevTransmissive = true;

            if (wSum > 0.0)
            {
                float chooseCat = rng.next();
                float3 hDir = float3(0.0);
                float hTMax = 0.0;
                float3 hContrib = float3(0.0);
                bool hHave = false;

                if (chooseCat < pTree)
                {
                    uint taggedId = 0u;
                    float leafPdf = 0.0;
                    if (lightTreeSample(treeBase, hit, nTreeH, true, rng.next(), taggedId, leafPdf) && leafPdf > 0.0)
                    {
                        float selPdf = pTree * leafPdf;
                        if ((taggedId & LT_ANALYTIC_TAG) != 0u)
                        {
                            uint li = taggedId & 0x7FFFFFFFu;
                            uint o = li * 20u;
                            if ((lights[o + 14u] & recvH) != 0u)
                            {
                                float3 col = float3(asfloat(lights[o + 1u]), asfloat(lights[o + 2u]), asfloat(lights[o + 3u])) * asfloat(lights[o + 4u]);
                                float3 vec = float3(asfloat(lights[o + 5u]), asfloat(lights[o + 6u]), asfloat(lights[o + 7u]));
                                float3 toL = vec - hit;
                                float d2 = max(dot(toL, toL), 1.0e-8);
                                float dist = sqrt(d2);
                                float3 wi = toL / dist;
                                float atten = 1.0;
                                if (lights[o] == 2u)
                                {
                                    float3 axis = float3(asfloat(lights[o + 8u]), asfloat(lights[o + 9u]), asfloat(lights[o + 10u]));
                                    float ang = saturate(dot(-wi, axis) * asfloat(lights[o + 11u]) + asfloat(lights[o + 12u]));
                                    atten = ang * ang;
                                }
                                atten *= iesFactor(lights[o + 15u], -wi);
                                if (atten > 0.0)
                                {
                                    float3 wiF = float3(dot(wi, uAxis), dot(wi, vAxis), dot(wi, wAxis));
                                    float bPdf;
                                    float3 fS = evalHairBsdf(hp, woF, wiF, bPdf);
                                    hDir = wi;
                                    hTMax = dist * (1.0 - 1.0e-3);
                                    hContrib = thr * fS * col * (atten / (d2 * selPdf));
                                    hHave = true;
                                }
                            }
                        }
                        else
                        {
                            uint e = taggedId * 16u;
                            if ((asuint(emitters[e + 14u]) & recvH) != 0u)
                            {
                                float3 a = float3(emitters[e], emitters[e + 1u], emitters[e + 2u]);
                                float3 b = float3(emitters[e + 3u], emitters[e + 4u], emitters[e + 5u]);
                                float3 c = float3(emitters[e + 6u], emitters[e + 7u], emitters[e + 8u]);
                                float su = sqrt(rng.next());
                                float sv = rng.next();
                                float3 x = a * (1.0 - su) + b * (su * (1.0 - sv)) + c * (su * sv);
                                float3 nl = normalize(cross(b - a, c - a));
                                float3 toL = x - hit;
                                float d2 = dot(toL, toL);
                                float dist = sqrt(max(d2, 1.0e-12));
                                float3 wi = toL / dist;
                                float cosl = abs(dot(nl, -wi));
                                float sp = areaSpreadFactor(cosl, emitters[e + 15u]);
                                if (cosl > 1.0e-4 && sp > 0.0)
                                {
                                    float area = max(emitters[e + 12u], 1.0e-12);
                                    float pl = selPdf * d2 / (area * cosl);
                                    float3 wiF = float3(dot(wi, uAxis), dot(wi, vAxis), dot(wi, wAxis));
                                    float bPdf;
                                    float3 fS = evalHairBsdf(hp, woF, wiF, bPdf);
                                    float wL = (pl * pl) / max(pl * pl + bPdf * bPdf, 1.0e-30);
                                    float3 leE = float3(emitters[e + 9u], emitters[e + 10u], emitters[e + 11u]) * sp;
                                    hDir = wi;
                                    hTMax = dist * (1.0 - 1.0e-3);
                                    hContrib = thr * fS * leE * (wL / max(pl, 1.0e-30));
                                    hHave = true;
                                }
                            }
                        }
                    }
                }
                else if (chooseCat < pTree + pDistant && wDistant > 0.0)
                {
                    float uDist = rng.next() * wDistant;
                    float accW = 0.0;
                    for (uint li = 0u; li < lightCount; li++)
                    {
                        uint o = li * 20u;
                        if (lights[o] != 1u || (lights[o + 14u] & recvH) == 0u)
                            continue;
                        float3 col = float3(asfloat(lights[o + 1u]), asfloat(lights[o + 2u]), asfloat(lights[o + 3u])) * asfloat(lights[o + 4u]);
                        float wl = lum(col);
                        accW += wl;
                        if (uDist <= accW || li + 1u == lightCount)
                        {
                            float3 wi = -normalize(float3(asfloat(lights[o + 5u]), asfloat(lights[o + 6u]), asfloat(lights[o + 7u])));
                            float pPick = pDistant * (wl / max(wDistant, 1.0e-30));
                            float3 wiF = float3(dot(wi, uAxis), dot(wi, vAxis), dot(wi, wAxis));
                            float bPdf;
                            float3 fS = evalHairBsdf(hp, woF, wiF, bPdf);
                            hDir = wi;
                            hTMax = 1.0e30;
                            hContrib = thr * fS * col / max(pPick, 1.0e-30);
                            hHave = true;
                            break;
                        }
                    }
                }
                else if (hasEnv && pEnvCat > 0.0)
                {
                    float pdfE;
                    float3 leE;
                    float3 wi = envSample(rng.next(), rng.next(), rng.next(), rng.next(), pdfE, leE);
                    float pl = pEnvCat * pdfE;
                    if (pl > 1.0e-12)
                    {
                        float3 wiF = float3(dot(wi, uAxis), dot(wi, vAxis), dot(wi, wAxis));
                        float bPdf;
                        float3 fS = evalHairBsdf(hp, woF, wiF, bPdf);
                        float wL = (pl * pl) / max(pl * pl + bPdf * bPdf, 1.0e-30);
                        hDir = wi;
                        hTMax = 1.0e30;
                        hContrib = thr * fS * leE * (wL / pl);
                        hHave = true;
                    }
                }

                if (hHave && any(hContrib > 0.0))
                {
                    float3 hOrg = hit + ng * (dot(hDir, ng) >= 0.0 ? 2.0e-4 : -2.0e-4);
                    if (deferredShadowCompiled)
                    {
                        shadowOut.valid = true;
                        shadowOut.org = hOrg;
                        shadowOut.tmax = hTMax;
                        shadowOut.dir = hDir;
                        shadowOut.contrib = clampIndirect(depth, hContrib);
                    }
                    else
                    {
                        float3 sTr = shadowTransmittance(hOrg, hDir, hTMax);
#ifdef HAS_SCENE_EXT
                        if (volumesCompiled && params[116] > 0u && any(sTr > 0.0))
                            sTr *= volumeRatioTransmittanceAll(sceneExt, params[116], params[117], hOrg, hDir, hTMax, rng.state);
#endif
                        if (any(sTr > 0.0))
                            st.parts.add(depth, cls, clampIndirect(depth, hContrib * sTr));
                    }
                }
            }

            // Sample next bounce from exact Chiang (2016) 4-lobe Hair BSDF.
            float hairPdf;
            float3 hairW;
            int pSel;
            float3 wiF = sampleHairBsdf(hp, woF, rng.next(), rng.next(), rng.next(), rng.next(), hairPdf, hairW, pSel);
            float3 wiW = normalize(wiF.x * uAxis + wiF.y * vAxis + wiF.z * wAxis);
            thr *= hairW;

            if (depth >= params[82])
            {
                float pr = clamp(max(thr.x, max(thr.y, thr.z)), 0.05, 0.95);
                if (rng.next() >= pr)
                {
                    alive = false;
                    break;
                }
                thr /= pr;
            }

            st.org = hit + ng * (dot(wiW, ng) >= 0.0 ? 2.0e-4 : -2.0e-4);
            st.dir = wiW;
            st.thr = thr;
            st.rng = rng.state;
            st.qPrev = hairPdf;
            st.misPrev = true;
            st.cls = (pSel == 0) ? 1u : 2u;
            st.prevInst = hq.inst + 1u;
            return true;
        }
        float dispersion = transmissionCompiled ? materials[mi + 21] : 0.0;
        if (transmissionCompiled && dispersion > 0.0 && transmission > 0.0)
        {
            // Continuous spectral dispersion (700nm..400nm, Fraunhofer C/e/F Cauchy law):
            // at the first dispersive hit, pick a golden-ratio stratified wavelength u in [0, 1]
            // and lock it for all subsequent bounces (entry, TIR, exit) with energy-conserving
            // spectral sensitivity weights E[W(u)] = (1, 1, 1).
            if (lambda < 0.0)
            {
                uint wHash = pixel ^ (params[43] * 0x9E3779B9u) ^ 0x517CC1B7u;
                float u0 = float(pcg(wHash)) * (1.0 / 4294967296.0);
                lambda = frac(u0 + float(sampleIdx) * 0.61803398875);
                thr *= spectralWeight(lambda);
            }
            ior = dispersiveIor(ior, dispersion, lambda);
        }
        // A glass second hit cannot be reconnected to from another pixel: its outgoing direction follows
        // from the incoming one. The path stays what it is, a plain sample of this pixel's own.
        if (depth == 1 && st.gi && transmission > 0.0)
            restir[restirScratch(pixel) + 22] = asfloat(0u);
        float alpha = max(rough * rough, 1.0e-3);
        float eta = outside ? ior : 1.0 / ior; // relative index n_transmitted / n_incident

        float sss = sssCompiled ? clamp(materials[mi + 24] * texSssMul, 0.0, 1.0) : 0.0;
        float3 sssRad = sssCompiled ? float3(materials[mi + 25], materials[mi + 26], materials[mi + 27]) : float3(0.0);
        float sssMaxR = max(sssRad.x, max(sssRad.y, sssRad.z));
        bool useRwSss = sssCompiled && outside && sss > 0.001 && sssMaxR > 1.0e-5 && metallic < 0.999 && transmission < 0.999;
        float sssEff = useRwSss ? clamp(sss, 0.0, 1.0) : 0.0;

        float3 T, B;
        float alphaX = alpha;
        float alphaY = alpha;
        if (layeredBsdfCompiled && aniso > 1.0e-4)
        {
            if (hasUvTg)
            {
                float3 tg = uvTg - n * dot(n, uvTg);
                if (dot(tg, tg) > 1.0e-12)
                {
                    T = normalize(tg);
                    B = cross(n, T);
                }
                else
                {
                    basis(n, T, B);
                }
            }
            else
            {
                basis(n, T, B);
            }
            float cs = cos(anisoRot);
            float sn = sin(anisoRot);
            float2 dir2 = float2(cs, sn);
            if (texAniso > 0)
            {
                float2 mapDir = anisoTexVal.xy * 2.0 - 1.0;
                float mLen = length(mapDir);
                if (mLen > 1.0e-4)
                {
                    mapDir /= mLen;
                    dir2 = float2(cs * mapDir.x - sn * mapDir.y, sn * mapDir.x + cs * mapDir.y);
                }
                aniso = clamp(aniso * anisoTexVal.z, 0.0, 1.0);
            }
            float3 tRot = normalize(dir2.x * T + dir2.y * B);
            T = tRot;
            B = cross(n, T);
            alphaX = max(lerp(alpha, 1.0, aniso * aniso), 1.0e-3);
            alphaY = alpha;
        }
        else
        {
            basis(n, T, B);
        }
        float3 woL = float3(dot(wo, T), dot(wo, B), max(dot(wo, n), 1.0e-4));
        float fSel = fresnelDielectric(woL.z, ior); // chance the dielectric base lobe reflects specularly
        Surface surf;
        surf.albedo = albedo;
        surf.metallic = metallic;
        surf.alpha = alpha;
        surf.alphaX = alphaX;
        surf.alphaY = alphaY;
        surf.transmission = transmission;
        surf.ior = ior;
        surf.eta = eta;
        surf.fSel = fSel;
        float alphaEff = sqrt(0.5 * (alphaX * alphaX + alphaY * alphaY));
        surf.fSelEval = (params[29] != 0 && transmission < 1.0)
            ? (fSel * ggxAlbedo(woL.z, alphaEff))
            : fSel;
        // Rough transmission loses the energy that would scatter a second time on the microsurface;
        // scaling reflection and transmission by 1 / E gives it back and keeps their ratio.
        surf.tComp = 1.0;
        if (transmissionCompiled && params[29] != 0 && transmission > 0.0 && rough > 0.0)
            surf.tComp = 1.0 / max(dielectricAlbedo(woL.z, rough, ior, outside), 0.1);
        float coatF = 0.04;
        if (layeredBsdfCompiled)
        {
            // The coat sits on the viewer's side of a surface, so it is skipped when seen from inside.
            surf.coat = outside ? clamp(materials[mi + 15] * texCoatMul, 0.0, 1.0) : 0.0;
            float coatR = clamp(materials[mi + 16] * texCoatRoughMul, 0.0, 1.0);
            surf.coatAlpha = max(coatR * coatR, 1.0e-3);
            coatF = fresnelDielectric(woL.z, 1.5);
            surf.coatP = surf.coat * coatF;
            surf.coatAtten = (params[29] != 0 && surf.coat > 0.0)
                ? (surf.coatP * ggxAlbedo(woL.z, surf.coatAlpha))
                : surf.coatP;
            surf.sheenColor = outside ? (float3(materials[mi + 18], materials[mi + 19], materials[mi + 20]) * texSheenColMul) : float3(0.0);
            float sheenMax = max(surf.sheenColor.x, max(surf.sheenColor.y, surf.sheenColor.z));
            float sheenR = max(materials[mi + 17] * texSheenRoughMul, 0.07);
            surf.sheenAlpha = sheenR * sheenR;
            surf.sheenP = sheenMax > 0.0 ? sheenMax * sheenAlbedo(woL.z, sheenR) : 0.0;
            surf.iridescence = outside ? clamp(materials[mi + 42] * texIridMul, 0.0, 1.0) : 0.0;
            surf.iridescenceIor = max(materials[mi + 43], 1.0);
            surf.iridescenceThickness = lerp(materials[mi + 44], materials[mi + 45], texIridThickVal);
            if (surf.iridescence > 0.0 && metallic < 1.0 && transmission < 1.0)
            {
                float3 fIridV = evalThinFilmFresnelRgb(woL.z, surf.iridescenceIor, surf.iridescenceThickness, ior, 0.0, albedo);
                float fIridMax = clamp(max(fIridV.x, max(fIridV.y, fIridV.z)), 0.02, 0.99);
                fSel = lerp(fSel, fIridMax, surf.iridescence);
                surf.fSel = fSel;
                surf.fSelEval = (params[29] != 0) ? (fSel * ggxAlbedo(woL.z, alphaEff)) : fSel;
            }
        }
        else
        {
            surf.coat = 0.0;
            surf.coatAlpha = 1.0;
            surf.coatP = 0.0;
            surf.coatAtten = 0.0;
            surf.sheenColor = float3(0.0);
            surf.sheenAlpha = 1.0;
            surf.sheenP = 0.0;
            surf.iridescence = 0.0;
            surf.iridescenceIor = 1.3;
            surf.iridescenceThickness = 0.0;
        }

        // glTF 2.0 occlusionTexture: attenuates indirect diffuse illumination (`depth >= 1`)
        // without darkening direct light sources.
        float aoIndirect = (depth >= 1u) ? occlFactor : 1.0;

        // Partition diffuse vs subsurface BEFORE NEE so the exit point reuses the single NEE &
        // bounce path below with zero duplicated RayQuery/light loops (keeps non-SSS occupancy high).
        float diffSurfaceShare = aoIndirect;
        float neeSurfaceScale = 1.0;
        float pSssBranch = 0.0;
        if (sssCompiled && sssEff > 0.0)
        {
            float pDiff = (1.0 - surf.coatP) * (1.0 - surf.sheenP) * (1.0 - metallic) * (1.0 - transmission) * (1.0 - fSel);
            pSssBranch = pDiff * sssEff;
            if (rng.next() < pSssBranch)
            {
                float3 pExit, ngExit, nExit, rwThr;
                if (!randomWalkSss(hq.inst, hit, ng, albedo, sssRad, rng, pExit, ngExit, nExit, rwThr))
                    { alive = false; break; }
                hit = pExit;
                ng = ngExit;
                n = nExit;
                p = pExit + ngExit * 5.0e-4;
                basis(n, T, B);
                woL = float3(0.0, 0.0, 1.0);
                thr *= rwThr;
                albedo = float3(1.0);
                metallic = 0.0;
                transmission = 0.0;
                fSel = 0.0;
                surf.albedo = float3(1.0);
                surf.metallic = 0.0;
                surf.transmission = 0.0;
                surf.fSel = 0.0;
                surf.fSelEval = 0.0;
                surf.coat = 0.0;
                surf.coatP = 0.0;
                surf.coatAtten = 0.0;
                surf.sheenP = 0.0;
                surf.sheenColor = float3(0.0);
                surf.iridescence = 0.0;
                pSssBranch = 0.0;
            }
            else
            {
                diffSurfaceShare = 1.0 - sssEff;
                neeSurfaceScale = 1.0 / max(1.0 - pSssBranch, 1.0e-4);
            }
        }
        // Neural radiance cache: the second vertex of a path whose first bounce was diffuse, on a surface that is only
        // diffuse (plus a specular coat the cache leaves out), ends the path; the cache stands in for the rest. Light
        // sampling there then takes the whole weight (no BSDF-sampled continuation to share it with).
        bool nrcCut = nrcCompiled && params[44] != 0 && depth == 1 && cls == 0 && !st.gi && !nrcFallback(pixel)
            && metallic == 0.0 && transmission == 0.0 && surf.coat == 0.0 && surf.sheenP == 0.0 && sssEff <= 0.01;

        // ReSTIR DI/GI setup at first hit (compiled out when !restirCompiled).
        bool reDI = false;
        uint objMat = 0u;
        float camDepth = 0.0;
        if (restirCompiled && depth == 0 && params[36] != 0)
        {
            objMat = packObjMat(hq.inst + 1u, instances[hq.inst * 16u + 2u] + 1u);
            float3 camOrg = float3(pf(11), pf(15), pf(19));
            float3 camFwd = -float3(pf(10), pf(14), pf(18));
            camDepth = max(dot(p - camOrg, camFwd), 0.0);
            bool suits = pf(3) == 0.0 && transmission == 0.0 && sssEff <= 0.01 && surf.alpha >= RESTIR_MIN_ALPHA
                && (surf.coat == 0.0 || surf.coatAlpha >= RESTIR_MIN_ALPHA);
            reDI = suits && (params[36] & 1u) != 0 && emitterCount > 0;
            // ReSTIR GI replaces the path's own indirect light, which the lighting split cannot follow.
            bool reGI = suits && (params[36] & 2u) != 0 && !lightingOn;
            st.restir = reDI;
            st.gi = reGI;
            if (suits)
            {
                restirGbuffer(pixel, p, n, camDepth, surf.alpha, objMat);
                if (reGI)
                    restirGIPrepare(pixel, objMat, p, n, camDepth, surf, T, B, woL, rng);
            }
            else
                restirClear(pixel);
        }

        uint qmcPixelSeed = pixel ^ (params[43] * 0x68E31DA4u);
        uint recv = recvMask(hq.inst);
        bool hasGuideCell = false;
        uint gCellBase = 0u;
        float gTotalW = 0.0;
#ifdef HAS_GUIDE_GRID
        if ((params[114] & 1u) != 0u
            && !(sssCompiled && pSssBranch > 0.0)
            && metallic < 0.8
            && transmission < 0.5
            && rough > 0.25
            && surf.coat == 0.0
            && surf.sheenP == 0.0)
        {
            uint readHalf = (params[114] >> 1u) & 1u;
            hasGuideCell = guideLookup(guideGrid, readHalf, p, pf(115), gCellBase, gTotalW);
        }
#endif
        if (!lightingOn && !reDI)
        {
            // Unified 1-shadow-ray NEE via SAOH Spatial Light Tree (local emitters + point/spot),
            // directional lights, and environment map, with exact unbiased MIS PDFs.
            uint treeNodes = params[111];
            uint distantCount = params[113];
            uint packedN = packOct16(n);
            float3 nTree = unpackOct16(packedN);
            bool isTrans = transmissionCompiled && transmission > 0.0 && metallic < 1.0 && alpha >= 0.002;
            uint treeBase = 2u * emitterCount;

            float wTree = (treeNodes > 0u) ? lightTreeImportance(treeBase, 0u, p, nTree, isTrans) : 0.0;
            float wDistant = 0.0;
            if (distantCount > 0u)
            {
                for (uint li = 0u; li < lightCount; li++)
                {
                    uint o = li * 20u;
                    if (lights[o] != 1u || (lights[o + 14u] & recv) == 0u)
                        continue;
                    float3 col = float3(asfloat(lights[o + 1u]), asfloat(lights[o + 2u]), asfloat(lights[o + 3u])) * asfloat(lights[o + 4u]);
                    float3 dWi = -normalize(float3(asfloat(lights[o + 5u]), asfloat(lights[o + 6u]), asfloat(lights[o + 7u])));
                    float c = isTrans ? max(abs(dot(n, dWi)), 0.1) : max(dot(n, dWi), 0.0);
                    wDistant += lum(col) * c;
                }
            }
            float wEnv = hasEnv ? max(pf(112), 1.0e-4) : 0.0;

            float wSum = wTree + wDistant + wEnv;
            float pTree = 0.0;
            float pDistant = 0.0;
            float pEnvCat = 0.0;
            if (wSum > 0.0)
            {
                pTree = wTree / wSum;
                pDistant = wDistant / wSum;
                pEnvCat = wEnv / wSum;
                // Defensive floors (15% min per active category) keep MIS variance low everywhere.
                uint nActive = (wTree > 0.0 ? 1u : 0u) + (wDistant > 0.0 ? 1u : 0u) + (wEnv > 0.0 ? 1u : 0u);
                if (nActive > 1u)
                {
                    float floorP = 0.15;
                    float freeMass = 1.0 - floorP * float(nActive);
                    pTree = wTree > 0.0 ? (floorP + freeMass * pTree) : 0.0;
                    pDistant = wDistant > 0.0 ? (floorP + freeMass * pDistant) : 0.0;
                    pEnvCat = wEnv > 0.0 ? (floorP + freeMass * pEnvCat) : 0.0;
                }
            }
            st.prevN = packedN;
            st.prevPTree = pTree;
            st.prevPEnv = pEnvCat;
            st.prevTransmissive = isTrans;

            if (wSum > 0.0)
            {
                float chooseCat = rng.next();
                bool haveShadow = false;
                float3 sOrg = p;
                float3 sDir = float3(0.0);
                float sTMax = 0.0;
                float3 sContrib = float3(0.0);
                uint sCls = cls;

                if (chooseCat < pTree)
                {
                    float ue = rng.next();
                    uint taggedId = 0u;
                    float leafPdf = 0.0;
                    if (lightTreeSample(treeBase, p, nTree, isTrans, ue, taggedId, leafPdf) && leafPdf > 0.0)
                    {
                        float selPdf = pTree * leafPdf;
                        if ((taggedId & LT_ANALYTIC_TAG) != 0u)
                        {
                            // Local analytic Point (kind 0) or Spot (kind 2) light.
                            uint li = taggedId & 0x7FFFFFFFu;
                            uint o = li * 20u;
                            if ((lights[o + 14u] & recv) != 0u)
                            {
                                float3 col = float3(asfloat(lights[o + 1u]), asfloat(lights[o + 2u]), asfloat(lights[o + 3u])) * asfloat(lights[o + 4u]);
                                float3 vec = float3(asfloat(lights[o + 5u]), asfloat(lights[o + 6u]), asfloat(lights[o + 7u]));
                                float lRadius = asfloat(lights[o + 16u]);
                                float3 toL = vec - p;
                                float d2 = max(dot(toL, toL), 1.0e-8);
                                float dist = sqrt(d2);
                                float3 wi = toL / dist;
                                if (lRadius > 1.0e-5 && dist > lRadius)
                                {
                                    float r = lRadius * sqrt(rng.next());
                                    float phi = 2.0 * PI * rng.next();
                                    float3 lt, lb;
                                    basis(wi, lt, lb);
                                    float3 samplePos = vec + (lt * cos(phi) + lb * sin(phi)) * r;
                                    float3 toS = samplePos - p;
                                    float ds2 = max(dot(toS, toS), 1.0e-8);
                                    dist = sqrt(ds2);
                                    wi = toS / dist;
                                }
                                float3 li_ = col / (d2 * selPdf);
                                if (lights[o + 15u] != 0u)
                                    li_ *= iesFactor(lights[o + 15u] - 1u, -wi);
                                if (lights[o] == 2u)
                                {
                                    float3 axis = float3(asfloat(lights[o + 8u]), asfloat(lights[o + 9u]), asfloat(lights[o + 10u]));
                                    float att = saturate(dot(axis, -wi) * asfloat(lights[o + 11u]) + asfloat(lights[o + 12u]));
                                    li_ *= att * att;
                                }
                                float c = dot(n, wi);
                                if (c > 0.0)
                                {
                                    Lobes l = evalLobes(surf, woL, float3(dot(wi, T), dot(wi, B), c));
                                    l.diffuse *= diffSurfaceShare;
                                    float3 contrib = thr * (l.diffuse + l.specular) * li_ * neeSurfaceScale;
                                    if (any(contrib > 0.0))
                                    {
                                        haveShadow = true;
                                        sOrg = p;
                                        sDir = wi;
                                        sTMax = dist - 1.0e-3;
                                        sContrib = contrib;
                                    }
                                }
                                else if (isTrans && dot(ng, wi) < 0.0)
                                {
                                    float3 bt = evalTransmissive(surf, woL, float3(dot(wi, T), dot(wi, B), c));
                                    float3 ct = thr * bt * li_ * neeSurfaceScale;
                                    if (any(ct > 0.0))
                                    {
                                        haveShadow = true;
                                        sOrg = offsetRayT(hit, -ng, pHitT);
                                        sDir = wi;
                                        sTMax = dist - 1.0e-3;
                                        sContrib = ct;
                                        sCls = depth == 0u ? 2u : cls;
                                    }
                                }
                            }
                        }
                        else
                        {
                            // Emissive mesh triangle.
                            uint e = taggedId * 16u;
                            float2 qTri = (depth < 2u)
                                ? r2Qmc(sampleIdx, qmcPixelSeed, 2u + depth * 2u)
                                : float2(rng.next(), rng.next());
                            float su = sqrt(qTri.x);
                            float3 a = float3(emitters[e], emitters[e + 1u], emitters[e + 2u]);
                            float3 b = float3(emitters[e + 3u], emitters[e + 4u], emitters[e + 5u]);
                            float3 cVert = float3(emitters[e + 6u], emitters[e + 7u], emitters[e + 8u]);
                            float3 xl = a * (1.0 - su) + b * (su * (1.0 - qTri.y)) + cVert * (su * qTri.y);
                            float3 nl = normalize(cross(b - a, cVert - a));
                            float3 toL = xl - p;
                            float d2 = dot(toL, toL);
                            float dist = sqrt(max(d2, 1.0e-12));
                            float3 wi = toL / dist;
                            float cosi = dot(n, wi);
                            float cosl = abs(dot(nl, -wi));
                            float sp = areaSpreadFactor(cosl, emitters[e + 15u]);
                            if (cosi > 0.0 && cosl > 1.0e-5 && sp > 0.0 && (asuint(emitters[e + 14u]) & recv) != 0u)
                            {
                                float pl = selPdf * d2 / (max(emitters[e + 12u], 1.0e-30) * cosl);
                                float3 wiL = float3(dot(wi, T), dot(wi, B), cosi);
                                float qb = reflectivePdf(surf, woL, wiL);
#ifdef HAS_GUIDE_GRID
                                if (hasGuideCell)
                                    qb = 0.5 * qb + 0.5 * guidePdf(guideGrid, gCellBase, gTotalW, wi);
#endif
                                float wl = nrcCut ? 1.0 : (pl * pl / max(pl * pl + qb * qb, 1.0e-30));
                                float3 leE = float3(emitters[e + 9u], emitters[e + 10u], emitters[e + 11u]) * sp;
                                Lobes l = evalLobes(surf, woL, wiL);
                                l.diffuse *= diffSurfaceShare;
                                float3 contrib = thr * (l.diffuse + l.specular) * leE * (wl * neeSurfaceScale / max(pl, 1.0e-30));
                                if (any(contrib > 0.0))
                                {
                                    haveShadow = true;
                                    sOrg = p;
                                    sDir = wi;
                                    sTMax = dist * (1.0 - 1.0e-3);
                                    sContrib = contrib;
                                }
                            }
                        }
                    }
                }
                else if (chooseCat < pTree + pDistant)
                {
                    // Pick 1 directional light proportional to its unoccluded irradiance weight.
                    float uDist = rng.next() * wDistant;
                    float accW = 0.0;
                    uint chosenLi = 0u;
                    float chosenW = 0.0;
                    for (uint li = 0u; li < lightCount; li++)
                    {
                        uint o = li * 20u;
                        if (lights[o] != 1u || (lights[o + 14u] & recv) == 0u)
                            continue;
                        float3 col = float3(asfloat(lights[o + 1u]), asfloat(lights[o + 2u]), asfloat(lights[o + 3u])) * asfloat(lights[o + 4u]);
                        float3 dWi = -normalize(float3(asfloat(lights[o + 5u]), asfloat(lights[o + 6u]), asfloat(lights[o + 7u])));
                        float c = isTrans ? max(abs(dot(n, dWi)), 0.1) : max(dot(n, dWi), 0.0);
                        float w = lum(col) * c;
                        if (w <= 0.0)
                            continue;
                        accW += w;
                        chosenLi = li;
                        chosenW = w;
                        if (uDist <= accW)
                            break;
                    }
                    if (chosenW > 0.0)
                    {
                        uint o = chosenLi * 20u;
                        float selPdf = pDistant * (chosenW / wDistant);
                        float3 col = float3(asfloat(lights[o + 1u]), asfloat(lights[o + 2u]), asfloat(lights[o + 3u])) * asfloat(lights[o + 4u]);
                        float3 wi = -normalize(float3(asfloat(lights[o + 5u]), asfloat(lights[o + 6u]), asfloat(lights[o + 7u])));
                        float lRadius = asfloat(lights[o + 16u]);
                        if (lRadius > 1.0e-5)
                        {
                            float cosMax = cos(min(lRadius, 0.5 * PI - 1.0e-3));
                            float cosT = lerp(cosMax, 1.0, rng.next());
                            float sinT = sqrt(max(1.0 - cosT * cosT, 0.0));
                            float phi = 2.0 * PI * rng.next();
                            float3 lt, lb;
                            basis(wi, lt, lb);
                            wi = normalize(lt * (cos(phi) * sinT) + lb * (sin(phi) * sinT) + wi * cosT);
                        }
                        float3 li_ = col / selPdf;
                        float c = dot(n, wi);
                        if (c > 0.0)
                        {
                            Lobes l = evalLobes(surf, woL, float3(dot(wi, T), dot(wi, B), c));
                            l.diffuse *= diffSurfaceShare;
                            float3 contrib = thr * (l.diffuse + l.specular) * li_ * neeSurfaceScale;
                            if (any(contrib > 0.0))
                            {
                                haveShadow = true;
                                sOrg = p;
                                sDir = wi;
                                sTMax = 1.0e30;
                                sContrib = contrib;
                            }
                        }
                        else if (isTrans && dot(ng, wi) < 0.0)
                        {
                            float3 bt = evalTransmissive(surf, woL, float3(dot(wi, T), dot(wi, B), c));
                            float3 ct = thr * bt * li_ * neeSurfaceScale;
                            if (any(ct > 0.0))
                            {
                                haveShadow = true;
                                sOrg = offsetRayT(hit, -ng, pHitT);
                                sDir = wi;
                                sTMax = 1.0e30;
                                sContrib = ct;
                                sCls = depth == 0u ? 2u : cls;
                            }
                        }
                    }
                }
                else if (hasEnv && pEnvCat > 0.0)
                {
                    float2 qEnv = (depth < 2u)
                        ? r2Qmc(sampleIdx, qmcPixelSeed, 2u + depth * 2u)
                        : float2(rng.next(), rng.next());
                    float e3 = rng.next();
                    float e4 = rng.next();
                    float pdfE;
                    float3 leE;
                    float3 wi = envSample(qEnv.x, qEnv.y, e3, e4, pdfE, leE);
                    float cosi = dot(n, wi);
                    if (pdfE > 0.0 && cosi > 0.0)
                    {
                        float pl = pEnvCat * pdfE;
                        float3 wiL = float3(dot(wi, T), dot(wi, B), cosi);
                        float qb = reflectivePdf(surf, woL, wiL);
#ifdef HAS_GUIDE_GRID
                        if (hasGuideCell)
                            qb = 0.5 * qb + 0.5 * guidePdf(guideGrid, gCellBase, gTotalW, wi);
#endif
                        float wl = nrcCut ? 1.0 : (pl * pl / max(pl * pl + qb * qb, 1.0e-30));
                        Lobes l = evalLobes(surf, woL, wiL);
                        l.diffuse *= diffSurfaceShare * (depth == 0u ? occlFactor : 1.0);
                        float3 contrib = thr * (l.diffuse + l.specular) * leE * (wl * neeSurfaceScale / max(pl, 1.0e-30));
                        if (any(contrib > 0.0))
                        {
                            haveShadow = true;
                            sOrg = p;
                            sDir = wi;
                            sTMax = 1.0e30;
                            sContrib = contrib;
                        }
                    }
                }

                if (!deferredShadowCompiled && depth == 0u && (instFlags & 0x40u) != 0u)
                {
                    // Shadow Catcher matte (Cycles-style VFX compositing): outputs the background
                    // plate attenuated by the direct-light shadow ratio, while still participating
                    // in indirect GI bounces when hit at depth >= 1.
                    float3 bgPlate = (params[42] != 0u)
                        ? float3(0.0)
                        : (sky + (hasEnv ? envRadianceBilinear(dir) : float3(0.0)));
                    float shadowRatio = 1.0;
                    if (haveShadow)
                    {
                        float3 sTr = shadowTransmittance(sOrg, sDir, sTMax);
#ifdef HAS_SCENE_EXT
                        if (volumesCompiled && params[116] > 0u && any(sTr > 0.0))
                            sTr *= volumeRatioTransmittanceAll(sceneExt, params[116], params[117], sOrg, sDir, sTMax, rng.state);
#endif
                        float unlitL = lum(sContrib);
                        if (unlitL > 1.0e-6)
                            shadowRatio = saturate(lum(sContrib * sTr) / unlitL);
                    }
                    st.parts.add(0u, 0u, bgPlate * shadowRatio);
                    alive = false;
                    break;
                }
                if (haveShadow)
                {
                    if (deferredShadowCompiled)
                    {
                        shadowOut.valid = true;
                        shadowOut.org = sOrg;
                        shadowOut.tmax = sTMax;
                        shadowOut.dir = sDir;
                        shadowOut.contrib = clampIndirect(depth, sContrib);
                    }
                    else
                    {
                        float3 sTr = shadowTransmittance(sOrg, sDir, sTMax);
#ifdef HAS_SCENE_EXT
                        if (volumesCompiled && params[116] > 0u && any(sTr > 0.0))
                            sTr *= volumeRatioTransmittanceAll(sceneExt, params[116], params[117], sOrg, sDir, sTMax, rng.state);
#endif
                        if (any(sTr > 0.0))
                        {
                            float3 litContrib = sContrib * sTr;
                            st.parts.add(depth, sCls, litContrib);
#ifdef HAS_GUIDE_GRID
                            if (depth >= 1u && (params[114] & 4u) != 0u && ((pixel + sampleIdx) & 3u) == 0u)
                            {
                                uint writeHalf = ((params[114] >> 1u) & 1u) ^ 1u;
                                float thrL = max(lum(thr), 1.0e-4);
                                guideRecord(guideGrid, writeHalf, org, dir, pf(115), lum(litContrib) / thrL);
                            }
#endif
                        }
                    }
                }
            }
        }
        else
        {
            // Legacy NEE path for Stylized 5-way LightingAOV split and ReSTIR DI (preserves exact per-slot AOVs).
            for (uint li = 0; li < lightCount; li++)
            {
                uint o = li * 20;
                float3 col = float3(asfloat(lights[o + 1]), asfloat(lights[o + 2]), asfloat(lights[o + 3])) * asfloat(lights[o + 4]);
                float3 vec = float3(asfloat(lights[o + 5]), asfloat(lights[o + 6]), asfloat(lights[o + 7]));
                bool virt = lights[o] == 3;
                if (virt && !(lightingOn && depth == 0))
                    continue;
                if ((lights[o + 14] & recv) == 0)
                    continue;
                float lRadius = asfloat(lights[o + 16]);
                float3 wi;
                float dist;
                float3 li_;
                if (lights[o] == 1 || virt)
                {
                    wi = -normalize(vec);
                    if (lights[o] == 1 && lRadius > 1.0e-5)
                    {
                        float cosMax = cos(min(lRadius, 0.5 * PI - 1.0e-3));
                        float u1 = rng.next();
                        float u2 = rng.next();
                        float cosT = lerp(cosMax, 1.0, u1);
                        float sinT = sqrt(max(1.0 - cosT * cosT, 0.0));
                        float phi = 2.0 * PI * u2;
                        float3 lt, lb;
                        basis(wi, lt, lb);
                        wi = normalize(lt * (cos(phi) * sinT) + lb * (sin(phi) * sinT) + wi * cosT);
                    }
                    dist = 1.0e30;
                    li_ = col;
                }
                else
                {
                    float3 toL = vec - p;
                    float d2 = max(dot(toL, toL), 1.0e-8);
                    dist = sqrt(d2);
                    wi = toL / dist;
                    if (lRadius > 1.0e-5 && dist > lRadius)
                    {
                        float r = lRadius * sqrt(rng.next());
                        float phi = 2.0 * PI * rng.next();
                        float3 lt, lb;
                        basis(wi, lt, lb);
                        float3 samplePos = vec + (lt * cos(phi) + lb * sin(phi)) * r;
                        float3 toS = samplePos - p;
                        float ds2 = max(dot(toS, toS), 1.0e-8);
                        dist = sqrt(ds2);
                        wi = toS / dist;
                    }
                    li_ = col / d2;
                    if (lights[o + 15] != 0)
                        li_ *= iesFactor(lights[o + 15] - 1, -wi);
                    if (lights[o] == 2)
                    {
                        float3 axis = float3(asfloat(lights[o + 8]), asfloat(lights[o + 9]), asfloat(lights[o + 10]));
                        float att = saturate(dot(axis, -wi) * asfloat(lights[o + 11]) + asfloat(lights[o + 12]));
                        li_ *= att * att;
                    }
                }
                float c = dot(n, wi);
                if (c > 0.0)
                {
                    bool occ = occluded(p, wi, dist - 1.0e-3);
                    bool track = lightingOn && depth == 0;
                    if (!occ || track)
                    {
                        Lobes l = evalLobes(surf, woL, float3(dot(wi, T), dot(wi, B), c));
                        l.diffuse *= diffSurfaceShare;
                        float3 cd = thr * l.diffuse * li_ * neeSurfaceScale;
                        float3 cs = thr * l.specular * li_ * neeSurfaceScale;
                        if (!occ && !virt)
                            st.parts.addLight(depth, cls, cd + cs, cd, cs);
                        if (track)
                        {
                            float vv = virt ? 0.0 : lum(cd + cs);
                            st.visTotal += vv;
                            st.visLit += occ ? 0.0 : vv;
                            addSlot(pixel, lights[o + 13], cd / c, cs / c, wi, occ ? 0.0 : 1.0, occ ? 0.0 : c);
                            if (!occ && !virt)
                                addLightGroup(pixel, lights[o + 17], cd + cs);
                        }
                    }
                }
                else if (transmissionCompiled && !virt && transmission > 0.0 && metallic < 1.0 && alpha >= 0.002 && dot(ng, wi) < 0.0)
                {
                    float3 pBack = offsetRayT(hit, -ng, pHitT);
                    if (!occluded(pBack, wi, dist - 1.0e-3))
                    {
                        float3 bt = evalTransmissive(surf, woL, float3(dot(wi, T), dot(wi, B), c));
                        float3 ct = thr * bt * li_ * neeSurfaceScale;
                        if (any(ct > 0.0))
                            st.parts.add(depth, depth == 0 ? 2u : cls, ct);
                    }
                }
            }

            if (restirCompiled && reDI)
            {
                RestirPick pick = restirDI(pixel, recv, objMat, p, n, camDepth, surf, T, B, woL, rng);
                if (pick.valid)
                {
                    float3 wi, g;
                    float dist, cosi, plsa;
                    restirLight(pick.e - 1, recv, pick.x, p, n, wi, dist, cosi, g, plsa);
                    bool track = lightingOn;
                    if (!pick.occ || track)
                    {
                        float3 wiL = float3(dot(wi, T), dot(wi, B), cosi);
                        float wl = restirMis(surf, woL, wiL, plsa);
                        Lobes l = evalLobes(surf, woL, wiL);
                        float3 cd = thr * l.diffuse * g * (wl * pick.W);
                        float3 cs = thr * l.specular * g * (wl * pick.W);
                        if (!pick.occ)
                        {
                            st.parts.addLight(depth, cls, cd + cs, cd, cs);
                            if (track)
                                addLightGroup(pixel, emitterLightGroup(emitters[(pick.e - 1) * 16 + 15]), cd + cs);
                        }
                        if (track)
                        {
                            float vv = lum(cd + cs);
                            st.visTotal += vv;
                            st.visLit += pick.occ ? 0.0 : vv;
                            addSlot(pixel, 3u, cd / cosi, cs / cosi, wi, pick.occ ? 0.0 : 1.0, pick.occ ? 0.0 : cosi);
                        }
                    }
                }
            }

            float chooseLight = rng.next();
            float pEnvHere = reDI ? (hasEnv ? 1.0 : 0.0) : pEnv;
            bool chooseEnv = hasEnv && chooseLight < pEnvHere;
            if (emitterCount > 0 && !chooseEnv && !reDI)
            {
                float ue = rng.next();
                float2 qTri = (depth < 2u)
                    ? r2Qmc(sampleIdx, qmcPixelSeed, 2u + depth * 2u)
                    : float2(rng.next(), rng.next());
                float ua = qTri.x;
                float ub = qTri.y;
                uint lo = sampleAlias(emitCdf, 0u, emitterCount, ue);
                uint e = lo * 16;
                float3 a = float3(emitters[e], emitters[e + 1], emitters[e + 2]);
                float3 b = float3(emitters[e + 3], emitters[e + 4], emitters[e + 5]);
                float3 cVert = float3(emitters[e + 6], emitters[e + 7], emitters[e + 8]);
                float su = sqrt(ua);
                float3 xl = a * (1.0 - su) + b * (su * (1.0 - ub)) + cVert * (su * ub);
                float3 nl = normalize(cross(b - a, cVert - a));
                float3 toL = xl - p;
                float d2 = dot(toL, toL);
                float dist = sqrt(d2);
                float3 wi = toL / dist;
                float cosi = dot(n, wi);
                float cosl = dot(nl, -wi);
                float sp = areaSpreadFactor(cosl, emitters[e + 15]);
                if (cosi > 0.0 && cosl > 1.0e-5 && sp > 0.0 && (asuint(emitters[e + 14]) & recv) != 0)
                {
                    bool occ = occluded(p, wi, dist * (1.0 - 1.0e-3));
                    bool track = lightingOn && depth == 0;
                    if (!occ || track)
                    {
                        float pl = (1.0 - pEnv) * emitters[e + 13] * d2 / (emitters[e + 12] * cosl);
                        float3 wiL = float3(dot(wi, T), dot(wi, B), cosi);
                        float qb = reflectivePdf(surf, woL, wiL);
                        float wl = nrcCut ? 1.0 : pl * pl / (pl * pl + qb * qb);
                        float3 leE = float3(emitters[e + 9], emitters[e + 10], emitters[e + 11]) * sp;
                        Lobes l = evalLobes(surf, woL, wiL);
                        l.diffuse *= diffSurfaceShare;
                        float3 cd = thr * l.diffuse * leE / pl * wl * neeSurfaceScale;
                        float3 cs = thr * l.specular * leE / pl * wl * neeSurfaceScale;
                        if (!occ)
                            st.parts.addLight(depth, cls, cd + cs, cd, cs);
                        if (track)
                        {
                            float vv = lum(cd + cs);
                            st.visTotal += vv;
                            st.visLit += occ ? 0.0 : vv;
                            addSlot(pixel, 3u, cd / cosi, cs / cosi, wi, occ ? 0.0 : 1.0, occ ? 0.0 : cosi);
                            if (!occ)
                                addLightGroup(pixel, emitterLightGroup(emitters[e + 15]), cd + cs);
                        }
                    }
                }
            }

            if (chooseEnv)
            {
                float2 qEnv = (depth < 2u)
                    ? r2Qmc(sampleIdx, qmcPixelSeed, 2u + depth * 2u)
                    : float2(rng.next(), rng.next());
                float e3 = rng.next();
                float e4 = rng.next();
                float pdfE;
                float3 leE;
                float3 wi = envSample(qEnv.x, qEnv.y, e3, e4, pdfE, leE);
                float cosi = dot(n, wi);
                if (pdfE > 0.0 && cosi > 0.0)
                {
                    bool occ = occluded(p, wi, 1.0e30);
                    bool track = lightingOn && depth == 0;
                    if (!occ || track)
                    {
                        float pl = pEnvHere * pdfE;
                        float3 wiL = float3(dot(wi, T), dot(wi, B), cosi);
                        float qb = reflectivePdf(surf, woL, wiL);
                        float wl = nrcCut ? 1.0 : pl * pl / (pl * pl + qb * qb);
                        Lobes l = evalLobes(surf, woL, wiL);
                        l.diffuse *= diffSurfaceShare;
                        float3 cd = thr * l.diffuse * leE / pl * wl * neeSurfaceScale;
                        float3 cs = thr * l.specular * leE / pl * wl * neeSurfaceScale;
                        if (!occ)
                            st.parts.addLight(depth, cls, cd + cs, cd, cs);
                        if (track)
                        {
                            float vv = lum(cd + cs);
                            st.visTotal += vv;
                            st.visLit += occ ? 0.0 : vv;
                            if (params[41] == 0)
                                addSlot(pixel, 3u, cd / cosi, cs / cosi, wi, occ ? 0.0 : 1.0, occ ? 0.0 : cosi);
                            if (!occ)
                                addLightGroup(pixel, params[110] & 7u, cd + cs);
                        }
                    }
                }
            }
        }

        if (nrcCut)
        {
            // What reaches this point after at least one more scattering, times the diffuse lobe's share of the albedo.
            st.parts.add(depth, cls, thr * albedo * (1.0 - fSel) * nrcQuery(p, n));
            alive = false;
            break;
        }

        // Sample one lobe by its weight, then apply that lobe's own sampling weight, which already
        // carries f * cos / pdf: metal GGX, rough dielectric transmission, or dielectric base.
        float2 qLobe = (depth < 2u)
            ? r2Qmc(sampleIdx, qmcPixelSeed, 6u + depth * 2u)
            : float2(rng.next(), rng.next());
        float lobe = qLobe.x;
        float2 qBsdf = (depth < 2u)
            ? r2Qmc(sampleIdx, qmcPixelSeed, 3u + depth * 2u)
            : float2(rng.next(), rng.next());
        float u1 = qBsdf.x;
        float u2 = qBsdf.y;
        float u3 = qLobe.y;
        float coatBaseScale = (1.0 - surf.coatAtten) / max(1.0 - surf.coatP, 1.0e-4);
        float diffMsScale = (1.0 - surf.fSelEval) / max(1.0 - fSel, 1.0e-4);
        float3 wiL = float3(0, 0, 1);
        float3 w = float3(1.0);
        bool ok = true;
        bool refracted = false;
        uint lobeCls = 1;
        if (sssCompiled && pSssBranch > 0.0)
        {
            // Surface-reflection branch of an SSS material: pick among remaining surface lobes
            // in exact proportion to their weights (summing to 1 - pSssBranch).
            float pBase = (1.0 - surf.coatP) * (1.0 - surf.sheenP);
            float pCoat = surf.coatP;
            float pSheen = (1.0 - surf.coatP) * surf.sheenP;
            float pMetal = pBase * metallic;
            float pTrans = pBase * (1.0 - metallic) * transmission;
            float pSpec = pBase * (1.0 - metallic) * (1.0 - transmission) * fSel;
            float uLobe = lobe * max(1.0 - pSssBranch, 1.0e-4);
            if (uLobe < pCoat)
            {
                float3 h = sampleVndf(woL, surf.coatAlpha, u1, u2);
                float woh = dot(woL, h);
                wiL = 2.0 * woh * h - woL;
                ok = wiL.z > 0.0;
                w = float3(fresnelDielectric(woh, 1.5) / coatF * G1(max(wiL.z, 0.0), surf.coatAlpha));
            }
            else if (uLobe < pCoat + pSheen)
            {
                wiL = cosineLocal(u1, u2);
                float3 hh = normalize(woL + wiL);
                w = surf.sheenColor * sheenCore(woL.z, wiL.z, hh.z, surf.sheenAlpha) * PI / (wiL.z * surf.sheenP) * coatBaseScale;
            }
            else if (uLobe < pCoat + pSheen + pMetal)
            {
                float3 h = sampleVndfAniso(woL, alphaX, alphaY, u1, u2);
                float woh = dot(woL, h);
                wiL = 2.0 * woh * h - woL;
                ok = wiL.z > 0.0;
                w = schlick(albedo, woh) * multiscatterFactor(surf, woL.z) * G1Aniso(wiL, alphaX, alphaY) * coatBaseScale;
            }
            else if (uLobe < pCoat + pSheen + pMetal + pTrans)
            {
                float3 h = sampleVndfAniso(woL, alphaX, alphaY, u1, u2);
                float woh = dot(woL, h);
                if (u3 < fresnelDielectric(woh, eta))
                {
                    wiL = 2.0 * woh * h - woL;
                    ok = wiL.z > 0.0;
                    w = float3(G1Aniso(wiL, alphaX, alphaY) * surf.tComp * coatBaseScale);
                }
                else
                {
                    float r = 1.0 / eta;
                    float k = 1.0 - r * r * (1.0 - woh * woh);
                    wiL = -woL * r + (r * woh - sqrt(max(k, 0.0))) * h;
                    ok = wiL.z < 0.0 && k > 0.0;
                    refracted = true;
                    lobeCls = 2;
                    w = albedo * G1Aniso(wiL, alphaX, alphaY) * r * r * surf.tComp * coatBaseScale;
                }
            }
            else if (uLobe < pCoat + pSheen + pMetal + pTrans + pSpec)
            {
                float3 h = sampleVndfAniso(woL, alphaX, alphaY, u1, u2);
                float woh = dot(woL, h);
                wiL = 2.0 * woh * h - woL;
                ok = wiL.z > 0.0;
                w = float3(fresnelDielectric(woh, ior) / fSel * G1Aniso(wiL, alphaX, alphaY) * coatBaseScale);
            }
            else
            {
                wiL = cosineLocal(u1, u2);
                w = albedo * (diffMsScale * coatBaseScale);
                lobeCls = 0;
            }
        }
        else
        {
            float uc = 1.0;
            float us = 1.0;
            if (layeredBsdfCompiled)
            {
                float2 qLayer = (depth < 2u && (surf.coat > 0.0 || surf.sheenP > 0.0))
                    ? r2Qmc(sampleIdx, qmcPixelSeed, 7u + depth * 2u)
                    : float2(1.0, 1.0);
                uc = surf.coat > 0.0 ? (depth < 2u ? qLayer.x : rng.next()) : 1.0;
                us = surf.sheenP > 0.0 ? (depth < 2u ? qLayer.y : rng.next()) : 1.0;
            }
            if (layeredBsdfCompiled && uc < surf.coatP)
            {
                float3 h = sampleVndf(woL, surf.coatAlpha, u1, u2);
                float woh = dot(woL, h);
                wiL = 2.0 * woh * h - woL;
                ok = wiL.z > 0.0;
                w = float3(fresnelDielectric(woh, 1.5) / coatF * G1(max(wiL.z, 0.0), surf.coatAlpha));
            }
            else if (layeredBsdfCompiled && us < surf.sheenP)
            {
                // Cosine sampling: f * cos / pdf = D * V * pi, divided by the chance of taking this lobe.
                wiL = cosineLocal(u1, u2);
                float3 hh = normalize(woL + wiL);
                w = surf.sheenColor * sheenCore(woL.z, wiL.z, hh.z, surf.sheenAlpha) * PI / (wiL.z * surf.sheenP) * coatBaseScale;
            }
            else if (lobe < metallic)
            {
                float3 h = layeredBsdfCompiled ? sampleVndfAniso(woL, alphaX, alphaY, u1, u2) : sampleVndf(woL, alpha, u1, u2);
                float woh = dot(woL, h);
                wiL = 2.0 * woh * h - woL;
                ok = wiL.z > 0.0;
                float3 fM = schlick(albedo, woh);
                if (layeredBsdfCompiled && surf.iridescence > 0.0)
                    fM = lerp(fM, evalThinFilmFresnelRgb(woh, surf.iridescenceIor, surf.iridescenceThickness, ior, 1.0, albedo), surf.iridescence);
                float g1 = layeredBsdfCompiled ? G1Aniso(wiL, alphaX, alphaY) : G1(max(wiL.z, 0.0), alpha);
                w = fM * multiscatterFactor(surf, woL.z) * g1 * coatBaseScale;
            }
            else if (transmissionCompiled && lobe < metallic + (1.0 - metallic) * transmission)
            {
                float3 h = layeredBsdfCompiled ? sampleVndfAniso(woL, alphaX, alphaY, u1, u2) : sampleVndf(woL, alpha, u1, u2);
                float woh = dot(woL, h);
                float fDie = fresnelDielectric(woh, eta);
                float3 fTint = (layeredBsdfCompiled && surf.iridescence > 0.0)
                    ? lerp(float3(fDie), evalThinFilmFresnelRgb(woh, surf.iridescenceIor, surf.iridescenceThickness, ior, 0.0, albedo), surf.iridescence)
                    : float3(fDie);
                if (u3 < fDie)
                {
                    wiL = 2.0 * woh * h - woL;
                    ok = wiL.z > 0.0;
                    float g1 = layeredBsdfCompiled ? G1Aniso(wiL, alphaX, alphaY) : G1(max(wiL.z, 0.0), alpha);
                    w = (fTint / max(fDie, 1.0e-4)) * (g1 * surf.tComp * coatBaseScale);
                }
                else
                {
                    float r = 1.0 / eta;
                    float k = 1.0 - r * r * (1.0 - woh * woh);
                    wiL = -woL * r + (r * woh - sqrt(max(k, 0.0))) * h;
                    ok = wiL.z < 0.0 && k > 0.0;
                    refracted = true;
                    lobeCls = 2;
                    // Radiance scales by (n_incident / n_transmitted)^2 across the interface.
                    float g1 = layeredBsdfCompiled ? G1Aniso(wiL, alphaX, alphaY) : G1(max(abs(wiL.z), 0.0), alpha);
                    w = albedo * ((1.0 - fTint) / max(1.0 - fDie, 1.0e-4)) * (g1 * r * r * surf.tComp * coatBaseScale);
                }
            }
            else if (u3 < fSel)
            {
                float3 h = layeredBsdfCompiled ? sampleVndfAniso(woL, alphaX, alphaY, u1, u2) : sampleVndf(woL, alpha, u1, u2);
                float woh = dot(woL, h);
                wiL = 2.0 * woh * h - woL;
                ok = wiL.z > 0.0;
                float3 fD = float3(fresnelDielectric(woh, ior));
                if (layeredBsdfCompiled && surf.iridescence > 0.0)
                    fD = lerp(fD, evalThinFilmFresnelRgb(woh, surf.iridescenceIor, surf.iridescenceThickness, ior, 0.0, albedo), surf.iridescence);
                float g1 = layeredBsdfCompiled ? G1Aniso(wiL, alphaX, alphaY) : G1(max(wiL.z, 0.0), alpha);
                w = (fD / max(fSel, 1.0e-4)) * (g1 * coatBaseScale);
            }
            else
            {
                wiL = cosineLocal(u1, u2);
                w = albedo * (diffMsScale * coatBaseScale);
                lobeCls = 0;
            }
        }
        float qFinal = 0.0;
        bool guidedUsed = false;
#ifdef HAS_GUIDE_GRID
        if (hasGuideCell)
        {
            {
                guidedUsed = true;
                if (rng.next() < 0.5)
                {
                    // Guiding branch (50% defensive mixture over S^2).
                    float gPdf;
                    float3 wiW = guideSample(guideGrid, gCellBase, gTotalW, u1, u2, gPdf);
                    float3 gWiL = float3(dot(wiW, T), dot(wiW, B), dot(wiW, n));
                    if (gWiL.z <= 1.0e-4 || dot(wiW, ng) <= 0.0)
                    {
                        ok = false;
                    }
                    else
                    {
                        wiL = gWiL;
                        refracted = false;
                        lobeCls = 0u;
                        float qBsdfPdf = reflectivePdf(surf, woL, wiL);
                        qFinal = 0.5 * qBsdfPdf + 0.5 * gPdf;
                        Lobes gl = evalLobes(surf, woL, wiL);
                        w = (gl.diffuse + gl.specular) / max(qFinal, 1.0e-12);
                        ok = true;
                    }
                }
                else if (ok && !refracted)
                {
                    // BSDF branch reweighted by the exact 50/50 mixture PDF.
                    float3 wiW = normalize(wiL.x * T + wiL.y * B + wiL.z * n);
                    float qBsdfPdf = reflectivePdf(surf, woL, wiL);
                    float gPdf = guidePdf(guideGrid, gCellBase, gTotalW, wiW);
                    qFinal = 0.5 * qBsdfPdf + 0.5 * gPdf;
                    Lobes gl = evalLobes(surf, woL, wiL);
                    w = (gl.diffuse + gl.specular) / max(qFinal, 1.0e-12);
                }
            }
        }
#endif
        if (!ok)
            { alive = false; break; }
        if (depth == 0)
            cls = lobeCls;
        st.misPrev = !refracted;
        st.qPrev = refracted ? 0.0 : (guidedUsed ? qFinal : reflectivePdf(surf, woL, wiL));
        st.prevInst = hq.inst + 1;

        dir = normalize(wiL.x * T + wiL.y * B + wiL.z * n);
        // A shading normal can bend a sample through the true surface; drop it rather than leak.
        float side = dot(dir, ng);
        if (refracted ? side >= 0.0 : side <= 0.0)
            { alive = false; break; }
        org = side > 0.0 ? p : offsetRayT(hit, -ng, pHitT);
        thr *= w;

        if (depth >= params[82])
        {
            float pr = clamp(max(thr.x, max(thr.y, thr.z)), 0.05, 0.95);
            if (rng.next() > pr)
                { alive = false; break; }
            thr /= pr;
        }
    }
    st.rng = rng.state;
    st.org = org;
    st.dir = dir;
    st.thr = thr;
    st.cls = cls;
    st.lambda = lambda;
    if (depth == 0 && st.gi)
    {
        // What the first hit gathered (and later its direct sight of an emitter) and what the first bounce carries on, for `giFinish`.
        uint so = restirScratch(pixel);
        for (uint k = 0; k < 3; k++)
        {
            restir[so + 15 + k] = thr[k];
            restir[so + 18 + k] = st.parts.total[k];
        }
        restir[so + 21] = st.qPrev;
    }
    return alive;
}

#ifdef HAS_GUIDE_GRID
#ifdef HAS_SCENE_EXT
bool shadePathGuided(inout PathState st, Hit hq, uint depth, uint pixel, uint sampleIdx, RWStructuredBuffer<uint> guideGrid, StructuredBuffer<uint> sceneExt)
{
    ShadowRay unusedShadow;
    return shadePathCoreGuided(st, hq, depth, pixel, sampleIdx, unusedShadow, guideGrid, sceneExt);
}
#else
bool shadePathGuided(inout PathState st, Hit hq, uint depth, uint pixel, uint sampleIdx, RWStructuredBuffer<uint> guideGrid)
{
    ShadowRay unusedShadow;
    return shadePathCoreGuided(st, hq, depth, pixel, sampleIdx, unusedShadow, guideGrid);
}
#endif
#else
bool shadePath(inout PathState st, Hit hq, uint depth, uint pixel, uint sampleIdx)
{
    ShadowRay unusedShadow;
    return shadePathCore(st, hq, depth, pixel, sampleIdx, unusedShadow);
}
#endif

PathState generatePath(uint px, uint py) { return generatePathFor(px, py, params[6]); }

// Adaptive sampling (REQ-ACC-007): whether pixel p takes more samples. It stops once it has the
// minimum samples (params[34]) and the standard error of its luminance mean is within params[33]
// of the mean (with a floor, so near-black pixels stop too). Stopping on the pixel's own estimate
// biases it slightly, so adaptive renders are not physical. Mirrored in `Adaptive::active` (renderer.rs).
bool pixelActive(uint p)
{
    if (pf(33) <= 0.0)
        return true;
    float n = pixelStats[3 * p];
    if (n < float(params[34]))
        return true;
    float mean = pixelStats[3 * p + 1] / n;
    float var = max(pixelStats[3 * p + 2] / n - mean * mean, 0.0) * n / (n - 1.0);
    return sqrt(var / n) > pf(33) * max(mean, 0.05);
}

// ReSTIR GI, second half: adds the path's own candidate (the surface its first bounce reached, with
// the radiance the rest of the path gathered there) to the resampled neighbours', picks one, and
// returns the pixel's radiance with the indirect light of the pick in place of the path's own.
// The new reservoir goes to this frame's half for the next frame to reuse. A path that left the
// scene keeps its sky light as it is; it is not a surface sample.
float3 giFinish(float3 pathTotal, uint pixel)
{
    uint co = restirBase(pixel, params[6] & 1u);
    uint so = restirScratch(pixel);
    float wsum = restir[so];
    float m = restir[so + 1] + 1.0;
    float pSel = restir[so + 2];
    float3 cSel = float3(restir[so + 3], restir[so + 4], restir[so + 5]);
    float3 xSel = float3(restir[so + 6], restir[so + 7], restir[so + 8]);
    float3 nSel = float3(restir[so + 9], restir[so + 10], restir[so + 11]);
    float3 lSel = float3(restir[so + 12], restir[so + 13], restir[so + 14]);
    float3 thr1 = float3(restir[so + 15], restir[so + 16], restir[so + 17]);
    float3 d0 = float3(restir[so + 18], restir[so + 19], restir[so + 20]);
    float qPrev = restir[so + 21];
    bool own = asuint(restir[so + 22]) != 0 && qPrev > 0.0;
    float3 giTotal = pathTotal - d0;
    float3 result = d0;
    if (own)
    {
        float3 cOwn = giTotal * qPrev;
        float pOwn = lum(cOwn);
        if (pOwn > 0.0)
        {
            float wOwn = pOwn / qPrev;
            wsum += wOwn;
            Rng r;
            r.state = pcg(pixel ^ pcg(params[6] * 0x85EBCA6Bu + 0x1234u + params[43] * 0x68E31DA4u));
            if (r.next() * wsum < wOwn)
            {
                pSel = pOwn;
                cSel = cOwn;
                xSel = float3(restir[co + 16], restir[co + 17], restir[co + 18]);
                nSel = float3(restir[co + 19], restir[co + 20], restir[co + 21]);
                lSel = float3(thr1.x > 1.0e-4 ? giTotal.x / thr1.x : 0.0, thr1.y > 1.0e-4 ? giTotal.y / thr1.y : 0.0, thr1.z > 1.0e-4 ? giTotal.z / thr1.z : 0.0);
            }
        }
    }
    else
        result += giTotal;

    // Use bounded `m` normalization for GI (no extra shadow rays in `giFinish`). Excluding
    // neighbours by Jacobian/cosine in a `zNorm` loop drops domains that already contributed to
    // `wsum`, causing runaway `W` amplification at wall/ceiling corners and blotches after OIDN.
    float W = pSel > 0.0 ? wsum / (m * pSel) : 0.0;
    if (!isfinite(W) || W < 0.0 || any(isnan(lSel)) || any(isinf(lSel)))
    {
        W = 0.0;
        pSel = 0.0;
        lSel = float3(0.0);
    }
    result += cSel * W;
    for (uint k = 0; k < 3; k++)
    {
        restir[co + 16 + k] = xSel[k];
        restir[co + 19 + k] = nSel[k];
        restir[co + 22 + k] = lSel[k];
    }
    restir[co + 25] = W;
    restir[co + 26] = m;
    restir[co + 27] = asfloat(pSel > 0.0 ? 1u : 0u);
    return result;
}

// Finalizes one path into caller-owned radiance accumulator (batched across samples in `pathtrace.slang`)
// and flushes `lighting[0..16]` directly without duplicating 17 live `Parts` registers across the batch loop.
void finishPathInto(PathState st, uint pixel, inout float3 accRad)
{
    Parts parts = st.parts;
    float visLit = lightingCompiled ? st.visLit : 0.0;
    float visTotal = lightingCompiled ? st.visTotal : 0.0;
    float3 radiance = parts.total;
    if (restirCompiled && st.gi)
    {
        // A path that went through dispersive glass follows a single continuous wavelength: as a
        // reused sample it would tint the neighbours and the next frames, so it is not shared either.
        if (st.lambda >= 0.0)
            restir[restirScratch(pixel) + 22] = asfloat(0u);
        radiance = giFinish(radiance, pixel);
    }
    if (any(isnan(radiance)) || any(isinf(radiance)))
    {
        radiance = float3(0.0); // one bad sample must not poison the running sum
        if (lightingCompiled)
        {
            parts = (Parts)0;
            visLit = 0.0;
            visTotal = 0.0;
        }
    }

    accRad += radiance;
    if (params[32] != 0)
    {
        float l = lum(radiance);
        pixelStats[3 * pixel] += 1.0;
        pixelStats[3 * pixel + 1] += l;
        pixelStats[3 * pixel + 2] += l * l;
    }

    if (lightingCompiled && params[28] != 0)
    {
        uint lo = LIGHTING_STRIDE * pixel;
        if (any(parts.directDiffuse != float3(0.0)))
        {
            lighting[lo + 0] += parts.directDiffuse.x;
            lighting[lo + 1] += parts.directDiffuse.y;
            lighting[lo + 2] += parts.directDiffuse.z;
        }
        if (any(parts.indirectDiffuse != float3(0.0)))
        {
            lighting[lo + 3] += parts.indirectDiffuse.x;
            lighting[lo + 4] += parts.indirectDiffuse.y;
            lighting[lo + 5] += parts.indirectDiffuse.z;
        }
        if (any(parts.specular != float3(0.0)))
        {
            lighting[lo + 6] += parts.specular.x;
            lighting[lo + 7] += parts.specular.y;
            lighting[lo + 8] += parts.specular.z;
        }
        if (any(parts.transmission != float3(0.0)))
        {
            lighting[lo + 9] += parts.transmission.x;
            lighting[lo + 10] += parts.transmission.y;
            lighting[lo + 11] += parts.transmission.z;
        }
        if (any(parts.emission != float3(0.0)))
        {
            lighting[lo + 12] += parts.emission.x;
            lighting[lo + 13] += parts.emission.y;
            lighting[lo + 14] += parts.emission.z;
        }
        if (visLit != 0.0)
            lighting[lo + 15] += visLit;
        if (visTotal != 0.0)
            lighting[lo + 16] += visTotal;
    }
}

// Adds one finished path directly to the running sums of its pixel (used by wavefront).
void finishPath(PathState st, uint pixel)
{
    float3 accRad = float3(0.0);
    finishPathInto(st, pixel, accRad);
    uint o = 3 * pixel;
    accum[o] += accRad.x;
    accum[o + 1] += accRad.y;
    accum[o + 2] += accRad.z;
}

// Fast path-finish used by `wf_shadow` when a path ended on a deferred NEE shadow ray.
void finishPathTotal(uint pixel, float3 radiance)
{
    if (any(isnan(radiance)) || any(isinf(radiance)))
        radiance = float3(0.0);
    uint o = 3 * pixel;
    accum[o] += radiance.x;
    accum[o + 1] += radiance.y;
    accum[o + 2] += radiance.z;
    if (params[32] != 0)
    {
        float l = lum(radiance);
        pixelStats[3 * pixel] += 1.0;
        pixelStats[3 * pixel + 1] += l;
        pixelStats[3 * pixel + 2] += l * l;
    }
}
