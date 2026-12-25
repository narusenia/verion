// Verion RT (M9, ADR-0031): Vertex Connection and Merging (VCM) shared core.
// Built directly on top of `pt_core.slang` (bindings 0..19) so every BSDF lobe, texture, normal
// map, light-linking mask, IES profile, and environment table matches Verion PT identically.
// VCM-specific buffers occupy bindings 20..28.

#include "pt_core.slang"

// 20: 64-word VCM per-iteration parameter block (layout in crates/verion-gpu/src/vcm.rs).
StructuredBuffer<uint> vcmParams;
// 21: Stored light subpath vertices, 20 u32 words (80 bytes) per vertex.
RWStructuredBuffer<uint> vcmLightVerts;
// 22: Per-light-path vertex range: [startIdx, count] (2 u32 words per light path).
RWStructuredBuffer<uint> vcmLightPaths;
// 23: Atomic FP32 RGB splat buffer for t=1 Light Tracing (3 u32 words per pixel).
RWStructuredBuffer<uint> vcmLightImage;
// 24: Atomic counters: [0] total light verts, [1] caustic verts, [2] overflow count, [3] volume verts.
RWStructuredBuffer<uint> vcmCounters;
// 25: Per-analytic-light emission selection PDFs, alias table, and Phase-2 caustic caster spheres.
StructuredBuffer<float> vcmLightWeights;
// 26: Phase-2 counting-sort spatial hash grid cell counts / exclusive prefix sums (262,144 u32).
RWStructuredBuffer<uint> vcmGridCounts;
// 27: Phase-2 sorted light vertex indices for O(1) overflow-free photon queries.
RWStructuredBuffer<uint> vcmGridSorted;
// 28: Phase-2 online visual-importance photon guiding histogram.
RWStructuredBuffer<uint> vcmGuideHist;

static const uint VCM_VERTEX_WORDS = 20u;
static const float VCM_SPECULAR_ALPHA = 0.01;
static const uint VCM_GRID_SIZE = 262144u;
static const uint VCM_GRID_MASK = 262143u;
static const uint VCM_GUIDE_SLOTS = 16u;
static const uint VCM_GUIDE_BINS = 256u;
static const uint VCM_GUIDE_HALF = VCM_GUIDE_SLOTS * VCM_GUIDE_BINS + VCM_GUIDE_SLOTS; // 4112

// Spatial hash grid indexing (2x2x2 neighborhood covers full mergeRadius when cellSize = 2*R).
int3 vcmCellCoord(float3 pos, float invCellSize)
{
    return int3(floor(pos * invCellSize));
}

uint vcmCellHash(int3 cell)
{
    uint h = (uint(cell.x) * 73856093u) ^ (uint(cell.y) * 19349663u) ^ (uint(cell.z) * 83492791u);
    return h & VCM_GRID_MASK;
}

// Double-buffered online visual-importance guiding histogram helpers (equal-area 16x16 sphere grid).
uint vcmGuideReadBase() { return (vcmParams[2] & 1u) * VCM_GUIDE_HALF; }
uint vcmGuideWriteBase() { return ((vcmParams[2] + 1u) & 1u) * VCM_GUIDE_HALF; }

uint vcmDirToGuideBin(float3 dir)
{
    float phi = atan2(dir.z, dir.x);
    if (phi < 0.0)
        phi += 2.0 * PI;
    uint bx = min(uint(phi * (16.0 / (2.0 * PI))), 15u);
    uint by = min(uint((clamp(dir.y, -1.0, 1.0) * 0.5 + 0.5) * 16.0), 15u);
    return by * 16u + bx;
}

float3 vcmSampleGuideBinDir(uint bin, float u1, float u2)
{
    uint bx = bin & 15u;
    uint by = bin >> 4u;
    float phi = ((float(bx) + u1) / 16.0) * (2.0 * PI);
    float cosT = clamp(((float(by) + u2) / 16.0) * 2.0 - 1.0, -1.0, 1.0);
    float sinT = sqrt(max(0.0, 1.0 - cosT * cosT));
    return float3(sinT * cos(phi), cosT, sinT * sin(phi));
}

void vcmRecordGuideFeedback(uint guideKey, float3 contrib)
{
    // After 32 warmup iterations the 16x256 octahedral histogram has converged (frozen in
    // vcm_grid_prefix mode 3), eliminating global atomic contention during long renders.
    if (!vcmGuideEnabled() || vcmParams[2] >= 32u)
        return;
    uint slot = guideKey >> 16u;
    if (slot >= 14u)
        return;
    float l = lum(contrib);
    if (l <= 1.0e-6 || isnan(l) || isinf(l))
        return;
    uint bin = guideKey & 0xFFu;
    uint score = clamp(uint(l * 32.0) + 1u, 1u, 512u);
    InterlockedAdd(vcmGuideHist[vcmGuideWriteBase() + slot * VCM_GUIDE_BINS + bin], score);
}

// Caustic-caster bounding sphere loader: [cx, cy, cz, radius] at vcmLightWeights[castersOff + 4*ci].
float4 vcmLoadCaster(uint ci)
{
    uint o = vcmParams[19] + ci * 4u;
    return float4(vcmLightWeights[o], vcmLightWeights[o + 1u], vcmLightWeights[o + 2u], vcmLightWeights[o + 3u]);
}

// Evaluates the exact defensive MIS directional PDF of a guided point light (must match sampler below).
float vcmPointLightDirPdf(uint li, float3 lightPos, float3 dir)
{
    uint casterCount = vcmGuideEnabled() ? vcmParams[20] : 0u;
    uint slot = li & 15u;
    uint readBase = vcmGuideReadBase();
    uint histTotal = (vcmGuideEnabled() && slot < 14u) ? vcmGuideHist[readBase + VCM_GUIDE_SLOTS * VCM_GUIDE_BINS + slot] : 0u;
    bool hasCasters = casterCount > 0u;
    bool hasHist = histTotal >= 64u;
    if (!hasCasters && !hasHist)
        return 1.0 / (4.0 * PI);

    float wCaster = hasCasters ? 0.50 : 0.0;
    float wHist = hasHist ? (hasCasters ? 0.25 : 0.40) : 0.0;
    float wUnif = 1.0 - wCaster - wHist;

    float pdf = wUnif * (1.0 / (4.0 * PI));
    if (hasCasters)
    {
        float casterPdfSum = 0.0;
        for (uint ci = 0u; ci < casterCount; ci++)
        {
            float4 sph = vcmLoadCaster(ci);
            float3 toC = sph.xyz - lightPos;
            float d2 = dot(toC, toC);
            float r2 = sph.w * sph.w;
            if (d2 <= r2 * 1.04)
            {
                casterPdfSum += 1.0 / (4.0 * PI);
            }
            else
            {
                float d = sqrt(d2);
                float cosMax = sqrt(max(0.0, 1.0 - r2 / d2));
                if (dot(dir, toC / d) >= cosMax)
                    casterPdfSum += 1.0 / (2.0 * PI * max(1.0 - cosMax, 1.0e-6));
            }
        }
        pdf += wCaster * (casterPdfSum / float(casterCount));
    }
    if (hasHist)
    {
        uint bin = vcmDirToGuideBin(dir);
        float binW = float(vcmGuideHist[readBase + slot * VCM_GUIDE_BINS + bin]);
        pdf += wHist * (binW / float(histTotal)) * (float(VCM_GUIDE_BINS) / (4.0 * PI));
    }
    return pdf;
}

float3 vcmPointLightSampleDir(uint li, float3 lightPos, inout Rng rng, out float pdfDir)
{
    uint casterCount = vcmGuideEnabled() ? vcmParams[20] : 0u;
    uint slot = li & 15u;
    uint readBase = vcmGuideReadBase();
    uint histTotal = (vcmGuideEnabled() && slot < 14u) ? vcmGuideHist[readBase + VCM_GUIDE_SLOTS * VCM_GUIDE_BINS + slot] : 0u;
    bool hasCasters = casterCount > 0u;
    bool hasHist = histTotal >= 64u;

    float wCaster = hasCasters ? 0.50 : 0.0;
    float wHist = hasHist ? (hasCasters ? 0.25 : 0.40) : 0.0;
    float wUnif = 1.0 - wCaster - wHist;

    float3 dir;
    float uMix = rng.next();
    if (uMix < wUnif || (!hasCasters && !hasHist))
    {
        float cosT = 1.0 - 2.0 * rng.next();
        float sinT = sqrt(max(0.0, 1.0 - cosT * cosT));
        float phi = 2.0 * PI * rng.next();
        dir = float3(sinT * cos(phi), cosT, sinT * sin(phi));
    }
    else if (uMix < wUnif + wCaster)
    {
        uint ci = min(uint(rng.next() * float(casterCount)), casterCount - 1u);
        float4 sph = vcmLoadCaster(ci);
        float3 toC = sph.xyz - lightPos;
        float d2 = dot(toC, toC);
        float r2 = sph.w * sph.w;
        if (d2 <= r2 * 1.04)
        {
            float cosT = 1.0 - 2.0 * rng.next();
            float sinT = sqrt(max(0.0, 1.0 - cosT * cosT));
            float phi = 2.0 * PI * rng.next();
            dir = float3(sinT * cos(phi), cosT, sinT * sin(phi));
        }
        else
        {
            float d = sqrt(d2);
            float3 axis = toC / d;
            float cosMax = sqrt(max(0.0, 1.0 - r2 / d2));
            float cosT = lerp(cosMax, 1.0, rng.next());
            float sinT = sqrt(max(0.0, 1.0 - cosT * cosT));
            float phi = 2.0 * PI * rng.next();
            float3 lt, lb;
            basis(axis, lt, lb);
            dir = normalize(lt * (cos(phi) * sinT) + lb * (sin(phi) * sinT) + axis * cosT);
        }
    }
    else
    {
        uint target = min(uint(rng.next() * float(histTotal)), histTotal - 1u);
        uint acc = 0u;
        uint chosen = 0u;
        uint base = readBase + slot * VCM_GUIDE_BINS;
        for (uint bi = 0u; bi < VCM_GUIDE_BINS; bi++)
        {
            acc += vcmGuideHist[base + bi];
            if (acc > target)
            {
                chosen = bi;
                break;
            }
        }
        dir = vcmSampleGuideBinDir(chosen, rng.next(), rng.next());
    }
    pdfDir = vcmPointLightDirPdf(li, lightPos, dir);
    return dir;
}

// Evaluates the exact defensive MIS directional PDF of a guided spot light.
float vcmSpotLightDirPdf(float3 lightPos, float3 spotAxis, float cosOuter, float3 dir)
{
    float cosSpot = dot(spotAxis, dir);
    if (cosSpot < cosOuter)
        return 0.0;
    float unifPdf = 1.0 / (2.0 * PI * max(1.0 - cosOuter, 1.0e-5));
    uint casterCount = vcmGuideEnabled() ? vcmParams[20] : 0u;
    if (casterCount == 0u)
        return unifPdf;

    float casterPdfSum = 0.0;
    for (uint ci = 0u; ci < casterCount; ci++)
    {
        float4 sph = vcmLoadCaster(ci);
        float3 toC = sph.xyz - lightPos;
        float d2 = dot(toC, toC);
        float r2 = sph.w * sph.w;
        if (d2 <= r2 * 1.04)
        {
            casterPdfSum += unifPdf;
        }
        else
        {
            float d = sqrt(d2);
            float cosMax = sqrt(max(0.0, 1.0 - r2 / d2));
            if (dot(dir, toC / d) >= cosMax)
                casterPdfSum += 1.0 / (2.0 * PI * max(1.0 - cosMax, 1.0e-6));
        }
    }
    return 0.5 * unifPdf + 0.5 * (casterPdfSum / float(casterCount));
}

float3 vcmSpotLightSampleDir(float3 lightPos, float3 spotAxis, float cosOuter, inout Rng rng, out float pdfDir)
{
    uint casterCount = vcmGuideEnabled() ? vcmParams[20] : 0u;
    float3 dir;
    if (casterCount == 0u || rng.next() < 0.5)
    {
        float cosT = lerp(cosOuter, 1.0, rng.next());
        float sinT = sqrt(max(0.0, 1.0 - cosT * cosT));
        float phi = 2.0 * PI * rng.next();
        float3 lt, lb;
        basis(spotAxis, lt, lb);
        dir = normalize(lt * (cos(phi) * sinT) + lb * (sin(phi) * sinT) + spotAxis * cosT);
    }
    else
    {
        uint ci = min(uint(rng.next() * float(casterCount)), casterCount - 1u);
        float4 sph = vcmLoadCaster(ci);
        float3 toC = sph.xyz - lightPos;
        float d2 = dot(toC, toC);
        float r2 = sph.w * sph.w;
        if (d2 <= r2 * 1.04)
        {
            float cosT = lerp(cosOuter, 1.0, rng.next());
            float sinT = sqrt(max(0.0, 1.0 - cosT * cosT));
            float phi = 2.0 * PI * rng.next();
            float3 lt, lb;
            basis(spotAxis, lt, lb);
            dir = normalize(lt * (cos(phi) * sinT) + lb * (sin(phi) * sinT) + spotAxis * cosT);
        }
        else
        {
            float d = sqrt(d2);
            float3 axis = toC / d;
            float cosMax = sqrt(max(0.0, 1.0 - r2 / d2));
            float cosT = lerp(cosMax, 1.0, rng.next());
            float sinT = sqrt(max(0.0, 1.0 - cosT * cosT));
            float phi = 2.0 * PI * rng.next();
            float3 lt, lb;
            basis(axis, lt, lb);
            dir = normalize(lt * (cos(phi) * sinT) + lb * (sin(phi) * sinT) + axis * cosT);
        }
    }
    pdfDir = vcmSpotLightDirPdf(lightPos, spotAxis, cosOuter, dir);
    return dir;
}

// Evaluates the exact defensive MIS positional disk PDF for a guided directional light.
float vcmDirLightPosPdf(float3 worldPos, float3 lightDir)
{
    float3 sceneCenter = float3(vpf(4), vpf(5), vpf(6));
    float sceneRadius = vpf(7);
    float fullDiskPdf = 1.0 / (PI * sceneRadius * sceneRadius);
    uint casterCount = vcmGuideEnabled() ? vcmParams[20] : 0u;
    if (casterCount == 0u)
        return fullDiskPdf;

    float3 dScene = worldPos - sceneCenter;
    float3 perpScene = dScene - lightDir * dot(dScene, lightDir);
    float pdf = (dot(perpScene, perpScene) <= sceneRadius * sceneRadius) ? (0.5 * fullDiskPdf) : 0.0;

    float casterPdfSum = 0.0;
    for (uint ci = 0u; ci < casterCount; ci++)
    {
        float4 sph = vcmLoadCaster(ci);
        float3 dC = worldPos - sph.xyz;
        float3 perpC = dC - lightDir * dot(dC, lightDir);
        if (dot(perpC, perpC) <= sph.w * sph.w)
            casterPdfSum += 1.0 / (PI * sph.w * sph.w);
    }
    pdf += 0.5 * (casterPdfSum / float(casterCount));
    return pdf;
}

// Flags stored in VcmLightVertex::meta0 bits 8..15.
static const uint VCM_FLAG_CAUSTIC  = 1u;
static const uint VCM_FLAG_VOLUME   = 2u;
static const uint VCM_FLAG_OUTSIDE  = 4u;

float vpf(uint i) { return asfloat(vcmParams[i]); }
bool vcmVcEnabled() { return (vcmParams[3] & 1u) != 0u; }
bool vcmVmEnabled() { return (vcmParams[3] & 2u) != 0u; }
bool vcmLtEnabled() { return (vcmParams[3] & 4u) != 0u; }
bool vcmGuideEnabled() { return (vcmParams[3] & 8u) != 0u; }
bool vcmSpectralEnabled() { return (vcmParams[3] & 16u) != 0u; }

// Power heuristic (beta = 2), Georgiev et al. 2012.
float vcmMis(float x) { return x * x; }

// Portable atomic FP32 addition via CAS on RWStructuredBuffer<uint> (Metal + Vulkan SPIR-V 1.5).
void vcmAtomicAddFloat(uint idx, float val)
{
    if (val == 0.0 || isnan(val) || isinf(val))
        return;
    uint expected = vcmLightImage[idx];
    for (uint iter = 0u; iter < 64u; iter++)
    {
        uint desired = asuint(asfloat(expected) + val);
        uint original;
        InterlockedCompareExchange(vcmLightImage[idx], expected, desired, original);
        if (original == expected)
            return;
        expected = original;
    }
}

void vcmSplatPixel(uint pixel, float3 rad)
{
    if (any(isnan(rad)) || any(isinf(rad)))
        return;
    // Preserve signed CIE 1931 -> Rec.709 spectral lobes during accumulation so Monte Carlo
    // integration over monochromatic wavelengths stays 100% unbiased (clamped only at display).
    if (abs(rad.x) + abs(rad.y) + abs(rad.z) <= 0.0)
        return;
    uint base = 3u * pixel;
    vcmAtomicAddFloat(base, rad.x);
    vcmAtomicAddFloat(base + 1u, rad.y);
    vcmAtomicAddFloat(base + 2u, rad.z);
}

// 16+16 bit octahedral normal encoding (error < 1e-4 rad).
uint vcmOctEncode(float3 n)
{
    float invL1 = 1.0 / max(abs(n.x) + abs(n.y) + abs(n.z), 1.0e-8);
    float2 p = n.xy * invL1;
    if (n.z < 0.0)
    {
        float2 s = float2(p.x >= 0.0 ? 1.0 : -1.0, p.y >= 0.0 ? 1.0 : -1.0);
        p = (1.0 - abs(p.yx)) * s;
    }
    int ix = clamp(int(round(p.x * 32767.0)), -32767, 32767);
    int iy = clamp(int(round(p.y * 32767.0)), -32767, 32767);
    return (uint(ix) & 0xFFFFu) | ((uint(iy) & 0xFFFFu) << 16u);
}

float3 vcmOctDecode(uint e)
{
    int ix = int(e << 16u) >> 16;
    int iy = int(e) >> 16;
    float2 f = float2(float(ix), float(iy)) * (1.0 / 32767.0);
    float3 n = float3(f.x, f.y, 1.0 - abs(f.x) - abs(f.y));
    if (n.z < 0.0)
    {
        float2 s = float2(n.x >= 0.0 ? 1.0 : -1.0, n.y >= 0.0 ? 1.0 : -1.0);
        n.xy = (1.0 - abs(n.yx)) * s;
    }
    return normalize(n);
}

uint vcmPackHalf2(float a, float b)
{
    return (f32tof16(a) & 0xFFFFu) | ((f32tof16(b) & 0xFFFFu) << 16u);
}

float2 vcmUnpackHalf2(uint u)
{
    return float2(f16tof32(u & 0xFFFFu), f16tof32(u >> 16u));
}

// 3-variable Georgiev-Hachisuka VCM MIS recursion state.
struct VcmMisState
{
    float dVCM;
    float dVC;
    float dVM;
};

// Unpacked light subpath vertex (stored as 20 u32 words = 80 bytes in vcmLightVerts).
struct VcmLightVertex
{
    float3 pos;
    uint pathLen;   // s >= 2 (number of light vertices up to and including this one)
    uint flags;     // VCM_FLAG_*
    uint matIdx;
    float4 thr;     // RGB flux in xyz (4-wavelength spectral flux in Phase 3)
    float dVCM;
    float dVC;
    float dVM;
    float lambdaHero;
    float3 wo;      // unit vector pointing back toward previous light vertex y_{s-1}
    float3 ns;      // shading normal facing wo
    float3 ng;      // geometric normal facing wo
    float3 albedo;
    float rough;
    float metallic;
    float ior;
    float coat;
    float coatRough;
    uint guideKey;
};

void vcmStoreLightVertex(uint idx, VcmLightVertex v)
{
    uint o = idx * VCM_VERTEX_WORDS;
    vcmLightVerts[o + 0u] = asuint(v.pos.x);
    vcmLightVerts[o + 1u] = asuint(v.pos.y);
    vcmLightVerts[o + 2u] = asuint(v.pos.z);
    vcmLightVerts[o + 3u] = (v.pathLen & 0xFFu) | ((v.flags & 0xFFu) << 8u) | ((v.matIdx & 0xFFFFu) << 16u);
    vcmLightVerts[o + 4u] = asuint(v.thr.x);
    vcmLightVerts[o + 5u] = asuint(v.thr.y);
    vcmLightVerts[o + 6u] = asuint(v.thr.z);
    vcmLightVerts[o + 7u] = asuint(v.thr.w);
    vcmLightVerts[o + 8u] = asuint(v.dVCM);
    vcmLightVerts[o + 9u] = asuint(v.dVC);
    vcmLightVerts[o + 10u] = asuint(v.dVM);
    vcmLightVerts[o + 11u] = asuint(v.lambdaHero);
    vcmLightVerts[o + 12u] = vcmOctEncode(v.wo);
    vcmLightVerts[o + 13u] = vcmOctEncode(v.ns);
    vcmLightVerts[o + 14u] = vcmOctEncode(v.ng);
    vcmLightVerts[o + 15u] = vcmPackHalf2(v.albedo.x, v.albedo.y);
    vcmLightVerts[o + 16u] = vcmPackHalf2(v.albedo.z, v.rough);
    vcmLightVerts[o + 17u] = vcmPackHalf2(v.metallic, v.ior);
    vcmLightVerts[o + 18u] = vcmPackHalf2(v.coat, v.coatRough);
    vcmLightVerts[o + 19u] = v.guideKey;
}

// Fast 16-byte header load (pos + packed meta) for early rejection before loading the 80-byte vertex.
void vcmLoadLightVertexHeader(uint idx, out float3 pos, out uint pathLen, out uint flags)
{
    uint o = idx * VCM_VERTEX_WORDS;
    pos = float3(asfloat(vcmLightVerts[o + 0u]), asfloat(vcmLightVerts[o + 1u]), asfloat(vcmLightVerts[o + 2u]));
    uint meta = vcmLightVerts[o + 3u];
    pathLen = meta & 0xFFu;
    flags = (meta >> 8u) & 0xFFu;
}

// Partial vertex load for Vertex Merging (skips unused ns, dVC, and material fields).
void vcmLoadLightVertexForVm(
    uint idx,
    out float4 thr,
    out float dVCM,
    out float dVM,
    out float lambdaHero,
    out float3 wo,
    out float3 ng,
    out uint guideKey
)
{
    uint o = idx * VCM_VERTEX_WORDS;
    thr = float4(
        asfloat(vcmLightVerts[o + 4u]),
        asfloat(vcmLightVerts[o + 5u]),
        asfloat(vcmLightVerts[o + 6u]),
        asfloat(vcmLightVerts[o + 7u])
    );
    dVCM = asfloat(vcmLightVerts[o + 8u]);
    dVM = asfloat(vcmLightVerts[o + 10u]);
    lambdaHero = asfloat(vcmLightVerts[o + 11u]);
    wo = vcmOctDecode(vcmLightVerts[o + 12u]);
    ng = vcmOctDecode(vcmLightVerts[o + 14u]);
    guideKey = vcmLightVerts[o + 19u];
}

VcmLightVertex vcmLoadLightVertex(uint idx)
{
    uint o = idx * VCM_VERTEX_WORDS;
    VcmLightVertex v;
    v.pos = float3(asfloat(vcmLightVerts[o + 0u]), asfloat(vcmLightVerts[o + 1u]), asfloat(vcmLightVerts[o + 2u]));
    uint meta = vcmLightVerts[o + 3u];
    v.pathLen = meta & 0xFFu;
    v.flags = (meta >> 8u) & 0xFFu;
    v.matIdx = meta >> 16u;
    v.thr = float4(
        asfloat(vcmLightVerts[o + 4u]),
        asfloat(vcmLightVerts[o + 5u]),
        asfloat(vcmLightVerts[o + 6u]),
        asfloat(vcmLightVerts[o + 7u])
    );
    v.dVCM = asfloat(vcmLightVerts[o + 8u]);
    v.dVC = asfloat(vcmLightVerts[o + 9u]);
    v.dVM = asfloat(vcmLightVerts[o + 10u]);
    v.lambdaHero = asfloat(vcmLightVerts[o + 11u]);
    v.wo = vcmOctDecode(vcmLightVerts[o + 12u]);
    v.ns = vcmOctDecode(vcmLightVerts[o + 13u]);
    v.ng = vcmOctDecode(vcmLightVerts[o + 14u]);
    float2 rg = vcmUnpackHalf2(vcmLightVerts[o + 15u]);
    float2 br = vcmUnpackHalf2(vcmLightVerts[o + 16u]);
    float2 mi = vcmUnpackHalf2(vcmLightVerts[o + 17u]);
    float2 cc = vcmUnpackHalf2(vcmLightVerts[o + 18u]);
    v.albedo = float3(rg.x, rg.y, br.x);
    v.rough = br.y;
    v.metallic = mi.x;
    v.ior = mi.y;
    v.coat = cc.x;
    v.coatRough = cc.y;
    v.guideKey = vcmLightVerts[o + 19u];
    return v;
}

// Complete decoded surface interaction at a ray hit (shared by light and camera subpaths).
struct VcmHitInfo
{
    float3 hit;
    float3 p;       // terminator-offset shading origin on the viewer's side
    float3 nOut;    // geometric outward normal
    float3 ng;      // geometric normal facing wo
    float3 n;       // shading normal (smooth + normal map) facing wo
    float3 T;       // tangent
    float3 B;       // bitangent
    float3 albedo;
    float3 le;      // emitted radiance (already multiplied by texture, before spread)
    float metallic;
    float rough;
    float alpha;
    float alphaX;
    float alphaY;
    float transmission;
    float ior;
    float dispersion;
    float coat;
    float coatRough;
    float3 sheenColor;
    float sheenRough;
    float iridescence;
    float iridescenceIor;
    float iridescenceThickness;
    float3 volAbs;     // interior medium transmittance color per meter
    float volDensity;  // interior medium optical density (0 = none)
    bool outside;
    uint instIdx;
    uint primIdx;
    uint matIdx;
    float hitT;
};

// Decodes triangle geometry, smooth normals, textures, normal maps, anisotropy, and material
// parameters at a closest-hit, matching `pt_core.slang` conventions.
VcmHitInfo vcmDecodeHit(Hit hq, float3 org, float3 dir, float pathLen, float lambdaDisp)
{
    VcmHitInfo hi = (VcmHitInfo)0;
    hi.instIdx = hq.inst;
    hi.primIdx = hq.prim;
    hi.hitT = hq.t;

    uint inst = hq.inst * 16u;
    uint tri = instances[inst + 1u] + 3u * hq.prim;
    uint vo = instances[inst];
    uint i0 = indices[tri] + vo;
    uint i1 = indices[tri + 1u] + vo;
    uint i2 = indices[tri + 2u] + vo;
    InstXform xf = loadInstXform(inst + 4u);
    float3 p0 = xformPoint(xf, vertexPos(i0));
    float3 p1 = xformPoint(xf, vertexPos(i1));
    float3 p2 = xformPoint(xf, vertexPos(i2));
    float3 e1 = p1 - p0;
    float3 e2 = p2 - p0;
    float3 nOut = normalize(cross(e1, e2));
    float3 wo = -dir;
    bool outside = dot(nOut, wo) > 0.0;
    float3 ng = outside ? nOut : -nOut;
    float3 hit = org + dir * hq.t;
    float b1 = hq.bary.x;
    float b2 = hq.bary.y;
    float b0 = 1.0 - b1 - b2;

    float3 p = offsetRayT(hit, ng, hq.t);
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
        p = offsetRayT(shadingPointOffset(hit, p0, p1, p2, n0, n1, n2, b1, b2, ng), ng, hq.t);
    }
    float3 n = outside ? ns : -ns;

    uint matIdx = instances[inst + 2u];
    uint mi = matIdx * 48u;
    uint matFlags = asuint(materials[mi + 35u]);
    float3 albedo = float3(materials[mi], materials[mi + 1u], materials[mi + 2u]);
    if ((matFlags & 1u) != 0u)
    {
        float3 c0 = float3(uvs[8u * i0 + 4u], uvs[8u * i0 + 5u], uvs[8u * i0 + 6u]);
        float3 c1 = float3(uvs[8u * i1 + 4u], uvs[8u * i1 + 5u], uvs[8u * i1 + 6u]);
        float3 c2 = float3(uvs[8u * i2 + 4u], uvs[8u * i2 + 5u], uvs[8u * i2 + 6u]);
        albedo *= b0 * c0 + b1 * c1 + b2 * c2;
    }

    uint texBase = uint(materials[mi + 10u]);
    uint texMR = uint(materials[mi + 11u]);
    uint texEm = uint(materials[mi + 12u]);
    uint texNm = uint(materials[mi + 13u]);
    float aniso = clamp(materials[mi + 32u], 0.0, 1.0);
    float anisoRot = materials[mi + 33u];
    uint texAniso = uint(materials[mi + 34u]);
    uint texCoat = uint(materials[mi + 36u]);
    uint texCoatRough = uint(materials[mi + 37u]);
    uint texSheenCol = uint(materials[mi + 38u]);
    uint texSheenRough = uint(materials[mi + 39u]);
    uint texTrans = uint(materials[mi + 40u]);
    uint texIrid = uint(materials[mi + 46u]);
    uint texIridThick = uint(materials[mi + 47u]);

    float2 texRM = float2(1.0);
    float3 texEmission = float3(1.0);
    float3 anisoTexVal = float3(1.0, 0.5, 1.0);
    float texCoatMul = 1.0;
    float texCoatRoughMul = 1.0;
    float3 texSheenColMul = float3(1.0);
    float texSheenRoughMul = 1.0;
    float texTransMul = 1.0;
    float texIridMul = 1.0;
    float texIridThickVal = 1.0;
    float3 uvTg = float3(0.0);
    bool hasUvTg = false;

    if (texBase + texMR + texEm + texNm + texAniso + texCoat + texCoatRough + texSheenCol + texSheenRough + texTrans + texIrid + texIridThick > 0u || aniso > 1.0e-4)
    {
        float2 uv0 = float2(uvs[8u * i0], uvs[8u * i0 + 1u]);
        float2 uv1 = float2(uvs[8u * i1], uvs[8u * i1 + 1u]);
        float2 uv2 = float2(uvs[8u * i2], uvs[8u * i2 + 1u]);
        float2 uv = uv0 + b1 * (uv1 - uv0) + b2 * (uv2 - uv0);
        float2 d1 = uv1 - uv0;
        float2 d2 = uv2 - uv0;
        float uvPerWorld = sqrt(abs(d1.x * d2.y - d1.y * d2.x) / max(length(cross(e1, e2)), 1.0e-20));
        float footprint = pathLen * pf(27) / max(abs(dot(nOut, dir)), 0.1) * uvPerWorld;
        if (texBase > 0u)
        {
            float2 baseUv = uv;
            if ((matFlags & 2u) != 0u)
            {
                float2 u10 = float2(uvs[8u * i0 + 2u], uvs[8u * i0 + 3u]);
                float2 u11 = float2(uvs[8u * i1 + 2u], uvs[8u * i1 + 3u]);
                float2 u12 = float2(uvs[8u * i2 + 2u], uvs[8u * i2 + 3u]);
                baseUv = u10 + b1 * (u11 - u10) + b2 * (u12 - u10);
            }
            albedo *= sampleTexture(texBase - 1u, baseUv, footprint);
        }
        if (texMR > 0u)
            texRM = sampleTexture(texMR - 1u, uv, footprint).yz;
        if (texEm > 0u)
            texEmission = sampleTexture(texEm - 1u, uv, footprint);
        if (texAniso > 0u)
            anisoTexVal = sampleTexture(texAniso - 1u, uv, footprint);
        if (texCoat > 0u)
            texCoatMul = sampleTexture(texCoat - 1u, uv, footprint).x;
        if (texCoatRough > 0u)
            texCoatRoughMul = sampleTexture(texCoatRough - 1u, uv, footprint).y;
        if (texSheenCol > 0u)
            texSheenColMul = sampleTexture(texSheenCol - 1u, uv, footprint);
        if (texSheenRough > 0u)
            texSheenRoughMul = sampleTexture(texSheenRough - 1u, uv, footprint).x;
        if (texTrans > 0u)
            texTransMul = sampleTexture(texTrans - 1u, uv, footprint).x;
        if (texIrid > 0u)
            texIridMul = sampleTexture(texIrid - 1u, uv, footprint).x;
        if (texIridThick > 0u)
            texIridThickVal = sampleTexture(texIridThick - 1u, uv, footprint).y;
        if (texNm > 0u || aniso > 1.0e-4)
        {
            float det = d1.x * d2.y - d2.x * d1.y;
            float3 dPdu = (e1 * d2.y - e2 * d1.y) / det;
            float3 dPdv = (e2 * d1.x - e1 * d2.x) / det;
            float3 tg = dPdu - ns * dot(ns, dPdu);
            if (abs(det) > 1.0e-20 && dot(tg, tg) > 1.0e-20)
            {
                tg = normalize(tg);
                uvTg = tg;
                hasUvTg = true;
                if (texNm > 0u)
                {
                    float3 bt = cross(ns, tg);
                    if (dot(bt, dPdv) > 0.0)
                        bt = -bt;
                    float3 nt = sampleTexture(texNm - 1u, uv, footprint) * 2.0 - 1.0;
                    ns = normalize(nt.x * materials[mi + 14u] * tg + nt.y * materials[mi + 14u] * bt + nt.z * ns);
                    n = outside ? ns : -ns;
                }
            }
        }
    }

    float woN = dot(n, wo);
    if (woN < 0.05)
        n = normalize(n + wo * (0.05 - woN));

    float metallic = clamp(materials[mi + 6u] * texRM.y, 0.0, 1.0);
    float rough = clamp(materials[mi + 7u] * texRM.x, 0.0, 1.0);
    float transmission = clamp(materials[mi + 8u] * texTransMul, 0.0, 1.0);
    float ior = materials[mi + 9u];
    float dispersion = materials[mi + 21u];
    if (dispersion > 0.0 && transmission > 0.0 && lambdaDisp > 0.0)
        ior = dispersiveIorNm(ior, dispersion, lambdaDisp);

    float alpha = max(rough * rough, 1.0e-3);
    float3 T, B;
    float alphaX = alpha;
    float alphaY = alpha;
    if (aniso > 1.0e-4)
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
        if (texAniso > 0u)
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
        T = normalize(dir2.x * T + dir2.y * B);
        B = cross(n, T);
        alphaX = max(lerp(alpha, 1.0, aniso * aniso), 1.0e-3);
        alphaY = alpha;
    }
    else
    {
        basis(n, T, B);
    }

    hi.hit = hit;
    hi.p = p;
    hi.nOut = nOut;
    hi.ng = ng;
    hi.n = n;
    hi.T = T;
    hi.B = B;
    hi.albedo = albedo;
    hi.le = float3(materials[mi + 3u], materials[mi + 4u], materials[mi + 5u]) * texEmission;
    hi.metallic = metallic;
    hi.rough = rough;
    hi.alpha = alpha;
    hi.alphaX = alphaX;
    hi.alphaY = alphaY;
    hi.transmission = transmission;
    hi.ior = ior;
    hi.dispersion = dispersion;
    hi.coat = outside ? clamp(materials[mi + 15u] * texCoatMul, 0.0, 1.0) : 0.0;
    hi.coatRough = clamp(materials[mi + 16u] * texCoatRoughMul, 0.0, 1.0);
    hi.sheenColor = outside ? (float3(materials[mi + 18u], materials[mi + 19u], materials[mi + 20u]) * texSheenColMul) : float3(0.0);
    hi.sheenRough = max(materials[mi + 17u] * texSheenRoughMul, 0.07);
    hi.iridescence = outside ? clamp(materials[mi + 42u] * texIridMul, 0.0, 1.0) : 0.0;
    hi.iridescenceIor = max(materials[mi + 43u], 1.0);
    hi.iridescenceThickness = lerp(materials[mi + 44u], materials[mi + 45u], texIridThickVal);
    hi.volAbs = clamp(float3(materials[mi + 28u], materials[mi + 29u], materials[mi + 30u]), float3(0.0), float3(1.0));
    hi.volDensity = max(materials[mi + 31u], 0.0);
    hi.outside = outside;
    hi.matIdx = matIdx;
    return hi;
}

// Builds a `Surface` evaluated from viewing direction `woW` (camera-side direction for exact PT parity).
Surface vcmMakeSurface(VcmHitInfo hi, float3 woW, out float3 woL)
{
    woL = float3(dot(woW, hi.T), dot(woW, hi.B), max(dot(woW, hi.n), 1.0e-4));
    Surface s;
    s.albedo = hi.albedo;
    s.metallic = hi.metallic;
    s.alpha = hi.alpha;
    s.alphaX = hi.alphaX;
    s.alphaY = hi.alphaY;
    s.transmission = hi.transmission;
    s.ior = hi.ior;
    s.eta = hi.outside ? hi.ior : (1.0 / hi.ior);
    s.fSel = fresnelDielectric(woL.z, hi.ior);
    float alphaEff = sqrt(0.5 * (hi.alphaX * hi.alphaX + hi.alphaY * hi.alphaY));
    s.fSelEval = (params[29] != 0u && hi.transmission < 1.0)
        ? (s.fSel * ggxAlbedo(woL.z, alphaEff))
        : s.fSel;
    s.tComp = 1.0;
    if (params[29] != 0u && hi.transmission > 0.0 && hi.rough > 0.0)
        s.tComp = 1.0 / max(dielectricAlbedo(woL.z, hi.rough, hi.ior, hi.outside), 0.1);
    s.coat = hi.coat;
    s.coatAlpha = max(hi.coatRough * hi.coatRough, 1.0e-3);
    float coatF = fresnelDielectric(woL.z, 1.5);
    s.coatP = s.coat * coatF;
    s.coatAtten = (params[29] != 0u && s.coat > 0.0)
        ? (s.coatP * ggxAlbedo(woL.z, s.coatAlpha))
        : s.coatP;
    s.sheenColor = hi.sheenColor;
    float sheenMax = max(s.sheenColor.x, max(s.sheenColor.y, s.sheenColor.z));
    s.sheenAlpha = hi.sheenRough * hi.sheenRough;
    s.sheenP = sheenMax > 0.0 ? sheenMax * sheenAlbedo(woL.z, hi.sheenRough) : 0.0;
    s.iridescence = hi.iridescence;
    s.iridescenceIor = hi.iridescenceIor;
    s.iridescenceThickness = hi.iridescenceThickness;
    if (s.iridescence > 0.0 && hi.metallic < 1.0 && hi.transmission < 1.0)
    {
        float3 fIridV = evalThinFilmFresnelRgb(woL.z, s.iridescenceIor, s.iridescenceThickness, hi.ior, 0.0, hi.albedo);
        float fIridMax = clamp(max(fIridV.x, max(fIridV.y, fIridV.z)), 0.02, 0.99);
        s.fSel = lerp(s.fSel, fIridMax, s.iridescence);
        s.fSelEval = (params[29] != 0u) ? (s.fSel * ggxAlbedo(woL.z, alphaEff)) : s.fSel;
    }
    return s;
}

// Reconstructs a `Surface` from a stored `VcmLightVertex` for a given camera-side direction `woCamW`.
Surface vcmMakeLightVertSurface(VcmLightVertex lv, float3 woCamW, out float3 T, out float3 B, out float3 woCamL)
{
    basis(lv.ns, T, B);
    woCamL = float3(dot(woCamW, T), dot(woCamW, B), max(dot(woCamW, lv.ns), 1.0e-4));
    bool outside = (lv.flags & VCM_FLAG_OUTSIDE) != 0u;
    uint mi = lv.matIdx * 48u;
    float alpha = max(lv.rough * lv.rough, 1.0e-3);
    float transmission = clamp(materials[mi + 8u], 0.0, 1.0);
    Surface s;
    s.albedo = lv.albedo;
    s.metallic = lv.metallic;
    s.alpha = alpha;
    s.alphaX = alpha;
    s.alphaY = alpha;
    s.transmission = transmission;
    s.ior = lv.ior;
    s.eta = outside ? lv.ior : (1.0 / lv.ior);
    s.fSel = fresnelDielectric(woCamL.z, lv.ior);
    s.fSelEval = (params[29] != 0u && transmission < 1.0)
        ? (s.fSel * ggxAlbedo(woCamL.z, alpha))
        : s.fSel;
    s.tComp = 1.0;
    if (params[29] != 0u && transmission > 0.0 && lv.rough > 0.0)
        s.tComp = 1.0 / max(dielectricAlbedo(woCamL.z, lv.rough, lv.ior, outside), 0.1);
    s.coat = lv.coat;
    s.coatAlpha = max(lv.coatRough * lv.coatRough, 1.0e-3);
    float coatF = fresnelDielectric(woCamL.z, 1.5);
    s.coatP = s.coat * coatF;
    s.coatAtten = (params[29] != 0u && s.coat > 0.0)
        ? (s.coatP * ggxAlbedo(woCamL.z, s.coatAlpha))
        : s.coatP;
    s.sheenColor = outside ? float3(materials[mi + 18u], materials[mi + 19u], materials[mi + 20u]) : float3(0.0);
    float sheenMax = max(s.sheenColor.x, max(s.sheenColor.y, s.sheenColor.z));
    float sheenR = max(materials[mi + 17u], 0.07);
    s.sheenAlpha = sheenR * sheenR;
    s.sheenP = sheenMax > 0.0 ? sheenMax * sheenAlbedo(woCamL.z, sheenR) : 0.0;
    s.iridescence = outside ? clamp(materials[mi + 42u], 0.0, 1.0) : 0.0;
    s.iridescenceIor = max(materials[mi + 43u], 1.0);
    s.iridescenceThickness = materials[mi + 45u];
    if (s.iridescence > 0.0 && lv.metallic < 1.0 && transmission < 1.0)
    {
        float3 fIridV = evalThinFilmFresnelRgb(woCamL.z, s.iridescenceIor, s.iridescenceThickness, lv.ior, 0.0, lv.albedo);
        float fIridMax = clamp(max(fIridV.x, max(fIridV.y, fIridV.z)), 0.02, 0.99);
        s.fSel = lerp(s.fSel, fIridMax, s.iridescence);
        s.fSelEval = (params[29] != 0u) ? (s.fSel * ggxAlbedo(woCamL.z, alpha)) : s.fSel;
    }
    return s;
}

// True when a surface has no connectable smooth lobe (pure mirror or sharp dielectric glass).
bool vcmIsPureSpecular(Surface s)
{
    bool sharpBase = max(s.alphaX, s.alphaY) < VCM_SPECULAR_ALPHA;
    bool sharpCoat = (s.coat <= 0.0) || (s.coatAlpha < VCM_SPECULAR_ALPHA);
    bool noDiffuse = (s.metallic >= 0.999) || (s.transmission >= 0.999);
    bool noSheen = (s.sheenP <= 1.0e-4);
    return sharpBase && sharpCoat && noDiffuse && noSheen;
}

// Result of sampling a surface BSDF on either a camera path (`isLightPath == false`) or a
// light path (`isLightPath == true`).
struct VcmBsdfSample
{
    bool ok;
    float3 wiWorld;
    float3 weight;     // throughput multiplier
    float pdfFwd;      // forward directional PDF (solid angle)
    float pdfRev;      // reverse directional PDF (solid angle)
    float cosOut;      // |dot(n, wiWorld)|
    bool isDelta;      // true for refractions or pure-specular delta events
    bool refracted;
    uint lobeCls;      // 0 diffuse, 1 specular, 2 transmission
};

VcmBsdfSample vcmSampleBsdf(VcmHitInfo hi, float3 woW, bool isLightPath, inout Rng rng)
{
    VcmBsdfSample res = (VcmBsdfSample)0;
    float3 woL;
    Surface surf = vcmMakeSurface(hi, woW, woL);
    float coatF = fresnelDielectric(woL.z, 1.5);
    float coatBaseScale = (1.0 - surf.coatAtten) / max(1.0 - surf.coatP, 1.0e-4);
    float diffMsScale = (1.0 - surf.fSelEval) / max(1.0 - surf.fSel, 1.0e-4);

    float uc = surf.coat > 0.0 ? rng.next() : 1.0;
    float us = surf.sheenP > 0.0 ? rng.next() : 1.0;
    float lobe = rng.next();
    float u1 = rng.next();
    float u2 = rng.next();
    float u3 = rng.next();

    float3 wiL = float3(0.0, 0.0, 1.0);
    float3 w = float3(1.0);
    bool ok = true;
    bool refracted = false;
    uint lobeCls = 1u;

    if (uc < surf.coatP)
    {
        float3 h = sampleVndf(woL, surf.coatAlpha, u1, u2);
        float woh = dot(woL, h);
        wiL = 2.0 * woh * h - woL;
        ok = wiL.z > 0.0;
        w = float3(fresnelDielectric(woh, 1.5) / max(coatF, 1.0e-5) * G1(max(wiL.z, 0.0), surf.coatAlpha));
    }
    else if (us < surf.sheenP)
    {
        wiL = cosineLocal(u1, u2);
        float3 hh = normalize(woL + wiL);
        w = surf.sheenColor * sheenCore(woL.z, wiL.z, hh.z, surf.sheenAlpha) * PI / max(wiL.z * surf.sheenP, 1.0e-6) * coatBaseScale;
    }
    else if (lobe < surf.metallic)
    {
        float3 h = sampleVndfAniso(woL, surf.alphaX, surf.alphaY, u1, u2);
        float woh = dot(woL, h);
        wiL = 2.0 * woh * h - woL;
        ok = wiL.z > 0.0;
        float3 fM = schlick(surf.albedo, woh);
        if (surf.iridescence > 0.0)
            fM = lerp(fM, evalThinFilmFresnelRgb(woh, surf.iridescenceIor, surf.iridescenceThickness, surf.ior, 1.0, surf.albedo), surf.iridescence);
        w = fM * multiscatterFactor(surf, woL.z) * G1Aniso(wiL, surf.alphaX, surf.alphaY) * coatBaseScale;
    }
    else if (lobe < surf.metallic + (1.0 - surf.metallic) * surf.transmission)
    {
        float3 h = sampleVndfAniso(woL, surf.alphaX, surf.alphaY, u1, u2);
        float woh = dot(woL, h);
        float fDie = fresnelDielectric(woh, surf.eta);
        float3 fTint = (surf.iridescence > 0.0)
            ? lerp(float3(fDie), evalThinFilmFresnelRgb(woh, surf.iridescenceIor, surf.iridescenceThickness, surf.ior, 0.0, surf.albedo), surf.iridescence)
            : float3(fDie);
        if (u3 < fDie)
        {
            wiL = 2.0 * woh * h - woL;
            ok = wiL.z > 0.0;
            w = (fTint / max(fDie, 1.0e-4)) * (G1Aniso(wiL, surf.alphaX, surf.alphaY) * surf.tComp * coatBaseScale);
        }
        else
        {
            float r = 1.0 / surf.eta;
            float k = 1.0 - r * r * (1.0 - woh * woh);
            wiL = -woL * r + (r * woh - sqrt(max(k, 0.0))) * h;
            ok = wiL.z < 0.0 && k > 0.0;
            refracted = true;
            lobeCls = 2u;
            // Camera paths transport radiance (scales by (n_i/n_t)^2 = r^2 across interface).
            // Light paths transport flux (etendue invariant: factor is 1.0, NOT r^2!).
            float etaScale = isLightPath ? 1.0 : (r * r);
            w = surf.albedo * ((1.0 - fTint) / max(1.0 - fDie, 1.0e-4)) * (G1Aniso(wiL, surf.alphaX, surf.alphaY) * etaScale * surf.tComp * coatBaseScale);
        }
    }
    else if (u3 < surf.fSel)
    {
        float3 h = sampleVndfAniso(woL, surf.alphaX, surf.alphaY, u1, u2);
        float woh = dot(woL, h);
        wiL = 2.0 * woh * h - woL;
        ok = wiL.z > 0.0;
        float3 fD = float3(fresnelDielectric(woh, surf.ior));
        if (surf.iridescence > 0.0)
            fD = lerp(fD, evalThinFilmFresnelRgb(woh, surf.iridescenceIor, surf.iridescenceThickness, surf.ior, 0.0, surf.albedo), surf.iridescence);
        w = (fD / max(surf.fSel, 1.0e-5)) * (G1Aniso(wiL, surf.alphaX, surf.alphaY) * coatBaseScale);
    }
    else
    {
        wiL = cosineLocal(u1, u2);
        w = surf.albedo * (diffMsScale * coatBaseScale);
        lobeCls = 0u;
    }

    if (!ok)
        return res;

    float3 wiWorld = normalize(wiL.x * hi.T + wiL.y * hi.B + wiL.z * hi.n);
    float side = dot(wiWorld, hi.ng);
    if (refracted ? (side >= 0.0) : (side <= 0.0))
        return res;

    bool pureSpec = vcmIsPureSpecular(surf);
    bool isDelta = refracted || pureSpec;
    float cosOut = max(abs(wiL.z), 1.0e-4);

    float pdfFwd = 1.0;
    float pdfRev = 1.0;
    if (!isDelta)
    {
        pdfFwd = max(reflectivePdf(surf, woL, wiL), 1.0e-6);
        float3 revWoL;
        Surface revSurf = vcmMakeSurface(hi, wiWorld, revWoL);
        pdfRev = max(reflectivePdf(revSurf, revWoL, woL), 1.0e-6);

        if (isLightPath)
        {
            // Exact adjoint BSDF evaluation: evaluate camera-side BSDF f(wiWorld, woW) * |woW . n_s|
            // divided by pdfFwd, times the Veach shading-normal ratio |wiWorld . n_g| / |woW . n_g|.
            // This matches Verion PT bit-for-bit even with non-reciprocal multiscatter GGX/fSel.
            float3 fCamCos = evalReflective(revSurf, revWoL, woL);
            float geoRatio = abs(dot(wiWorld, hi.ng)) / max(abs(dot(woW, hi.ng)), 1.0e-4);
            w = (fCamCos / pdfFwd) * geoRatio;
        }
    }
    else if (isLightPath)
    {
        // For delta/refractive light bounces, apply Veach's non-symmetric shading-normal correction
        // when shading normal differs from geometric normal (clamped to prevent grazing fireflies).
        float num = abs(dot(woW, hi.n)) * abs(dot(wiWorld, hi.ng));
        float den = max(abs(dot(woW, hi.ng)) * abs(dot(wiWorld, hi.n)), 1.0e-4);
        w *= clamp(num / den, 0.0, 4.0);
    }

    res.ok = true;
    res.wiWorld = wiWorld;
    res.weight = w;
    res.pdfFwd = pdfFwd;
    res.pdfRev = pdfRev;
    res.cosOut = cosOut;
    res.isDelta = isDelta;
    res.refracted = refracted;
    res.lobeCls = lobeCls;
    return res;
}

// Henyey-Greenstein phase function (normalized to integral = 1 over the unit sphere).
float vcmHgPhase(float cosTheta, float g)
{
    float g2 = g * g;
    float denom = max(1.0 + g2 - 2.0 * g * cosTheta, 1.0e-4);
    return (1.0 - g2) / (4.0 * PI * denom * sqrt(denom));
}

// Physical Beer-Lambert absorption coefficient sigma_a (m^-1) from per-meter transmittance color
// `volAbs` and optical density `volDensity`. Clear white (1,1,1) -> sigma_a = 0.
float3 vcmBeerLambertSigmaA(float3 volAbs, float volDensity)
{
    return -log(max(volAbs, float3(0.002))) * volDensity;
}

// Camera projection for a 3D volumetric scatter vertex (omnidirectional: no surface normal check).
VcmCamProj vcmProjectVolumeToCamera(float3 worldPos, inout Rng rng)
{
    float3 cp = float3(pf(11), pf(15), pf(19));
    float3 toCam = normalize(cp - worldPos);
    return vcmProjectToCamera(worldPos, toCam, rng);
}

// Camera projection for t=1 Light Tracing (supports Perspective, Thin-Lens DoF, Lens Shift,
// Orthographic, and Render Regions).
struct VcmCamProj
{
    bool valid;
    uint px;
    uint py;
    uint pixel;
    float3 lensPos;
    float3 dirToCam;
    float distToCam;
    float cameraPdfW;  // solid-angle PDF of camera ray inside this pixel: 1 / (A_pix * cos^3)
    float cameraPdfA;  // surface-area PDF at the light vertex: cameraPdfW * cosGeoCam / dist^2
};

float3 vcmWorldToCam(float3 p)
{
    return float3(
        vpf(32) * p.x + vpf(33) * p.y + vpf(34) * p.z + vpf(35),
        vpf(36) * p.x + vpf(37) * p.y + vpf(38) * p.z + vpf(39),
        vpf(40) * p.x + vpf(41) * p.y + vpf(42) * p.z + vpf(43)
    );
}

VcmCamProj vcmProjectToCamera(float3 worldPos, float3 ng, inout Rng rng)
{
    VcmCamProj outP = (VcmCamProj)0;
    uint w = params[0];
    uint h = params[1];
    uint fullW = params[108] > 0u ? params[108] : w;
    uint fullH = params[109] > 0u ? params[109] : h;
    float tanHalf = pf(2);
    float pixelAspect = pf(105) > 0.0 ? pf(105) : 1.0;
    float aspect = (float(fullW) / float(fullH)) * pixelAspect;
    bool isOrtho = (params[100] & 1u) != 0u;

    float3 cx = float3(pf(8), pf(12), pf(16));
    float3 cy = float3(pf(9), pf(13), pf(17));
    float3 cz = float3(pf(10), pf(14), pf(18));
    float3 cp = float3(pf(11), pf(15), pf(19));

    float3 pCam = vcmWorldToCam(worldPos);
    if (pCam.z >= -1.0e-5)
        return outP;

    float clipNear = pf(101);
    float clipFar = pf(102);
    float camZ = -pCam.z;
    if ((clipNear > 0.0 && camZ < clipNear) || (clipFar > 0.0 && camZ > clipFar))
        return outP;

    float aperture = pf(3);
    float focusDist = pf(4);
    float2 lp = float2(0.0);
    if (aperture > 0.0)
        lp = sampleAperture(float2(rng.next(), rng.next()), aperture, params[103], pf(104));

    float u, v;
    float3 lensWorld;
    float3 dirToCam;
    float distToCam;
    float cosAtCam;
    float pixelArea = vpf(21);

    if (isOrtho)
    {
        if (aperture > 0.0)
        {
            float tFoc = -focusDist / pCam.z;
            // For orthographic thin-lens: ray passes through (u, v, -focus) from (u+lp.x, v+lp.y, 0).
            float s = camZ / max(focusDist, 1.0e-4);
            u = pCam.x - lp.x * (1.0 - s);
            v = pCam.y - lp.y * (1.0 - s);
            lensWorld = cp + cx * (u + lp.x) + cy * (v + lp.y);
            float3 toL = lensWorld - worldPos;
            distToCam = length(toL);
            if (distToCam < 1.0e-5)
                return outP;
            dirToCam = toL / distToCam;
            cosAtCam = max(dot(-dirToCam, -cz), 1.0e-4);
        }
        else
        {
            u = pCam.x;
            v = pCam.y;
            lensWorld = cp + cx * u + cy * v;
            distToCam = camZ;
            dirToCam = normalize(cz);
            cosAtCam = 1.0;
        }
    }
    else
    {
        lensWorld = cp + cx * lp.x + cy * lp.y;
        float3 dCam = pCam - float3(lp.x, lp.y, 0.0);
        if (dCam.z >= -1.0e-5)
            return outP;
        if (aperture > 0.0)
        {
            float tFocus = -focusDist / dCam.z;
            float3 pFocus = float3(lp.x, lp.y, 0.0) + dCam * tFocus;
            u = pFocus.x / max(focusDist, 1.0e-4);
            v = pFocus.y / max(focusDist, 1.0e-4);
        }
        else
        {
            u = dCam.x / (-dCam.z);
            v = dCam.y / (-dCam.z);
        }
        float3 toL = lensWorld - worldPos;
        distToCam = length(toL);
        if (distToCam < 1.0e-5)
            return outP;
        dirToCam = toL / distToCam;
        cosAtCam = dot(-dirToCam, -cz);
        if (cosAtCam <= 1.0e-4)
            return outP;
    }

    float ndcX = u / max(aspect * tanHalf, 1.0e-6) - pf(39);
    float ndcY = v / max(tanHalf, 1.0e-6) - pf(40);
    float fpx = 0.5 * (ndcX + 1.0) * float(fullW);
    float fpy = 0.5 * (1.0 - ndcY) * float(fullH);
    float rx = fpx - float(params[106]);
    float ry = fpy - float(params[107]);
    if (rx < 0.0 || ry < 0.0 || rx >= float(w) || ry >= float(h))
        return outP;

    uint px = min(uint(rx), w - 1u);
    uint py = min(uint(ry), h - 1u);
    float cosGeoCam = dot(ng, dirToCam);
    if (cosGeoCam <= 1.0e-5)
        return outP;

    float cameraPdfW = isOrtho ? (1.0 / max(pixelArea, 1.0e-12)) : (1.0 / max(pixelArea * cosAtCam * cosAtCam * cosAtCam, 1.0e-12));
    float cameraPdfA = isOrtho ? (cameraPdfW * cosGeoCam) : (cameraPdfW * cosGeoCam / max(distToCam * distToCam, 1.0e-10));

    outP.valid = true;
    outP.px = px;
    outP.py = py;
    outP.pixel = py * w + px;
    outP.lensPos = lensWorld;
    outP.dirToCam = dirToCam;
    outP.distToCam = distToCam;
    outP.cameraPdfW = cameraPdfW;
    outP.cameraPdfA = cameraPdfA;
    return outP;
}

// Camera ray directional PDF inside one pixel: 1 / (A_pix * cos^3) for perspective.
float vcmCameraRayPdfW(float3 rayDir)
{
    float pixelArea = vpf(21);
    bool isOrtho = (params[100] & 1u) != 0u;
    if (isOrtho)
        return 1.0 / max(pixelArea, 1.0e-12);
    float3 camFwd = normalize(-float3(pf(10), pf(14), pf(18)));
    float cosCam = max(dot(rayDir, camFwd), 1.0e-4);
    return 1.0 / max(pixelArea * cosCam * cosCam * cosCam, 1.0e-12);
}

// Unified light emission sample across all light types (Point, Spot, Directional, Area Emitter,
// HDRI Environment Map, and Uniform Sky).
struct VcmLightEmission
{
    bool valid;
    float3 org;
    float3 dir;
    float3 thr;        // initial flux throughput (watts)
    VcmMisState mis;
    bool isFinite;
    bool isDelta;
    uint lightLinkMask; // light link mask for filtering at first hit
    uint guideKey;      // (lightSlot << 16) | octBin for Phase-2 online guiding
};

// Uniform disk sampling on radius `r`.
float2 vcmConcentricDisk(float u1, float u2)
{
    float r = sqrt(u1);
    float phi = 2.0 * PI * u2;
    return float2(r * cos(phi), r * sin(phi));
}

// Evaluates background emission radiance and PDF for direction `dirToSky` (pointing toward sky).
void vcmEvalBackground(float3 dirToSky, out float3 le, out float pdfDir, out float directPdfW, out float emissionPdfW)
{
    float3 sky = float3(pf(20), pf(21), pf(22));
    bool hasEnv = params[24] > 0u;
    uint emitterCount = params[23];
    float pEnvNee = (hasEnv || any(sky > 0.0)) ? (emitterCount > 0u ? 0.5 : 1.0) : 0.0;
    float pBgEmit = vpf(15);
    float sceneRadius = vpf(7);
    float pdfPos = 1.0 / (PI * sceneRadius * sceneRadius);

    if (hasEnv)
    {
        le = envRadiance(dirToSky) + sky;
        pdfDir = envPdf(dirToSky);
    }
    else
    {
        le = sky;
        pdfDir = any(sky > 0.0) ? (1.0 / (4.0 * PI)) : 0.0;
    }
    directPdfW = pEnvNee * pdfDir;
    emissionPdfW = pBgEmit * pdfDir * pdfPos;
}

VcmLightEmission vcmSampleLightEmission(inout Rng rng)
{
    VcmLightEmission em = (VcmLightEmission)0;
    float pAnalytic = vpf(13);
    float pEmitter = vpf(14);
    float pBg = vpf(15);
    float misVcWeight = vpf(12);
    if (pAnalytic + pEmitter + pBg <= 0.0)
        return em;

    float uCat = rng.next();
    uint realLights = vcmParams[16];
    uint emitterCount = params[23];
    float3 sceneCenter = float3(vpf(4), vpf(5), vpf(6));
    float sceneRadius = vpf(7);

    if (realLights > 0u && uCat < pAnalytic)
    {
        // Pick one analytic light using its power-weighted alias table.
        uint li = sampleAlias(vcmLightWeights, realLights, realLights, rng.next());
        float lSelPdf = vcmLightWeights[li];
        float lightPickProb = pAnalytic * lSelPdf;
        uint o = li * 20u;
        uint kind = lights[o];
        float3 col = float3(asfloat(lights[o + 1u]), asfloat(lights[o + 2u]), asfloat(lights[o + 3u])) * asfloat(lights[o + 4u]);
        float3 vec = float3(asfloat(lights[o + 5u]), asfloat(lights[o + 6u]), asfloat(lights[o + 7u]));
        em.lightLinkMask = lights[o + 14u];
        em.isDelta = true;

        if (kind == 1u)
        {
            // Directional light (infinite, delta direction): defensive 50/50 disk guiding onto
            // caustic-caster bounding disks vs full scene bounding disk.
            float3 dir = normalize(vec);
            float3 lt, lb;
            basis(dir, lt, lb);
            uint casterCount = vcmGuideEnabled() ? vcmParams[20] : 0u;
            float3 orgPos;
            if (casterCount > 0u && rng.next() < 0.5)
            {
                uint ci = min(uint(rng.next() * float(casterCount)), casterCount - 1u);
                float4 sph = vcmLoadCaster(ci);
                float2 disk = vcmConcentricDisk(rng.next(), rng.next()) * sph.w;
                // Place ray origin outside scene bounding sphere along -dir so it never starts inside geometry.
                float backDist = max(sceneRadius, length(sph.xyz - sceneCenter) + sph.w) + 0.1;
                orgPos = sph.xyz - dir * backDist + lt * disk.x + lb * disk.y;
            }
            else
            {
                float2 disk = vcmConcentricDisk(rng.next(), rng.next()) * sceneRadius;
                orgPos = sceneCenter - dir * sceneRadius + lt * disk.x + lb * disk.y;
            }
            float pdfPos = vcmDirLightPosPdf(orgPos, dir);
            float emissionPdfW = lightPickProb * pdfPos;
            // NEE loops deterministically over every analytic light (directPdfW = 1.0).
            float directPdfW = 1.0;

            em.valid = emissionPdfW > 1.0e-12;
            em.org = orgPos;
            em.dir = dir;
            em.thr = col / max(emissionPdfW, 1.0e-12);
            em.isFinite = false;
            em.mis.dVCM = vcmMis(directPdfW / max(emissionPdfW, 1.0e-12));
            em.mis.dVC = 0.0;
            em.mis.dVM = 0.0;
            em.guideKey = ((li & 0xFu) << 16u) | vcmDirToGuideBin(dir);
        }
        else if (kind == 2u)
        {
            // Spot light (finite, delta position): defensive cone guiding toward caustic casters.
            float3 axis = normalize(float3(asfloat(lights[o + 8u]), asfloat(lights[o + 9u]), asfloat(lights[o + 10u])));
            float scale = asfloat(lights[o + 11u]);
            float offset = asfloat(lights[o + 12u]);
            float cosOuter = clamp(-offset / max(scale, 1.0e-5), -1.0, 0.9999);
            float pdfDir;
            float3 dir = vcmSpotLightSampleDir(vec, axis, cosOuter, rng, pdfDir);
            float cosT = dot(axis, dir);
            float att = saturate(cosT * scale + offset);
            float att2 = att * att;
            if (lights[o + 15u] != 0u)
                att2 *= iesFactor(lights[o + 15u] - 1u, dir);
            float emissionPdfW = lightPickProb * pdfDir;
            float directPdfA = 1.0;

            em.valid = att2 > 0.0 && emissionPdfW > 1.0e-12;
            em.org = vec;
            em.dir = dir;
            em.thr = col * (att2 / max(emissionPdfW, 1.0e-12));
            em.isFinite = true;
            em.mis.dVCM = vcmMis(directPdfA / max(emissionPdfW, 1.0e-12));
            em.mis.dVC = 0.0;
            em.mis.dVM = 0.0;
            em.guideKey = ((li & 0xFu) << 16u) | vcmDirToGuideBin(dir);
        }
        else
        {
            // Point light (kind == 0: finite, delta position): caustic-caster cone + online
            // visual-importance histogram guiding with exact defensive MIS PDF.
            float pdfDir;
            float3 dir = vcmPointLightSampleDir(li, vec, rng, pdfDir);
            float ies = (lights[o + 15u] != 0u) ? iesFactor(lights[o + 15u] - 1u, dir) : 1.0;
            float emissionPdfW = lightPickProb * pdfDir;
            float directPdfA = 1.0;

            em.valid = ies > 0.0 && emissionPdfW > 1.0e-12;
            em.org = vec;
            em.dir = dir;
            em.thr = col * (ies / max(emissionPdfW, 1.0e-12));
            em.isFinite = true;
            em.mis.dVCM = vcmMis(directPdfA / max(emissionPdfW, 1.0e-12));
            em.mis.dVC = 0.0;
            em.mis.dVM = 0.0;
            em.guideKey = ((li & 0xFu) << 16u) | vcmDirToGuideBin(dir);
        }
    }
    else if (emitterCount > 0u && uCat < pAnalytic + pEmitter)
    {
        // Area mesh emitter triangle (finite, non-delta, two-sided matching pt_core.slang).
        uint lo = sampleAlias(emitCdf, 0u, emitterCount, rng.next());
        uint e = lo * 16u;
        float3 a = float3(emitters[e], emitters[e + 1u], emitters[e + 2u]);
        float3 b = float3(emitters[e + 3u], emitters[e + 4u], emitters[e + 5u]);
        float3 c = float3(emitters[e + 6u], emitters[e + 7u], emitters[e + 8u]);
        float area = emitters[e + 12u];
        float selPdf = emitters[e + 13u];
        if (area <= 1.0e-10 || selPdf <= 0.0)
            return em;

        float su = sqrt(rng.next());
        float ub = rng.next();
        float3 pos = a * (1.0 - su) + b * (su * (1.0 - ub)) + c * (su * ub);
        float3 nLight = normalize(cross(b - a, c - a));
        // Two-sided emission matching `pt_core.slang`'s `abs(dot(nOut, wi))`.
        if (rng.next() < 0.5)
            nLight = -nLight;
        float3 lt, lb;
        basis(nLight, lt, lb);
        float3 dLoc = cosineLocal(rng.next(), rng.next());
        float3 dir = normalize(dLoc.x * lt + dLoc.y * lb + dLoc.z * nLight);
        float cosOut = max(dLoc.z, 1.0e-5);
        float sp = areaSpreadFactor(cosOut, emitters[e + 15u]);
        if (sp <= 0.0)
            return em;

        float3 le = float3(emitters[e + 9u], emitters[e + 10u], emitters[e + 11u]) * sp;
        float pdfPos = pEmitter * selPdf / area;
        float pdfDir = 0.5 * cosOut / PI;
        float emissionPdfW = pdfPos * pdfDir;

        float3 sky = float3(pf(20), pf(21), pf(22));
        bool hasBg = (params[24] > 0u) || any(sky > 0.0);
        float pEmitterNee = hasBg ? 0.5 : 1.0;
        float directPdfA = pEmitterNee * selPdf / area;

        em.valid = emissionPdfW > 1.0e-12;
        em.org = pos + nLight * 1.0e-4;
        em.dir = dir;
        em.thr = le * (cosOut / max(emissionPdfW, 1.0e-12));
        em.isFinite = true;
        em.isDelta = false;
        em.lightLinkMask = asuint(emitters[e + 14u]);
        em.mis.dVCM = vcmMis(directPdfA / max(emissionPdfW, 1.0e-12));
        em.mis.dVC = vcmMis(cosOut / max(emissionPdfW, 1.0e-12));
        em.mis.dVM = em.mis.dVC * misVcWeight;
        em.guideKey = 14u << 16u;
    }
    else if (pBg > 0.0)
    {
        // Background environment map or uniform sky (infinite, non-delta).
        float3 sky = float3(pf(20), pf(21), pf(22));
        bool hasEnv = params[24] > 0u;
        float3 dirToSky;
        float3 le;
        float pdfDir;
        if (hasEnv)
        {
            float3 envLe;
            dirToSky = envSample(rng.next(), rng.next(), rng.next(), rng.next(), pdfDir, envLe);
            le = envLe + sky;
        }
        else
        {
            float cosT = 1.0 - 2.0 * rng.next();
            float sinT = sqrt(max(0.0, 1.0 - cosT * cosT));
            float phi = 2.0 * PI * rng.next();
            dirToSky = float3(sinT * cos(phi), cosT, sinT * sin(phi));
            le = sky;
            pdfDir = 1.0 / (4.0 * PI);
        }
        if (pdfDir <= 1.0e-12)
            return em;

        float3 dir = -dirToSky;
        float3 lt, lb;
        basis(dir, lt, lb);
        float2 disk = vcmConcentricDisk(rng.next(), rng.next()) * sceneRadius;
        float pdfPos = 1.0 / (PI * sceneRadius * sceneRadius);
        float emissionPdfW = pBg * pdfDir * pdfPos;
        float pEnvNee = (emitterCount > 0u) ? 0.5 : 1.0;
        float directPdfW = pEnvNee * pdfDir;

        em.valid = emissionPdfW > 1.0e-12;
        em.org = sceneCenter - dir * sceneRadius + lt * disk.x + lb * disk.y;
        em.dir = dir;
        em.thr = le / max(emissionPdfW, 1.0e-12);
        em.isFinite = false;
        em.isDelta = false;
        em.lightLinkMask = 0xFFFFFFFFu;
        em.mis.dVCM = vcmMis(directPdfW / max(emissionPdfW, 1.0e-12));
        em.mis.dVC = vcmMis(1.0 / max(emissionPdfW, 1.0e-12));
        em.mis.dVM = em.mis.dVC * misVcWeight;
        em.guideKey = 15u << 16u;
    }

    return em;
}
