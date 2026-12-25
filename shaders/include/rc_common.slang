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
