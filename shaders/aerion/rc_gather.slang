// Aerion RC Pass 10a: Ultra-Fast RayQuery-Free Bilateral Screen Probe Gather.
// Interpolates L2 SH9 irradiance, Bent Normal, optional L1 Dominant Indirect Direction (when
// stylized), and 4-tap GGX rough-specular cones from the 4 surrounding Screen Probes (preferring
// adaptive 8x8 sub-probes on geometric edges), applies Jimenez multi-bounce micro-crevice GTAO,
// and deposits checkerboard samples into SHaRC v2.
//
// Heavy HWRT sharp specular / 8-bounce glass & dispersion / backlit SSS are split into
// `rc_gather_spec.slang` so 100% of matte/rough diffuse pixels run at maximum GPU occupancy
// with zero RayQuery register pressure.

#include "../include/rc_common.slang"

static const float PI = 3.14159265358979323846;
static const uint GGX_ALBEDO_N = 32u;
static const uint LIGHTING_STRIDE = 89u;
static const uint HASH_CAPACITY = 262144u;
static const uint HASH_MASK = HASH_CAPACITY - 1u;

StructuredBuffer<float> materials;
StructuredBuffer<uint> lights; // GGX albedo LUT at `lights[params[5u] * 20u + i]`
StructuredBuffer<float4> albedoDepth;
StructuredBuffer<uint> params;   // Aerion 60-word GI/camera params
StructuredBuffer<uint> rcParams; // 16-word RC params
StructuredBuffer<uint> rcProbeHeaders;
StructuredBuffer<float4> rcProbeSh;
Texture2D<uint> rcTileAdaptive;
Texture2D<float4> rcProbeFiltered;

Texture2D<float4> curGuide;
Texture2D<uint2> curIds;
RWStructuredBuffer<uint> hashKeys;
RWStructuredBuffer<uint> hashAccum;

RWTexture2D<float4> texIndirectOut;
RWTexture2D<float4> texSpecOut;
RWTexture2D<float4> rcStylizeGuideOut; // (dominantIndirectDir.xyz, probeBentAo)
RWStructuredBuffer<float> beautyOut;
RWStructuredBuffer<float> lightingOut;
RWStructuredBuffer<uint> rcSpecTileList; // [0..2]=indirect args, [4..]=packed (tileX | tileY<<16)

groupshared uint gsTileNeedsSpec;

float pf(uint i) { return asfloat(params[i]); }
float lum(float3 c) { return dot(c, float3(0.2126, 0.7152, 0.0722)); }
float albedoAt(uint i) { return asfloat(lights[params[5u] * 20u + i]); }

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
float3 sampleProbeGgxCone(uint probeIdx, uint atlasCols, float3 reflDir, float3 surfN, float3 probeN, float rough)
{
    float3 baseD = reflDir;
    float pDot = dot(baseD, probeN);
    if (pDot < 0.05)
        baseD = normalize(baseD + probeN * (0.05 - pDot));
    float3 t, b;
    basis(baseD, t, b);
    float spread = clamp(rough * rough * 0.75, 0.04, 0.55);
    static const float2 OFFSETS[4] = {
        float2( 0.866,  0.500),
        float2(-0.866,  0.500),
        float2( 0.500, -0.866),
        float2(-0.500, -0.866)
    };
    float3 sum = sampleProbeOctBilinear(probeIdx, atlasCols, baseD) * 0.40;
    float wSum = 0.40;
    [unroll]
    for (uint k = 0u; k < 4u; k++)
    {
        float3 d = normalize(baseD + (t * OFFSETS[k].x + b * OFFSETS[k].y) * spread);
        if (dot(d, surfN) < 0.02)
            d = normalize(d + surfN * (0.02 - dot(d, surfN)));
        float dp = dot(d, probeN);
        if (dp < 0.05)
            d = normalize(d + probeN * (0.05 - dp));
        sum += sampleProbeOctBilinear(probeIdx, atlasCols, d) * 0.15;
        wSum += 0.15;
    }
    return sum / wSum;
}

[shader("compute")]
[numthreads(8, 8, 1)]
void rc_gather(uint3 gid : SV_GroupID, uint3 ltid : SV_GroupThreadID, uint3 tid : SV_DispatchThreadID)
{
    if (ltid.x == 0u && ltid.y == 0u)
        gsTileNeedsSpec = 0u;
    GroupMemoryBarrierWithGroupSync();

    uint w = params[0u];
    uint h = params[1u];
    bool pxNeedsSpec = false;

    if (tid.x < w && tid.y < h)
    {
    uint pixel = tid.y * w + tid.x;
    uint2 ids = curIds[tid.xy];
    float4 ad = (ids.x != 0u) ? albedoDepth[pixel] : float4(0.0);
    float depth = ad.w;
    if (ids.x != 0u && depth > 0.0)
    {

    float4 guide = curGuide[tid.xy];
    float4 prevS = texSpecOut[tid.xy];
    float4 prevI = texIndirectOut[tid.xy];
    float giW = prevI.a;

    float3 n = normalize(guide.xyz);
    float3 albedo = ad.rgb;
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
    bool needStylizeGuide = (rcParams[8u] & 128u) != 0u;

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
    bool eligibleProbeSpec = useSpec && probeRoughSpecOn && (transmission < 0.01) && (coat <= 0.1) && (effRoughGlobal >= 0.24) && (effRoughGlobal < 0.82);
    float probeSpecBlend = eligibleProbeSpec ? smoothstep(0.24, 0.36, effRoughGlobal) : 0.0;
    bool willTraceSpec = useSpec && (probeSpecBlend < 0.999) && (rough < 0.45 || metallic > 0.25 || coat > 0.1 || transmission > 0.01);
    bool willAnySpec = willTraceSpec || (probeSpecBlend > 0.001);
    pxNeedsSpec = (willTraceSpec && giW > 1.0e-3)
        || (transmission > 0.001 && metallic < 0.999)
        || (sss > 0.001 && volDensity <= 0.0 && giW > 1.0e-3);
    float kD = (1.0 - metallic) * (1.0 - transmission) * (1.0 - fSelEval) * (1.0 - coatAtten);
    float3 diffBrdfWeight = kD * albedo;
    if (!willAnySpec && transmission < 0.01)
        diffBrdfWeight += float3((1.0 - metallic) * fSelEval * (1.0 - coatAtten));

    // 1. Bilateral Full-Resolution Screen Probe Gather (SH9 + Bent Normal + optional DomDir + GGX Cone).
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

        // Precompute clamped-cosine SH9 weights ONCE per pixel instead of per probe.
        float shY[9];
        rcSh9Basis(n, shY);
        float shW[9];
        shW[0] = shY[0];
        shW[1] = shY[1] * 0.66666667;
        shW[2] = shY[2] * 0.66666667;
        shW[3] = shY[3] * 0.66666667;
        shW[4] = shY[4] * 0.25;
        shW[5] = shY[5] * 0.25;
        shW[6] = shY[6] * 0.25;
        shW[7] = shY[7] * 0.25;
        shW[8] = shY[8] * 0.25;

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
        float3 bestProbeN = n;
        float planeTol = max(0.05 * depth, 0.04);

        uint2 subCoord = min(tid.xy / max(tileSize / 2u, 1u), uint2(gridW * 2u - 1u, gridH * 2u - 1u));
        uint exactSub = rcTileAdaptive[subCoord];
        if (exactSub != RC_INVALID_PROBE && exactSub < maxProbes)
        {
            RcProbeHeader ah = rcLoadProbeHeader(rcProbeHeaders, exactSub);
            if ((ah.flags & 2u) != 0u)
            {
                float pDist = abs(dot(n, ah.worldPos - p));
                float nDot = saturate(dot(n, ah.normal));
                float instMatch = (ah.instId == ids.x) ? 4.0 : 0.25;
                float wGeom = exp(-pDist / max(planeTol, 1.0e-3)) * (nDot * nDot) * instMatch;
                float wP = wGeom * 1.5;
                if (nDot > 0.08 && wGeom > bestScore)
                {
                    bestScore = wGeom;
                    bestProbe = exactSub;
                    bestProbeN = ah.normal;
                }
                if (nDot > 0.08 && wP > 0.02)
                {
                    float3 pIrr, pBent, pDom;
                    rcEvalSh9Packed4(rcProbeSh, exactSub, shW, needStylizeGuide, pIrr, pBent, pDom);
                    irrSum += pIrr * wP;
                    bentSum += pBent * wP;
                    if (needStylizeGuide)
                        domDirSum += pDom * wP;
                    if (probeSpecBlend > 0.001)
                        specConeSum += sampleProbeGgxCone(exactSub, atlasCols, reflDir, n, ah.normal, effRoughGlobal) * wP;
                    wSum += wP;
                }
            }
        }

        [unroll]
        for (uint c = 0u; c < 4u; c++)
        {
            int2 tc = clamp(base0 + int2(int(c & 1u), int(c >> 1u)), int2(0, 0), int2(int(gridW) - 1, int(gridH) - 1));
            float bw = ((c & 1u) != 0u ? fracP.x : (1.0 - fracP.x)) * ((c >> 1u) != 0u ? fracP.y : (1.0 - fracP.y));
            uint baseIdx = uint(tc.y) * gridW + uint(tc.x);

            // Evaluate BOTH the base probe and the closest adaptive sub-probe, keeping whichever
            // fits this pixel's surface better (never discard a matching base probe on silhouettes!).
            uint pIdx = baseIdx;
            RcProbeHeader ph = rcLoadProbeHeader(rcProbeHeaders, baseIdx);
            float bestCornerGeom = -1.0;
            if ((ph.flags & 1u) != 0u)
            {
                float pDist = abs(dot(n, ph.worldPos - p));
                float nDot = saturate(dot(n, ph.normal));
                float instMatch = (ph.instId == ids.x) ? 4.0 : 0.25;
                bestCornerGeom = (nDot > 0.05) ? (exp(-pDist / max(planeTol, 1.0e-3)) * (nDot * nDot) * instMatch) : 0.0;
            }

            uint2 sc = min(uint2(tc) * 2u + uint2(tid.x >= uint(tc.x) * tileSize + tileSize / 2u ? 1u : 0u,
                                                 tid.y >= uint(tc.y) * tileSize + tileSize / 2u ? 1u : 0u),
                           uint2(gridW * 2u - 1u, gridH * 2u - 1u));
            uint subIdx = rcTileAdaptive[sc];
            if (subIdx != RC_INVALID_PROBE && subIdx != baseIdx && subIdx < maxProbes)
            {
                RcProbeHeader sh = rcLoadProbeHeader(rcProbeHeaders, subIdx);
                if ((sh.flags & 1u) != 0u)
                {
                    float sDist = abs(dot(n, sh.worldPos - p));
                    float sDot = saturate(dot(n, sh.normal));
                    float sInst = (sh.instId == ids.x) ? 4.0 : 0.25;
                    float sGeom = (sDot > 0.05) ? (exp(-sDist / max(planeTol, 1.0e-3)) * (sDot * sDot) * sInst) : 0.0;
                    if (sGeom > bestCornerGeom)
                    {
                        bestCornerGeom = sGeom;
                        pIdx = subIdx;
                        ph = sh;
                    }
                }
            }

            if (bestCornerGeom < 0.0)
                continue;

            float wGeom = bestCornerGeom;
            float w = bw * wGeom;
            if (wGeom > bestScore)
            {
                bestScore = wGeom;
                bestProbe = pIdx;
                bestProbeN = ph.normal;
            }
            if (w > 1.0e-4)
            {
                float3 pIrr, pBent, pDom;
                rcEvalSh9Packed4(rcProbeSh, pIdx, shW, needStylizeGuide, pIrr, pBent, pDom);
                irrSum += pIrr * w;
                bentSum += pBent * w;
                if (needStylizeGuide)
                    domDirSum += pDom * w;
                if (probeSpecBlend > 0.001)
                    specConeSum += sampleProbeGgxCone(pIdx, atlasCols, reflDir, n, ph.normal, effRoughGlobal) * w;
                wSum += w;
            }
        }

        float3 irrOverPi = float3(0.0);
        if (wSum > 1.0e-4)
        {
            float invW = 1.0 / wSum;
            irrOverPi = irrSum * invW;
            if (probeSpecBlend > 0.001)
                probeRoughSpecRad = specConeSum * invW;
            probeAo = saturate(length(bentSum * invW) * 1.15);
            if (needStylizeGuide)
            {
                float dLen2 = dot(domDirSum, domDirSum);
                probeDomDir = dLen2 > 1.0e-8 ? (domDirSum * rsqrt(dLen2)) : float3(0.0);
            }
        }
        else if (bestProbe != RC_INVALID_PROBE)
        {
            float3 pBent, pDom;
            rcEvalSh9Packed4(rcProbeSh, bestProbe, shW, needStylizeGuide, irrOverPi, pBent, pDom);
            if (probeSpecBlend > 0.001)
                probeRoughSpecRad = sampleProbeGgxCone(bestProbe, atlasCols, reflDir, n, bestProbeN, effRoughGlobal);
            probeAo = saturate(length(pBent) * 1.15);
            if (needStylizeGuide)
                probeDomDir = pDom;
        }

        float3 clampedIrr = clampFirefly(irrOverPi, maxRad);
        indirectDiffuse = diffBrdfWeight * clampedIrr;
        if (useCache && any(diffBrdfWeight > float3(1.0e-3)) && (((tid.x ^ tid.y) & 1u) == (frameIdx & 1u)))
        {
            hashDeposit(p, n, camOrg, baseCell, clampedIrr);
        }
    }

    // 2. Short-range micro-crevice GTAO + Jimenez multi-bounce AO.
    float effAoStrength = aoStrength * (1.0 - 0.55 * saturate(sss));
    float microAo = (useAo && effAoStrength > 1.0e-3 && giW > 1.0e-3 && volDensity <= 0.0 && transmission < 0.5)
        ? evalMicroGtao(tid.xy, w, h, p, n, depth, camOrg, tanHalf, aspect, aoRadius, effAoStrength, frameIdx)
        : 1.0;
    if (microAo < 0.999)
        indirectDiffuse *= gtaoMultiBounce(microAo, albedo);
    float specBentAo = min(microAo, lerp(1.0, probeAo, 0.45));

    // Pack (giW, specBentAo) losslessly into RGBA16Float `.a` (exact integers 0..1023) for `rc_gather_spec`.
    float packedAux = floor(saturate(giW) * 31.0 + 0.5) * 32.0 + floor(saturate(specBentAo) * 31.0 + 0.5);
    float3 finalInd = prevI.rgb + giW * indirectDiffuse;
    texIndirectOut[tid.xy] = float4(finalInd, packedAux);
    if (needStylizeGuide)
        rcStylizeGuideOut[tid.xy] = float4(probeDomDir, probeAo);

    // 3. Probe Rough Specular GGX Cone (zero extra HWRT rays for medium-rough surfaces).
    float3 addedSpec = float3(0.0);
    if (probeSpecBlend > 0.001 && giW > 1.0e-3)
    {
        float specMaxRad = maxRad * 4.0;
        float3 coneRad = clampFirefly(max(probeRoughSpecRad, float3(0.0)), specMaxRad);
        float eO = multiscatter ? ggxAlbedo(woN, baseAlpha) : 1.0;
        float3 fMetalCone = schlick(albedo, woN) * (multiscatter ? (eO + albedo * (1.0 - eO)) : 1.0);
        float3 fDielCone = float3(fresnelDielectric(woN, ior) * eO);
        float3 fCone = lerp(fDielCone, fMetalCone, metallic) * (1.0 - coatAtten);
        float specAo = specBentAo < 0.999
            ? lerp(1.0, saturate(pow(woN + specBentAo, exp2(-16.0 * effRoughGlobal - 1.0)) - 1.0 + specBentAo), clamp(aoStrength * 0.65, 0.0, 1.0))
            : 1.0;
        addedSpec = fCone * coneRad * specAo * probeSpecBlend;
    }

    float3 finalSpecAdd = giW * addedSpec;
    if (any(finalSpecAdd > float3(0.0)))
    {
        // Preserve `prevS.a` (`packedRM`) so `rc_gather_spec` sees exact textured rough/metallic.
        texSpecOut[tid.xy] = float4(prevS.rgb + finalSpecAdd, prevS.a);
    }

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
    } // if (ids.x != 0u && depth > 0.0)
    } // if (tid.x < w && tid.y < h)

    if (pxNeedsSpec)
        InterlockedOr(gsTileNeedsSpec, 1u);
    GroupMemoryBarrierWithGroupSync();
    if (ltid.x == 0u && ltid.y == 0u && gsTileNeedsSpec != 0u)
    {
        uint slot;
        InterlockedAdd(rcSpecTileList[0u], 1u, slot);
        rcSpecTileList[4u + slot] = (gid.x & 0xFFFFu) | (gid.y << 16u);
    }
}
