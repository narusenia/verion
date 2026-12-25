// Physically Based Hair BSDF — Chiang et al. (2016), "A Practical and Controllable Hair and Fur
// Model for Production Path Tracing" (EGSR 2016) / Marschner et al. (2003).
//
// Full 4-lobe spherical fiber scattering:
//   p = 0: R      (primary specular cuticle reflection, shifted toward root)
//   p = 1: TT     (forward transmission through the hair fiber — backlit rim glow!)
//   p = 2: TRT    (internal reflection + colored secondary highlight, shifted toward tip)
//   p = 3: TR^2T+ (infinite internal bounce geometric series -> exact 1.0 white-furnace energy!)
//
// `evalHairBsdf` returns `S(wo, wi)` directly (integrated over `dOmega` with no extra `cos(N, wi)`),
// and `sampleHairBsdf` performs exact analytical inverse-CDF importance sampling of `Mp * Np`.

static const float HAIR_PI = 3.14159265358979;
static const float HAIR_TWO_PI = 6.28318530717959;
static const float HAIR_SQRT_PI_OVER_8 = 0.62665706865775;

struct HairParams
{
    float3 sigmaA;
    float betaM;
    float betaN;
    float ior;
    float alphaRad; // cuticle tilt angle in radians (typically ~2 deg)
    float h;        // signed lateral offset across fiber cross-section in [-0.99, 0.99]
    float coat;
};

float hairBesselI0(float x)
{
    float val = 0.0;
    float x2i = 1.0;
    float ifact = 1.0;
    float i4 = 1.0;
    for (int i = 0; i < 10; i++)
    {
        if (i > 1)
            ifact *= float(i);
        val += x2i / (i4 * ifact * ifact);
        x2i *= x * x;
        i4 *= 4.0;
    }
    return val;
}

float hairLogI0(float x)
{
    if (x > 12.0)
        return x + 0.5 * (-log(HAIR_TWO_PI) + log(1.0 / x) + 1.0 / (8.0 * x));
    return log(max(hairBesselI0(x), 1.0e-30));
}

float hairMp(float cosThetaI, float cosThetaO, float sinThetaI, float sinThetaO, float v)
{
    float a = cosThetaI * cosThetaO / v;
    float b = sinThetaI * sinThetaO / v;
    if (v <= 0.1)
    {
        return exp(hairLogI0(a) - b - 1.0 / v + 0.69314718 + log(1.0 / (2.0 * v)));
    }
    else
    {
        float invV = 1.0 / v;
        float sinhInvV = 0.5 * (exp(invV) - exp(-invV));
        return (exp(-b) * hairBesselI0(a)) / max(sinhInvV * 2.0 * v, 1.0e-30);
    }
}

float hairLogistic(float x, float s)
{
    x = abs(x);
    float e = exp(-x / s);
    float denom = s * (1.0 + e) * (1.0 + e);
    return e / max(denom, 1.0e-30);
}

float hairLogisticCdf(float x, float s)
{
    return 1.0 / (1.0 + exp(-x / s));
}

float hairTrimmedLogistic(float x, float s, float a, float b)
{
    return hairLogistic(x, s) / max(hairLogisticCdf(b, s) - hairLogisticCdf(a, s), 1.0e-30);
}

float hairSampleTrimmedLogistic(float u, float s, float a, float b)
{
    float k = hairLogisticCdf(b, s) - hairLogisticCdf(a, s);
    float x = -s * log(max(1.0 / max(u * k + hairLogisticCdf(a, s), 1.0e-7) - 1.0, 1.0e-7));
    return clamp(x, a, b);
}

float hairWrapPhi(float phi)
{
    while (phi > HAIR_PI) phi -= HAIR_TWO_PI;
    while (phi < -HAIR_PI) phi += HAIR_TWO_PI;
    return phi;
}

float hairPhiDeflect(int p, float gammaO, float gammaT)
{
    return 2.0 * float(p) * gammaT - 2.0 * gammaO + float(p) * HAIR_PI;
}

float hairNp(float phi, int p, float s, float gammaO, float gammaT)
{
    if (p >= 3)
        return 1.0 / HAIR_TWO_PI;
    float dphi = hairWrapPhi(phi - hairPhiDeflect(p, gammaO, gammaT));
    return hairTrimmedLogistic(dphi, s, -HAIR_PI, HAIR_PI);
}

float hairFresnel(float cosThetaI, float eta)
{
    cosThetaI = clamp(cosThetaI, 0.0, 1.0);
    float sin2T = (1.0 - cosThetaI * cosThetaI) / (eta * eta);
    if (sin2T >= 1.0)
        return 1.0;
    float cosThetaT = sqrt(max(0.0, 1.0 - sin2T));
    float rParl = (eta * cosThetaI - cosThetaT) / max(eta * cosThetaI + cosThetaT, 1.0e-7);
    float rPerp = (cosThetaI - eta * cosThetaT) / max(cosThetaI + eta * cosThetaT, 1.0e-7);
    return 0.5 * (rParl * rParl + rPerp * rPerp);
}

// Converts melanin concentration + redness or direct base color into spectral absorption `sigma_a`.
float3 hairSigmaA(float3 baseColor, float melanin, float redness, float betaN)
{
    if (melanin > 1.0e-4)
    {
        float m = clamp(melanin, 0.0, 0.999);
        float qty = -log(max(1.0 - m, 1.0e-4));
        float r = clamp(redness, 0.0, 1.0);
        float eumelanin = qty * (1.0 - r);
        float pheomelanin = qty * r;
        // Chiang 2016 / d'Eon 2011 measured human keratin absorption coefficients.
        return eumelanin * float3(0.419, 0.697, 1.37) + pheomelanin * float3(0.187, 0.4, 1.05);
    }
    // Direct coloring parameterization (Chiang 2016 Eq. 6): exact white -> sigma_a = 0!
    float bn = clamp(betaN, 0.02, 1.0);
    float bn2 = bn * bn;
    float bn3 = bn2 * bn;
    float bn4 = bn2 * bn2;
    float bn5 = bn4 * bn;
    float denom = 5.969 - 0.215 * bn + 2.532 * bn2 - 10.73 * bn3 + 5.574 * bn4 + 0.245 * bn5;
    float3 c = clamp(baseColor, float3(1.0e-4), float3(1.0));
    float3 lnC = log(c) / max(denom, 0.1);
    return lnC * lnC;
}

void hairLobeParams(
    HairParams hp,
    float sinThetaO,
    float cosThetaO,
    out float v[4],
    out float s,
    out float gammaO,
    out float gammaT,
    out float3 ap[4],
    out float apPdf[4]
)
{
    float bm = clamp(hp.betaM, 0.04, 1.0);
    float bn = clamp(hp.betaN, 0.04, 1.0);
    float bm2 = bm * bm;
    float v0 = (0.726 * bm + 0.812 * bm2 + 3.7 * bm2 * bm) * (0.726 * bm + 0.812 * bm2 + 3.7 * bm2 * bm);
    v0 = max(v0, 1.0e-4);
    v[0] = v0;
    v[1] = 0.25 * v0;
    v[2] = 4.0 * v0;
    v[3] = 4.0 * v0;

    float bn2 = bn * bn;
    float bn4 = bn2 * bn2;
    float bn8 = bn4 * bn4;
    float bn22 = bn8 * bn8 * bn4 * bn2;
    s = max(HAIR_SQRT_PI_OVER_8 * (0.265 * bn + 1.194 * bn2 + 5.372 * bn22), 1.0e-3);

    float eta = max(hp.ior, 1.05);
    float sinThetaT = sinThetaO / eta;
    float cosThetaT = sqrt(max(1.0 - sinThetaT * sinThetaT, 1.0e-6));
    float etaP = sqrt(max(eta * eta - sinThetaO * sinThetaO, 1.0e-6)) / max(cosThetaO, 1.0e-4);
    float sinGammaT = clamp(hp.h / max(etaP, 1.0e-4), -0.9999, 0.9999);
    float cosGammaT = sqrt(max(1.0 - sinGammaT * sinGammaT, 1.0e-6));
    gammaO = asin(clamp(hp.h, -0.9999, 0.9999));
    gammaT = asin(sinGammaT);

    float cosGammaO = sqrt(max(1.0 - hp.h * hp.h, 1.0e-6));
    float f = hairFresnel(cosThetaO * cosGammaO, eta);
    if (hp.coat > 0.0)
        f = lerp(f, min(f * 1.6 + 0.04, 0.95), hp.coat);
    float3 tAbs = exp(-hp.sigmaA * (2.0 * cosGammaT / cosThetaT));

    ap[0] = float3(f);
    ap[1] = (1.0 - f) * (1.0 - f) * tAbs;
    ap[2] = ap[1] * tAbs * f;
    ap[3] = ap[2] * f * tAbs / max(float3(1.0) - f * tAbs, float3(1.0e-5));

    float sumL = 0.0;
    for (int p = 0; p < 4; p++)
    {
        float l = 0.2126 * ap[p].x + 0.7152 * ap[p].y + 0.0722 * ap[p].z;
        apPdf[p] = l;
        sumL += l;
    }
    float invSum = sumL > 1.0e-12 ? (1.0 / sumL) : 0.25;
    for (int p = 0; p < 4; p++)
        apPdf[p] = sumL > 1.0e-12 ? (apPdf[p] * invSum) : 0.25;
}

// Rotates `(sinThetaO, cosThetaO)` by cuticle scale shift for lobe `p`.
void hairTiltThetaO(int p, float alphaRad, float sinThetaO, float cosThetaO, out float sinOp, out float cosOp)
{
    float tilt = 0.0;
    if (p == 0) tilt = -2.0 * alphaRad;
    else if (p == 1) tilt = alphaRad;
    else if (p == 2) tilt = 4.0 * alphaRad;
    if (abs(tilt) < 1.0e-6)
    {
        sinOp = sinThetaO;
        cosOp = cosThetaO;
        return;
    }
    float sa = sin(tilt);
    float ca = cos(tilt);
    sinOp = clamp(sinThetaO * ca - cosThetaO * sa, -0.9999, 0.9999);
    cosOp = sqrt(max(1.0 - sinOp * sinOp, 1.0e-6));
}

// Evaluates Chiang (2016) Hair BSDF `S(wo, wi)` and solid-angle PDF in local fiber space
// `(u = tangent, v = normal perp, w = cross(u, v))`.
float3 evalHairBsdf(HairParams hp, float3 woF, float3 wiF, out float pdfOut)
{
    float sinThetaO = clamp(woF.x, -0.9999, 0.9999);
    float cosThetaO = sqrt(max(1.0 - sinThetaO * sinThetaO, 1.0e-6));
    float sinThetaI = clamp(wiF.x, -0.9999, 0.9999);
    float cosThetaI = sqrt(max(1.0 - sinThetaI * sinThetaI, 1.0e-6));
    float phiO = atan2(woF.z, woF.y);
    float phiI = atan2(wiF.z, wiF.y);
    float phi = phiI - phiO;

    float v[4];
    float s, gammaO, gammaT;
    float3 ap[4];
    float apPdf[4];
    hairLobeParams(hp, sinThetaO, cosThetaO, v, s, gammaO, gammaT, ap, apPdf);

    float3 fSum = float3(0.0);
    float pSum = 0.0;
    for (int p = 0; p < 4; p++)
    {
        float sinOp, cosOp;
        hairTiltThetaO(p, hp.alphaRad, sinThetaO, cosThetaO, sinOp, cosOp);
        float mp = hairMp(cosThetaI, cosOp, sinThetaI, sinOp, v[p]);
        float np = hairNp(phi, p, s, gammaO, gammaT);
        float contrib = mp * np;
        fSum += ap[p] * contrib;
        pSum += apPdf[p] * contrib;
    }
    pdfOut = pSum;
    return fSum;
}

// Exact analytical inverse-CDF importance sampling of the Chiang (2016) 4-lobe Hair BSDF.
// Returns `wiF` in local fiber space, `pdfOut`, `weight = S(wo, wi) / pdf`, and chosen lobe `pSel`.
float3 sampleHairBsdf(
    HairParams hp,
    float3 woF,
    float uLobe,
    float u1,
    float u2,
    float uPhi,
    out float pdfOut,
    out float3 weightOut,
    out int pSel
)
{
    float sinThetaO = clamp(woF.x, -0.9999, 0.9999);
    float cosThetaO = sqrt(max(1.0 - sinThetaO * sinThetaO, 1.0e-6));
    float phiO = atan2(woF.z, woF.y);

    float v[4];
    float s, gammaO, gammaT;
    float3 ap[4];
    float apPdf[4];
    hairLobeParams(hp, sinThetaO, cosThetaO, v, s, gammaO, gammaT, ap, apPdf);

    // 1. Choose lobe `pSel in {0, 1, 2, 3}` proportional to `apPdf`.
    pSel = 3;
    float acc = 0.0;
    for (int p = 0; p < 3; p++)
    {
        acc += apPdf[p];
        if (uLobe < acc)
        {
            pSel = p;
            break;
        }
    }

    // 2. Sample longitudinal angle `sinThetaI` from `Mp(v[pSel])`.
    float sinOp, cosOp;
    hairTiltThetaO(pSel, hp.alphaRad, sinThetaO, cosThetaO, sinOp, cosOp);
    float vp = v[pSel];
    float u1Safe = max(u1, 1.0e-5);
    float cosTheta = 1.0 + vp * log(u1Safe + (1.0 - u1Safe) * exp(-2.0 / vp));
    cosTheta = clamp(cosTheta, -1.0, 1.0);
    float sinTheta = sqrt(max(1.0 - cosTheta * cosTheta, 0.0));
    float cosPhiLon = cos(HAIR_TWO_PI * u2);
    float sinThetaI = clamp(-cosTheta * sinOp + sinTheta * cosPhiLon * cosOp, -0.9999, 0.9999);
    float cosThetaI = sqrt(max(1.0 - sinThetaI * sinThetaI, 1.0e-6));

    // 3. Sample azimuthal deflection `dPhi` from `Np(pSel)`.
    float dPhi;
    if (pSel < 3)
        dPhi = hairPhiDeflect(pSel, gammaO, gammaT) + hairSampleTrimmedLogistic(uPhi, s, -HAIR_PI, HAIR_PI);
    else
        dPhi = HAIR_TWO_PI * uPhi;
    float phiI = phiO + dPhi;
    float3 wiF = normalize(float3(sinThetaI, cosThetaI * cos(phiI), cosThetaI * sin(phiI)));

    // 4. Evaluate exact mixture PDF & full BSDF across all 4 lobes (unbiased MIS across lobes!).
    float3 fSum = float3(0.0);
    float pSum = 0.0;
    for (int p = 0; p < 4; p++)
    {
        float sOp, cOp;
        hairTiltThetaO(p, hp.alphaRad, sinThetaO, cosThetaO, sOp, cOp);
        float mp = hairMp(cosThetaI, cOp, sinThetaI, sOp, v[p]);
        float np = hairNp(dPhi, p, s, gammaO, gammaT);
        float contrib = mp * np;
        fSum += ap[p] * contrib;
        pSum += apPdf[p] * contrib;
    }
    pdfOut = max(pSum, 1.0e-12);
    weightOut = pSum > 1.0e-12 ? (fSum / pSum) : float3(0.0);
    return wiF;
}
