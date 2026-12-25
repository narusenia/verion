// Shared Reservoir & Direct-Light Target PDF helpers for Aerion RC Spatiotemporal ReSTIR-DI
// (Bitterli et al. 2020/2022: Initial Visibility-Checked RIS + Temporal Reuse + Pairwise MIS Spatial Reuse).

#include "rc_common.slang"

static const uint RC_RESTIR_INVALID_LIGHT = 0xFFFFFFFFu;
static const uint RC_RESTIR_WORDS = 4u; // 16 bytes/pixel: (lightIdx, asuint(W), M, asuint(pHat))
static const uint RC_ALBEDO_WORDS = 1024u + 256u + 4608u;

struct RcDiReservoir
{
    uint lightIdx;
    float W;
    uint M;
    float pHat;
};

RcDiReservoir rcLoadReservoir(StructuredBuffer<uint> buf, uint pixel)
{
    uint o = pixel * RC_RESTIR_WORDS;
    RcDiReservoir r;
    r.lightIdx = buf[o + 0u];
    r.W = asfloat(buf[o + 1u]);
    r.M = buf[o + 2u];
    r.pHat = asfloat(buf[o + 3u]);
    if (r.lightIdx == RC_RESTIR_INVALID_LIGHT || r.M == 0u || isnan(r.W) || isinf(r.W) || r.W <= 0.0)
    {
        r.lightIdx = RC_RESTIR_INVALID_LIGHT;
        r.W = 0.0;
        r.M = 0u;
        r.pHat = 0.0;
    }
    return r;
}

void rcStoreReservoir(RWStructuredBuffer<uint> buf, uint pixel, RcDiReservoir r)
{
    uint o = pixel * RC_RESTIR_WORDS;
    buf[o + 0u] = r.lightIdx;
    buf[o + 1u] = asuint(r.W);
    buf[o + 2u] = r.M;
    buf[o + 3u] = asuint(r.pHat);
}

float rcRestirLum(float3 c) { return dot(c, float3(0.2126, 0.7152, 0.0722)); }

float rcRestirIesFactor(StructuredBuffer<uint> lights, uint po, float3 d)
{
    float3 l = float3(
        asfloat(lights[po]) * d.x + asfloat(lights[po + 1u]) * d.y + asfloat(lights[po + 2u]) * d.z,
        asfloat(lights[po + 3u]) * d.x + asfloat(lights[po + 4u]) * d.y + asfloat(lights[po + 5u]) * d.z,
        asfloat(lights[po + 6u]) * d.x + asfloat(lights[po + 7u]) * d.y + asfloat(lights[po + 8u]) * d.z);
    float theta = acos(clamp(-l.z, -1.0, 1.0)) * (180.0 / RC_PI);
    float phi = atan2(l.y, l.x) * (180.0 / RC_PI);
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

float rcRestirFresnel(float cosi, float ior)
{
    float s2 = (1.0 - cosi * cosi) / (ior * ior);
    if (s2 >= 1.0)
        return 1.0;
    float cost = sqrt(max(1.0 - s2, 0.0));
    float rs = (cosi - ior * cost) / (cosi + ior * cost);
    float rp = (ior * cosi - cost) / (ior * cosi + cost);
    return 0.5 * (rs * rs + rp * rp);
}

float3 rcRestirSchlick(float3 f0, float c)
{
    float m = 1.0 - c;
    float m2 = m * m;
    return f0 + (1.0 - f0) * (m2 * m2 * m);
}

// Evaluates exact unshadowed diffuse + GGX specular direct contribution for punctual light `li`
// at shading point `(p, n, wo)` with material `(albedo, metallic, rough, transmission, ior, coat)`.
void rcEvalDirectLight(
    StructuredBuffer<uint> lights,
    uint li,
    uint recvMask,
    float3 p,
    float3 n,
    float3 wo,
    float3 albedo,
    float metallic,
    float rough,
    float transmission,
    float ior,
    float coat,
    out float3 outDiff,
    out float3 outSpec,
    out float3 outWi,
    out float outDist,
    out float outPHat)
{
    outDiff = float3(0.0);
    outSpec = float3(0.0);
    outWi = float3(0.0, 1.0, 0.0);
    outDist = 0.0;
    outPHat = 0.0;

    uint o = li * 20u;
    uint kind = lights[o];
    if (kind == 3u || (lights[o + 14u] & recvMask) == 0u)
        return;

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
        float d2 = max(dot(toL, toL), 1.0e-8);
        dist = sqrt(d2);
        wi = toL / dist;
        liRad = col / d2;
        if (lights[o + 15u] != 0u)
            liRad *= rcRestirIesFactor(lights, lights[o + 15u] - 1u, -wi);
        if (kind == 2u)
        {
            float3 axis = float3(asfloat(lights[o + 8u]), asfloat(lights[o + 9u]), asfloat(lights[o + 10u]));
            float att = saturate(dot(axis, -wi) * asfloat(lights[o + 11u]) + asfloat(lights[o + 12u]));
            liRad *= att * att;
        }
    }

    float nDotL = dot(n, wi);
    if (nDotL <= 1.0e-5)
        return;

    float nDotV = max(dot(n, wo), 1.0e-4);
    float fSel = rcRestirFresnel(nDotV, max(ior, 1.001));
    float coatP = coat * rcRestirFresnel(nDotV, 1.5);
    float kD = (1.0 - metallic) * (1.0 - transmission) * (1.0 - fSel) * (1.0 - coatP);
    outDiff = (kD * albedo / RC_PI) * liRad * nDotL;

    // Isotropic GGX specular lobe (exact Smith height-correlated G2).
    float alpha = max(rough * rough, 1.0e-3);
    float a2 = alpha * alpha;
    float3 h = normalize(wo + wi);
    float nDotH = max(dot(n, h), 0.0);
    float vDotH = max(dot(wo, h), 1.0e-4);
    float denom = nDotH * nDotH * (a2 - 1.0) + 1.0;
    float D = a2 / max(RC_PI * denom * denom, 1.0e-7);
    float gv = nDotL * sqrt(a2 + (1.0 - a2) * nDotV * nDotV);
    float gl = nDotV * sqrt(a2 + (1.0 - a2) * nDotL * nDotL);
    float vis = 0.5 / max(gv + gl, 1.0e-6);
    float f0Diel = pow((max(ior, 1.001) - 1.0) / (max(ior, 1.001) + 1.0), 2.0);
    float3 F = rcRestirSchlick(lerp(float3(f0Diel), albedo, metallic), vDotH) * (1.0 - coatP);
    outSpec = F * (D * vis * nDotL) * liRad;

    outWi = wi;
    outDist = dist;
    outPHat = rcRestirLum(outDiff + outSpec);
}
