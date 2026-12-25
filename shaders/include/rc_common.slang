// Shared data structures, equal-area octahedral mapping, and L2 Spherical Harmonics math
// for Aerion RC (A7, ADR-0030): Adaptive Screen Probes + World Directional Radiance Cache.

static const uint RC_OCT_RES = 8u;
static const uint RC_OCT_CELLS = 64u;
static const uint RC_HEADER_WORDS = 8u; // 32 bytes per probe
static const uint RC_SH_WORDS = 32u;    // 128 bytes per probe: 9x float3 SH + bentNormal.xyz + skyVis + avgHitT
static const uint RC_INVALID_PROBE = 0xFFFFFFFFu;
static const float RC_PI = 3.14159265358979323846;

// rcParams (16 uint words):
//  0: lowW
//  1: lowH
//  2: gridW        (ceil(lowW / tileSize))
//  3: gridH        (ceil(lowH / tileSize))
//  4: tileSize     (16 or 8)
//  5: atlasCols    (probes per atlas row, = gridW)
//  6: maxProbes    (baseCount + adaptiveBudget)
//  7: frameIdx
//  8: rcFlags      (bit 0 = adaptive, bit 1 = wrc, bit 2 = importanceSampling,
//                   bit 3 = probeRoughSpec, bit 4 = hasPrevProbes, bit 5 = clearCache,
//                   bit 6 = staticFrame)
//  9: tanHalf      (f32 bits)
// 10: pixelAspect  (f32 bits)
// 11: camFlags     (bit 0 = orthographic)
// 12: prevGridW
// 13: prevGridH
// 14: prevAtlasCols
// 15: maxRadiance  (f32 bits)

struct RcProbeHeader
{
    float3 worldPos;
    float depth;
    float3 normal;
    uint2 pixel;
    uint instId;
    uint matId;
    uint flags; // bit 0 = valid, bit 1 = adaptive
};

// Equal-area octahedral unit-vector encoding -> [0, 1]^2.
float2 rcOctEncode(float3 n)
{
    float l1 = abs(n.x) + abs(n.y) + abs(n.z);
    float2 p = n.xy / max(l1, 1.0e-7);
    if (n.z < 0.0)
    {
        p = (1.0 - abs(p.yx)) * float2(p.x >= 0.0 ? 1.0 : -1.0, p.y >= 0.0 ? 1.0 : -1.0);
    }
    return p * 0.5 + 0.5;
}

// Octahedral UV [0, 1]^2 -> world-space unit vector.
float3 rcOctDecode(float2 uv)
{
    float2 f = uv * 2.0 - 1.0;
    float3 n = float3(f.x, f.y, 1.0 - abs(f.x) - abs(f.y));
    float t = saturate(-n.z);
    n.xy += float2(n.x >= 0.0 ? -t : t, n.y >= 0.0 ? -t : t);
    return normalize(n);
}

// Exact solid-angle Jacobian dOmega for an 8x8 octahedral cell centered at `uv`:
// dOmega = (4 / 64) / ||p_oct||^3, summing to 12.5670 vs 4*PI = 12.5664 (0.005% exact).
float rcOctCellSolidAngle(float2 uv)
{
    float2 f = uv * 2.0 - 1.0;
    float3 p = float3(f.x, f.y, 1.0 - abs(f.x) - abs(f.y));
    float t = saturate(-p.z);
    p.xy += float2(p.x >= 0.0 ? -t : t, p.y >= 0.0 ? -t : t);
    float r2 = dot(p, p);
    return (4.0 / float(RC_OCT_CELLS)) / max(r2 * sqrt(r2), 1.0e-5);
}

uint rcPackOct16x2(float3 n)
{
    float2 uv = saturate(rcOctEncode(n));
    uint x = uint(round(uv.x * 65535.0));
    uint y = uint(round(uv.y * 65535.0));
    return (x & 0xFFFFu) | ((y & 0xFFFFu) << 16u);
}

float3 rcUnpackOct16x2(uint packed)
{
    float2 uv = float2(float(packed & 0xFFFFu), float(packed >> 16u)) * (1.0 / 65535.0);
    return rcOctDecode(uv);
}

uint2 rcProbeAtlasOrigin(uint probeIdx, uint atlasCols)
{
    uint col = probeIdx % atlasCols;
    uint row = probeIdx / atlasCols;
    return uint2(col * RC_OCT_RES, row * RC_OCT_RES);
}

void rcStoreProbeHeader(RWStructuredBuffer<uint> buf, uint idx, RcProbeHeader h)
{
    uint o = idx * RC_HEADER_WORDS;
    buf[o + 0u] = asuint(h.worldPos.x);
    buf[o + 1u] = asuint(h.worldPos.y);
    buf[o + 2u] = asuint(h.worldPos.z);
    buf[o + 3u] = asuint(h.depth);
    buf[o + 4u] = rcPackOct16x2(h.normal);
    buf[o + 5u] = (h.pixel.x & 0xFFFFu) | ((h.pixel.y & 0xFFFFu) << 16u);
    buf[o + 6u] = (h.instId & 0xFFFFu) | ((h.matId & 0xFFFFu) << 16u);
    buf[o + 7u] = h.flags;
}

RcProbeHeader rcLoadProbeHeader(StructuredBuffer<uint> buf, uint idx)
{
    uint o = idx * RC_HEADER_WORDS;
    RcProbeHeader h;
    h.worldPos = float3(asfloat(buf[o + 0u]), asfloat(buf[o + 1u]), asfloat(buf[o + 2u]));
    h.depth = asfloat(buf[o + 3u]);
    h.normal = rcUnpackOct16x2(buf[o + 4u]);
    uint px = buf[o + 5u];
    h.pixel = uint2(px & 0xFFFFu, px >> 16u);
    uint im = buf[o + 6u];
    h.instId = im & 0xFFFFu;
    h.matId = im >> 16u;
    h.flags = buf[o + 7u];
    return h;
}

RcProbeHeader rcLoadProbeHeaderRW(RWStructuredBuffer<uint> buf, uint idx)
{
    uint o = idx * RC_HEADER_WORDS;
    RcProbeHeader h;
    h.worldPos = float3(asfloat(buf[o + 0u]), asfloat(buf[o + 1u]), asfloat(buf[o + 2u]));
    h.depth = asfloat(buf[o + 3u]);
    h.normal = rcUnpackOct16x2(buf[o + 4u]);
    uint px = buf[o + 5u];
    h.pixel = uint2(px & 0xFFFFu, px >> 16u);
    uint im = buf[o + 6u];
    h.instId = im & 0xFFFFu;
    h.matId = im >> 16u;
    h.flags = buf[o + 7u];
    return h;
}

// Evaluates the 9 real L2 Spherical Harmonics basis functions at unit direction `d`.
void rcSh9Basis(float3 d, out float y[9])
{
    y[0] = 0.28209479;
    y[1] = 0.48860251 * d.y;
    y[2] = 0.48860251 * d.z;
    y[3] = 0.48860251 * d.x;
    y[4] = 1.09254843 * d.x * d.y;
    y[5] = 1.09254843 * d.y * d.z;
    y[6] = 0.31539157 * (3.0 * d.z * d.z - 1.0);
    y[7] = 1.09254843 * d.x * d.z;
    y[8] = 0.54627422 * (d.x * d.x - d.y * d.y);
}

// Evaluates Ramamoorthi-Hanrahan clamped-cosine irradiance divided by PI from stored SH9 coefficients
// (ready to multiply directly by `kD * albedo`).
float3 rcEvalSh9Irradiance(StructuredBuffer<float> shBuf, uint probeIdx, float3 n)
{
    uint o = probeIdx * RC_SH_WORDS;
    float y[9];
    rcSh9Basis(n, y);
    // Clamped-cosine convolution factors A_l / PI: l=0 -> 1.0, l=1 -> 2/3, l=2 -> 1/4.
    float w[9];
    w[0] = y[0];
    w[1] = y[1] * 0.66666667;
    w[2] = y[2] * 0.66666667;
    w[3] = y[3] * 0.66666667;
    w[4] = y[4] * 0.25;
    w[5] = y[5] * 0.25;
    w[6] = y[6] * 0.25;
    w[7] = y[7] * 0.25;
    w[8] = y[8] * 0.25;

    float3 sum = float3(0.0);
    for (uint k = 0u; k < 9u; k++)
    {
        float3 c = float3(shBuf[o + 3u * k], shBuf[o + 3u * k + 1u], shBuf[o + 3u * k + 2u]);
        sum += c * w[k];
    }
    return max(sum, float3(0.0));
}

float3 rcLoadBentNormal(StructuredBuffer<float> shBuf, uint probeIdx)
{
    uint o = probeIdx * RC_SH_WORDS + 27u;
    return float3(shBuf[o], shBuf[o + 1u], shBuf[o + 2u]);
}

// Extracts the exact L1 Spherical Harmonics luminance-weighted dominant incoming indirect direction
// (Sloan / Ramamoorthi optimal linear direction from SH1 bands Y_1,-1=y, Y_1,0=z, Y_1,1=x).
float3 rcEvalSh9DominantDir(StructuredBuffer<float> shBuf, uint probeIdx)
{
    uint o = probeIdx * RC_SH_WORDS;
    float3 cY = float3(shBuf[o + 3u], shBuf[o + 4u], shBuf[o + 5u]);
    float3 cZ = float3(shBuf[o + 6u], shBuf[o + 7u], shBuf[o + 8u]);
    float3 cX = float3(shBuf[o + 9u], shBuf[o + 10u], shBuf[o + 11u]);
    float3 luma = float3(0.2126, 0.7152, 0.0722);
    float3 v = float3(dot(cX, luma), dot(cY, luma), dot(cZ, luma));
    float len2 = dot(v, v);
    return len2 > 1.0e-8 ? (v * rsqrt(len2)) : float3(0.0, 0.0, 0.0);
}

// Single-pass 128-bit vectorized SH9 irradiance + Bent Normal + optional L1 dominant direction
// loader. Reads 8 coalesced `float4` (128 bytes/probe) instead of 30 scalar floats.
void rcEvalSh9Packed4(
    StructuredBuffer<float4> shBuf4,
    uint probeIdx,
    float w[9],
    bool needDomDir,
    out float3 outIrr,
    out float3 outBent,
    out float3 outDomDir)
{
    uint o = probeIdx * 8u;
    float4 v0 = shBuf4[o + 0u]; // c0.xyz, c1.x
    float4 v1 = shBuf4[o + 1u]; // c1.yz,  c2.xy
    float4 v2 = shBuf4[o + 2u]; // c2.z,   c3.xyz
    float4 v3 = shBuf4[o + 3u]; // c4.xyz, c5.x
    float4 v4 = shBuf4[o + 4u]; // c5.yz,  c6.xy
    float4 v5 = shBuf4[o + 5u]; // c6.z,   c7.xyz
    float4 v6 = shBuf4[o + 6u]; // c8.xyz, bent.x
    float4 v7 = shBuf4[o + 7u]; // bent.yz, sky, avgHit

    float3 c0 = v0.xyz;
    float3 c1 = float3(v0.w, v1.xy);
    float3 c2 = float3(v1.zw, v2.x);
    float3 c3 = v2.yzw;
    float3 c4 = v3.xyz;
    float3 c5 = float3(v3.w, v4.xy);
    float3 c6 = float3(v4.zw, v5.x);
    float3 c7 = v5.yzw;
    float3 c8 = v6.xyz;

    float3 sum = c0 * w[0] + c1 * w[1] + c2 * w[2] + c3 * w[3]
               + c4 * w[4] + c5 * w[5] + c6 * w[6] + c7 * w[7] + c8 * w[8];
    outIrr = max(sum, float3(0.0));
    outBent = float3(v6.w, v7.xy);
    if (needDomDir)
    {
        float3 luma = float3(0.2126, 0.7152, 0.0722);
        float3 v = float3(dot(c3, luma), dot(c1, luma), dot(c2, luma));
        float len2 = dot(v, v);
        outDomDir = len2 > 1.0e-8 ? (v * rsqrt(len2)) : float3(0.0, 0.0, 0.0);
    }
    else
    {
        outDomDir = float3(0.0, 0.0, 0.0);
    }
}

float rcLoadSkyVis(StructuredBuffer<float> shBuf, uint probeIdx)
{
    return shBuf[probeIdx * RC_SH_WORDS + 30u];
}

float rcLoadAvgHitT(StructuredBuffer<float> shBuf, uint probeIdx)
{
    return shBuf[probeIdx * RC_SH_WORDS + 31u];
}

uint rcPcg(uint v)
{
    uint state = v * 747796405u + 2891336453u;
    uint word = ((state >> ((state >> 28u) + 4u)) ^ state) * 277803737u;
    return (word >> 22u) ^ word;
}

float rcIgn(float2 p)
{
    return frac(52.9829189 * frac(dot(p, float2(0.06711056, 0.00583715))));
}

float2 rcBlueNoise2(uint2 px, uint frame, uint dim)
{
    float f = float(frame & 63u);
    float2 fp = float2(px) + float2(f * 5.588238, f * 1.618034);
    float b0 = rcIgn(fp + float2(float(dim) * 17.0, float(dim) * 31.0));
    float b1 = rcIgn(fp + float2(float(dim) * 43.0 + 11.0, float(dim) * 23.0 + 7.0));
    float n = float((frame + dim * 13u) & 4095u);
    return float2(frac(b0 + n * 0.7548776662), frac(b1 + n * 0.5698402910));
}

// --- Phase 2: World-Space Directional Radiance Cache (WRC) Clipmap & SHaRC v2 Helpers ---
static const uint RC_WRC_CASCADES = 4u;
static const uint RC_WRC_GRID = 16u;
static const uint RC_WRC_CELLS_PER_CASCADE = 4096u; // 16 * 16 * 16
static const uint RC_WRC_POOL_SIZE = 4096u;
static const uint RC_WRC_ATLAS_COLS = 64u;          // 64 * 8 = 512px atlas width/height
static const float RC_SHARC_DIR_SCALE = 512.0;      // signed fixed-point scale for L1 direction atomics

// wrcParams (16 uint words):
//  0: baseSpacing [f32] (meters, cascade 0 cell size)
//  1: probeBudget [u32] (max WRC probes traced per frame, e.g. 1024)
//  2: frameIdx    [u32]
//  3: clearAll    [u32] (1 = flush all WRC probes immediately)
//  4: camPos.x    [f32]
//  5: camPos.y    [f32]
//  6: camPos.z    [f32]
//  7: maxRadiance [f32]
//  8: maxScreenProbes [u32]
//  9: tSplitScale [f32] (t_split = cellSize * tSplitScale, default 2.5)
// 10..15: reserved

float rcWrcCellSize(float baseSpacing, uint cascade)
{
    return max(baseSpacing, 0.25) * exp2(float(cascade));
}

int3 rcWrcCamCell(float3 camPos, float cellSize)
{
    return int3(floor(camPos / cellSize));
}

uint rcWrcClipIndex(uint cascade, int3 worldCell)
{
    uint3 tc = uint3(worldCell & int3(15, 15, 15));
    return cascade * RC_WRC_CELLS_PER_CASCADE + ((tc.z * RC_WRC_GRID + tc.y) * RC_WRC_GRID + tc.x);
}

uint2 rcWrcAtlasOrigin(uint poolSlot)
{
    uint col = poolSlot % RC_WRC_ATLAS_COLS;
    uint row = poolSlot / RC_WRC_ATLAS_COLS;
    return uint2(col * RC_OCT_RES, row * RC_OCT_RES);
}

float3 rcWrcCellCenter(int3 worldCell, float cellSize)
{
    return (float3(worldCell) + 0.5) * cellSize;
}

uint rcWrcPackMeta(uint cascade, uint lastFrame, uint sampleCount)
{
    return (cascade & 7u) | ((lastFrame & 0x1FFFu) << 3u) | ((min(sampleCount, 65535u) & 0xFFFFu) << 16u);
}

uint rcWrcMetaCascade(uint packed) { return packed & 7u; }
uint rcWrcMetaLastFrame(uint packed) { return (packed >> 3u) & 0x1FFFu; }
uint rcWrcMetaSampleCount(uint packed) { return (packed >> 16u) & 0xFFFFu; }

// Selects the finest WRC clipmap cascade whose interior 14x14x14 region covers `worldPos`
// (ensuring all 2x2x2 trilinear probe corners remain inside the 16x16x16 toroidal volume).
uint rcWrcSelectCascade(float3 worldPos, float3 camPos, float baseSpacing)
{
    for (uint c = 0u; c < RC_WRC_CASCADES; c++)
    {
        float cs = rcWrcCellSize(baseSpacing, c);
        int3 cc = rcWrcCamCell(camPos, cs);
        int3 wc = int3(floor(worldPos / cs - 0.5));
        int3 rel = wc - cc;
        if (rel.x >= -7 && rel.x <= 6 && rel.y >= -7 && rel.y <= 6 && rel.z >= -7 && rel.z <= 6)
            return c;
    }
    return RC_WRC_CASCADES;
}

// Queries the World-Space Directional Radiance Cache at `worldPos` along direction `dir`
// via trilinear interpolation of valid 8x8 octahedral probes in the finest covering cascade.
// Returns `true` if at least one converged world probe covers `worldPos`.
bool rcSampleWorldRadianceCache(
    float3 worldPos,
    float3 dir,
    StructuredBuffer<uint> wrcParams,
    StructuredBuffer<uint> wrcClipmap,
    StructuredBuffer<uint> wrcProbeMeta,
    Texture2D<float4> wrcProbeAtlas,
    out float3 outRad,
    out float outHitT)
{
    outRad = float3(0.0);
    outHitT = 1.0e5;
    if (wrcParams[3u] != 0u)
        return false;

    float baseSpacing = asfloat(wrcParams[0u]);
    float3 camPos = float3(asfloat(wrcParams[4u]), asfloat(wrcParams[5u]), asfloat(wrcParams[6u]));
    uint startC = rcWrcSelectCascade(worldPos, camPos, baseSpacing);
    if (startC >= RC_WRC_CASCADES)
        return false;

    float2 octUv = saturate(rcOctEncode(dir));
    float2 octPos = octUv * float(RC_OCT_RES) - 0.5;
    int2 o0 = clamp(int2(floor(octPos)), int2(0, 0), int2(int(RC_OCT_RES) - 1, int(RC_OCT_RES) - 1));
    int2 o1 = min(o0 + int2(1, 1), int2(int(RC_OCT_RES) - 1, int(RC_OCT_RES) - 1));
    float2 ofrac = saturate(octPos - float2(o0));

    // Try finest cascade first; fall back to coarser cascade if the finest has not populated yet.
    for (uint c = startC; c < RC_WRC_CASCADES; c++)
    {
        float cs = rcWrcCellSize(baseSpacing, c);
        float3 gridF = worldPos / cs - 0.5;
        int3 baseCell = int3(floor(gridF));
        float3 fracC = saturate(gridF - float3(baseCell));

        float3 radSum = float3(0.0);
        float hitSum = 0.0;
        float wSum = 0.0;

        [unroll]
        for (uint corner = 0u; corner < 8u; corner++)
        {
            int3 off = int3(int(corner & 1u), int((corner >> 1u) & 1u), int((corner >> 2u) & 1u));
            int3 wc = baseCell + off;
            uint clipIdx = rcWrcClipIndex(c, wc);
            uint slot = wrcClipmap[clipIdx];
            if (slot >= RC_WRC_POOL_SIZE)
                continue;

            uint mo = slot * 4u;
            int3 storedCell = int3(asint(wrcProbeMeta[mo]), asint(wrcProbeMeta[mo + 1u]), asint(wrcProbeMeta[mo + 2u]));
            uint packed = wrcProbeMeta[mo + 3u];
            if (any(storedCell != wc) || rcWrcMetaCascade(packed) != c || rcWrcMetaSampleCount(packed) == 0u)
                continue;

            float wx = (off.x != 0) ? fracC.x : (1.0 - fracC.x);
            float wy = (off.y != 0) ? fracC.y : (1.0 - fracC.y);
            float wz = (off.z != 0) ? fracC.z : (1.0 - fracC.z);
            float w = wx * wy * wz;
            if (w <= 1.0e-5)
                continue;

            uint2 origin = rcWrcAtlasOrigin(slot);
            float4 s00 = wrcProbeAtlas.Load(int3(int2(origin) + o0, 0));
            float4 s10 = wrcProbeAtlas.Load(int3(int2(origin) + int2(o1.x, o0.y), 0));
            float4 s01 = wrcProbeAtlas.Load(int3(int2(origin) + int2(o0.x, o1.y), 0));
            float4 s11 = wrcProbeAtlas.Load(int3(int2(origin) + o1, 0));
            float4 s = lerp(lerp(s00, s10, ofrac.x), lerp(s01, s11, ofrac.x), ofrac.y);

            radSum += s.rgb * w;
            hitSum += s.a * w;
            wSum += w;
        }

        if (wSum > 0.05)
        {
            outRad = radSum / wSum;
            outHitT = hitSum / wSum;
            return true;
        }
    }
    return false;
}

// SHaRC v2 directional modulation: modulates L0 irradiance using L1 dominant incident direction
// while preserving energy conservation (factor bounded in [0.65, 1.35]).
float3 rcEvalSharcDirectional(float3 radL0, float4 dirL1, float3 queryDir)
{
    if (dirL1.w <= 0.05)
        return radL0;
    float dLen = length(dirL1.xyz);
    if (dLen <= 1.0e-4)
        return radL0;
    float align = dot(dirL1.xyz / dLen, queryDir);
    float mod = clamp(1.0 + 0.30 * saturate(dLen) * align, 0.65, 1.35);
    return radL0 * mod;
}
