// Heterogeneous 3D Participating Media (Phase 4):
// - 3D DDA over conservative padded macro-grid majorants (skips empty space cleanly)
// - Unbiased Woodcock Delta Tracking for free-flight sampling & volumetric emission
// - Unbiased Ratio Tracking (Novak et al. 2014) for volumetric shadow transmittance
// - Exact Henyey-Greenstein phase function evaluation & importance sampling
//
// Reads from `sceneExt` (`StructuredBuffer<uint>`), layout matching `crates/verion-gpu/src/volume.rs`.

static const uint VOLUME_HEADER_WORDS = 24u;
static const uint VOL_MAX_DDA_STEPS = 96u;
static const uint VOL_MAX_NULL_STEPS = 256u;

struct VolumeHeader
{
    float3 bmin;
    float densityScale;
    float3 bmax;
    float emissionScale;
    float3 albedo;
    float anisotropy;
    uint3 dim;
    uint flags;
    float majGlobal;
    uint3 mdim;
    uint macroOff;
    uint densOff;
    uint emOff;
};

VolumeHeader loadVolumeHeader(StructuredBuffer<uint> sceneExt, uint volBase, uint vi)
{
    uint h = volBase + vi * VOLUME_HEADER_WORDS;
    VolumeHeader v;
    v.bmin = float3(asfloat(sceneExt[h + 0]), asfloat(sceneExt[h + 1]), asfloat(sceneExt[h + 2]));
    v.densityScale = asfloat(sceneExt[h + 3]);
    v.bmax = float3(asfloat(sceneExt[h + 4]), asfloat(sceneExt[h + 5]), asfloat(sceneExt[h + 6]));
    v.emissionScale = asfloat(sceneExt[h + 7]);
    v.albedo = float3(asfloat(sceneExt[h + 8]), asfloat(sceneExt[h + 9]), asfloat(sceneExt[h + 10]));
    v.anisotropy = asfloat(sceneExt[h + 11]);
    v.dim = uint3(sceneExt[h + 12], sceneExt[h + 13], sceneExt[h + 14]);
    v.flags = sceneExt[h + 15];
    v.majGlobal = asfloat(sceneExt[h + 16]);
    v.mdim = uint3(sceneExt[h + 17], sceneExt[h + 18], sceneExt[h + 19]);
    v.macroOff = sceneExt[h + 20];
    v.densOff = sceneExt[h + 21];
    v.emOff = sceneExt[h + 22];
    return v;
}

bool volumeIntersectAABB(float3 org, float3 dir, float3 bmin, float3 bmax, float tMax, out float t0, out float t1)
{
    float3 invD = float3(
        abs(dir.x) > 1.0e-8 ? (1.0 / dir.x) : 1.0e30,
        abs(dir.y) > 1.0e-8 ? (1.0 / dir.y) : 1.0e30,
        abs(dir.z) > 1.0e-8 ? (1.0 / dir.z) : 1.0e30
    );
    float3 ta = (bmin - org) * invD;
    float3 tb = (bmax - org) * invD;
    float3 tminV = min(ta, tb);
    float3 tmaxV = max(ta, tb);
    t0 = max(1.0e-5, max(tminV.x, max(tminV.y, tminV.z)));
    t1 = min(tMax, min(tmaxV.x, min(tmaxV.y, tmaxV.z)));
    return t1 > t0 + 1.0e-6;
}

float volumeSampleSigmaT(StructuredBuffer<uint> sceneExt, VolumeHeader v, float3 p)
{
    if (v.densityScale <= 0.0)
        return 0.0;
    float3 uvw = saturate((p - v.bmin) / (v.bmax - v.bmin));
    float3 f = uvw * float3(v.dim) - 0.5;
    int3 i0 = clamp(int3(floor(f)), int3(0, 0, 0), int3(v.dim) - 1);
    int3 i1 = min(i0 + 1, int3(v.dim) - 1);
    float3 w = saturate(f - float3(i0));

    uint nx = v.dim.x;
    uint ny = v.dim.y;
    uint z0 = uint(i0.z) * ny;
    uint z1 = uint(i1.z) * ny;
    uint y00 = (uint(i0.y) + z0) * nx;
    uint y10 = (uint(i1.y) + z0) * nx;
    uint y01 = (uint(i0.y) + z1) * nx;
    uint y11 = (uint(i1.y) + z1) * nx;
    uint x0 = uint(i0.x);
    uint x1 = uint(i1.x);

    float d000 = asfloat(sceneExt[v.densOff + y00 + x0]);
    float d100 = asfloat(sceneExt[v.densOff + y00 + x1]);
    float d010 = asfloat(sceneExt[v.densOff + y10 + x0]);
    float d110 = asfloat(sceneExt[v.densOff + y10 + x1]);
    float d001 = asfloat(sceneExt[v.densOff + y01 + x0]);
    float d101 = asfloat(sceneExt[v.densOff + y01 + x1]);
    float d011 = asfloat(sceneExt[v.densOff + y11 + x0]);
    float d111 = asfloat(sceneExt[v.densOff + y11 + x1]);

    float d00 = lerp(d000, d100, w.x);
    float d10 = lerp(d010, d110, w.x);
    float d01 = lerp(d001, d101, w.x);
    float d11 = lerp(d011, d111, w.x);
    float d0 = lerp(d00, d10, w.y);
    float d1 = lerp(d01, d11, w.y);
    return max(0.0, lerp(d0, d1, w.z) * v.densityScale);
}

float3 volumeSampleEmission(StructuredBuffer<uint> sceneExt, VolumeHeader v, float3 p)
{
    if ((v.flags & 1u) == 0u || v.emissionScale <= 0.0)
        return float3(0.0);
    float3 uvw = saturate((p - v.bmin) / (v.bmax - v.bmin));
    float3 f = uvw * float3(v.dim) - 0.5;
    int3 i0 = clamp(int3(floor(f)), int3(0, 0, 0), int3(v.dim) - 1);
    int3 i1 = min(i0 + 1, int3(v.dim) - 1);
    float3 w = saturate(f - float3(i0));

    uint nx = v.dim.x;
    uint ny = v.dim.y;
    uint z0 = uint(i0.z) * ny;
    uint z1 = uint(i1.z) * ny;
    uint y00 = (uint(i0.y) + z0) * nx;
    uint y10 = (uint(i1.y) + z0) * nx;
    uint y01 = (uint(i0.y) + z1) * nx;
    uint y11 = (uint(i1.y) + z1) * nx;
    uint x0 = uint(i0.x);
    uint x1 = uint(i1.x);

    uint o000 = v.emOff + 3u * (y00 + x0);
    uint o100 = v.emOff + 3u * (y00 + x1);
    uint o010 = v.emOff + 3u * (y10 + x0);
    uint o110 = v.emOff + 3u * (y10 + x1);
    uint o001 = v.emOff + 3u * (y01 + x0);
    uint o101 = v.emOff + 3u * (y01 + x1);
    uint o011 = v.emOff + 3u * (y11 + x0);
    uint o111 = v.emOff + 3u * (y11 + x1);

    float3 c000 = float3(asfloat(sceneExt[o000]), asfloat(sceneExt[o000 + 1]), asfloat(sceneExt[o000 + 2]));
    float3 c100 = float3(asfloat(sceneExt[o100]), asfloat(sceneExt[o100 + 1]), asfloat(sceneExt[o100 + 2]));
    float3 c010 = float3(asfloat(sceneExt[o010]), asfloat(sceneExt[o010 + 1]), asfloat(sceneExt[o010 + 2]));
    float3 c110 = float3(asfloat(sceneExt[o110]), asfloat(sceneExt[o110 + 1]), asfloat(sceneExt[o110 + 2]));
    float3 c001 = float3(asfloat(sceneExt[o001]), asfloat(sceneExt[o001 + 1]), asfloat(sceneExt[o001 + 2]));
    float3 c101 = float3(asfloat(sceneExt[o101]), asfloat(sceneExt[o101 + 1]), asfloat(sceneExt[o101 + 2]));
    float3 c011 = float3(asfloat(sceneExt[o011]), asfloat(sceneExt[o011 + 1]), asfloat(sceneExt[o011 + 2]));
    float3 c111 = float3(asfloat(sceneExt[o111]), asfloat(sceneExt[o111 + 1]), asfloat(sceneExt[o111 + 2]));

    float3 c00 = lerp(c000, c100, w.x);
    float3 c10 = lerp(c010, c110, w.x);
    float3 c01 = lerp(c001, c101, w.x);
    float3 c11 = lerp(c011, c111, w.x);
    float3 c0 = lerp(c00, c10, w.y);
    float3 c1 = lerp(c01, c11, w.y);
    return max(float3(0.0), lerp(c0, c1, w.z) * v.emissionScale);
}

// Henyey-Greenstein phase function. `cosTheta = dot(dir_incoming, dir_outgoing)`,
// so `g > 0` concentrates scattering in the forward travel direction (`cosTheta -> +1`).
float evalHG(float cosTheta, float g)
{
    float g2 = g * g;
    float denom = max(1.0 + g2 - 2.0 * g * cosTheta, 1.0e-5);
    return (1.0 - g2) / (4.0 * 3.14159265358979 * denom * sqrt(denom));
}

// Exact importance sampling of the Henyey-Greenstein phase function around forward axis `fwd`.
float3 sampleHG(float3 fwd, float g, float u1, float u2, out float pdf)
{
    float cosTheta;
    if (abs(g) < 1.0e-3)
    {
        cosTheta = 1.0 - 2.0 * u1;
    }
    else
    {
        float sqrTerm = (1.0 - g * g) / max(1.0 + g - 2.0 * g * u1, 1.0e-6);
        cosTheta = clamp((1.0 + g * g - sqrTerm * sqrTerm) / (2.0 * g), -1.0, 1.0);
    }
    float sinTheta = sqrt(max(0.0, 1.0 - cosTheta * cosTheta));
    float phi = 6.28318530717959 * u2;
    float3 up = abs(fwd.y) < 0.999 ? float3(0.0, 1.0, 0.0) : float3(1.0, 0.0, 0.0);
    float3 tx = normalize(cross(up, fwd));
    float3 ty = cross(fwd, tx);
    float3 wi = normalize(sinTheta * cos(phi) * tx + sinTheta * sin(phi) * ty + cosTheta * fwd);
    pdf = evalHG(cosTheta, g);
    return wi;
}

// Unbiased Ratio Tracking (Novak et al. 2014) through a single volume using its conservative
// 3D DDA macro-grid majorant. Returns unbiased scalar transmittance in [0, 1].
float volumeRatioTransmittanceOne(
    StructuredBuffer<uint> sceneExt,
    VolumeHeader v,
    float3 org,
    float3 dir,
    float tMax,
    inout uint rngState
)
{
    float tEnter, tExit;
    if (!volumeIntersectAABB(org, dir, v.bmin, v.bmax, tMax, tEnter, tExit))
        return 1.0;
    if (v.majGlobal <= 0.0)
        return 1.0;

    float3 extent = v.bmax - v.bmin;
    float3 cellSize = extent / float3(v.mdim);
    float3 u0 = saturate((org + dir * tEnter - v.bmin) / extent);
    int3 c = clamp(int3(floor(u0 * float3(v.mdim))), int3(0, 0, 0), int3(v.mdim) - 1);
    int3 stepDir = int3(dir.x >= 0.0 ? 1 : -1, dir.y >= 0.0 ? 1 : -1, dir.z >= 0.0 ? 1 : -1);
    float3 tDelta = float3(
        abs(dir.x) > 1.0e-8 ? abs(cellSize.x / dir.x) : 1.0e30,
        abs(dir.y) > 1.0e-8 ? abs(cellSize.y / dir.y) : 1.0e30,
        abs(dir.z) > 1.0e-8 ? abs(cellSize.z / dir.z) : 1.0e30
    );
    float3 nextPlane = v.bmin + float3(
        float(c.x + (stepDir.x > 0 ? 1 : 0)),
        float(c.y + (stepDir.y > 0 ? 1 : 0)),
        float(c.z + (stepDir.z > 0 ? 1 : 0))
    ) * cellSize;
    float3 tNext = float3(
        abs(dir.x) > 1.0e-8 ? (nextPlane.x - org.x) / dir.x : 1.0e30,
        abs(dir.y) > 1.0e-8 ? (nextPlane.y - org.y) / dir.y : 1.0e30,
        abs(dir.z) > 1.0e-8 ? (nextPlane.z - org.z) / dir.z : 1.0e30
    );

    float tr = 1.0;
    float t = tEnter;
    for (uint s = 0u; s < VOL_MAX_DDA_STEPS; s++)
    {
        float tCellEnd = min(tExit, min(tNext.x, min(tNext.y, tNext.z)));
        if (tCellEnd > t)
        {
            uint mIdx = uint(c.x) + v.mdim.x * (uint(c.y) + v.mdim.y * uint(c.z));
            float maj = asfloat(sceneExt[v.macroOff + mIdx]);
            if (maj > 0.0)
            {
                float ts = t;
                for (uint n = 0u; n < VOL_MAX_NULL_STEPS; n++)
                {
                    rngState = rngState * 747796405u + 2891336453u;
                    uint w = ((rngState >> ((rngState >> 28u) + 4u)) ^ rngState) * 277803737u;
                    float u = max(1.0 - float(((w >> 22u) ^ w) >> 8u) * (1.0 / 16777216.0), 1.0e-7);
                    ts -= log(u) / maj;
                    if (ts >= tCellEnd)
                        break;
                    float sigmaT = volumeSampleSigmaT(sceneExt, v, org + dir * ts);
                    tr *= saturate(1.0 - sigmaT / maj);
                    if (tr < 1.0e-3)
                    {
                        // Unbiased Russian roulette inside optically thick clouds/smoke.
                        rngState = rngState * 747796405u + 2891336453u;
                        uint w2 = ((rngState >> ((rngState >> 28u) + 4u)) ^ rngState) * 277803737u;
                        float ur = float(((w2 >> 22u) ^ w2) >> 8u) * (1.0 / 16777216.0);
                        if (ur >= 0.5)
                            return 0.0;
                        tr *= 2.0;
                    }
                }
            }
        }
        t = tCellEnd;
        if (t >= tExit - 1.0e-6)
            break;
        float eps = tCellEnd + 1.0e-6;
        if (tNext.x <= eps) { c.x += stepDir.x; tNext.x += tDelta.x; }
        if (tNext.y <= eps) { c.y += stepDir.y; tNext.y += tDelta.y; }
        if (tNext.z <= eps) { c.z += stepDir.z; tNext.z += tDelta.z; }
        if (c.x < 0 || c.y < 0 || c.z < 0 || c.x >= int(v.mdim.x) || c.y >= int(v.mdim.y) || c.z >= int(v.mdim.z))
            break;
    }
    return tr;
}

float volumeRatioTransmittanceAll(
    StructuredBuffer<uint> sceneExt,
    uint volCount,
    uint volBase,
    float3 org,
    float3 dir,
    float tMax,
    inout uint rngState
)
{
    float tr = 1.0;
    uint count = min(volCount, 16u);
    for (uint vi = 0u; vi < count; vi++)
    {
        VolumeHeader v = loadVolumeHeader(sceneExt, volBase, vi);
        tr *= volumeRatioTransmittanceOne(sceneExt, v, org, dir, tMax, rngState);
        if (tr <= 0.0)
            return 0.0;
    }
    return tr;
}

struct VolumeScatter
{
    bool scattered;
    float tScatter;
    float3 albedo;
    float anisotropy;
    float3 emitted;
};

// Unbiased Woodcock Delta Tracking + unbiased volumetric emission accumulation (`L_e / maj`
// at every free-flight collision up to and including the first real collision) for one volume.
bool volumeDeltaTrackOne(
    StructuredBuffer<uint> sceneExt,
    VolumeHeader v,
    float3 org,
    float3 dir,
    float tMax,
    inout uint rngState,
    out float tScatter,
    inout float3 emitted
)
{
    tScatter = tMax;
    float tEnter, tExit;
    if (!volumeIntersectAABB(org, dir, v.bmin, v.bmax, tMax, tEnter, tExit))
        return false;
    if (v.majGlobal <= 0.0)
        return false;

    bool hasEm = (v.flags & 1u) != 0u && v.emissionScale > 0.0;
    float3 extent = v.bmax - v.bmin;
    float3 cellSize = extent / float3(v.mdim);
    float3 u0 = saturate((org + dir * tEnter - v.bmin) / extent);
    int3 c = clamp(int3(floor(u0 * float3(v.mdim))), int3(0, 0, 0), int3(v.mdim) - 1);
    int3 stepDir = int3(dir.x >= 0.0 ? 1 : -1, dir.y >= 0.0 ? 1 : -1, dir.z >= 0.0 ? 1 : -1);
    float3 tDelta = float3(
        abs(dir.x) > 1.0e-8 ? abs(cellSize.x / dir.x) : 1.0e30,
        abs(dir.y) > 1.0e-8 ? abs(cellSize.y / dir.y) : 1.0e30,
        abs(dir.z) > 1.0e-8 ? abs(cellSize.z / dir.z) : 1.0e30
    );
    float3 nextPlane = v.bmin + float3(
        float(c.x + (stepDir.x > 0 ? 1 : 0)),
        float(c.y + (stepDir.y > 0 ? 1 : 0)),
        float(c.z + (stepDir.z > 0 ? 1 : 0))
    ) * cellSize;
    float3 tNext = float3(
        abs(dir.x) > 1.0e-8 ? (nextPlane.x - org.x) / dir.x : 1.0e30,
        abs(dir.y) > 1.0e-8 ? (nextPlane.y - org.y) / dir.y : 1.0e30,
        abs(dir.z) > 1.0e-8 ? (nextPlane.z - org.z) / dir.z : 1.0e30
    );

    float t = tEnter;
    for (uint s = 0u; s < VOL_MAX_DDA_STEPS; s++)
    {
        float tCellEnd = min(tExit, min(tNext.x, min(tNext.y, tNext.z)));
        if (tCellEnd > t)
        {
            uint mIdx = uint(c.x) + v.mdim.x * (uint(c.y) + v.mdim.y * uint(c.z));
            float maj = asfloat(sceneExt[v.macroOff + mIdx]);
            if (maj > 0.0)
            {
                float ts = t;
                for (uint n = 0u; n < VOL_MAX_NULL_STEPS; n++)
                {
                    rngState = rngState * 747796405u + 2891336453u;
                    uint w = ((rngState >> ((rngState >> 28u) + 4u)) ^ rngState) * 277803737u;
                    float u = max(1.0 - float(((w >> 22u) ^ w) >> 8u) * (1.0 / 16777216.0), 1.0e-7);
                    ts -= log(u) / maj;
                    if (ts >= tCellEnd)
                        break;
                    float3 p = org + dir * ts;
                    if (hasEm)
                        emitted += volumeSampleEmission(sceneExt, v, p) / maj;
                    float sigmaT = volumeSampleSigmaT(sceneExt, v, p);
                    if (sigmaT > 0.0)
                    {
                        rngState = rngState * 747796405u + 2891336453u;
                        uint w2 = ((rngState >> ((rngState >> 28u) + 4u)) ^ rngState) * 277803737u;
                        float ur = float(((w2 >> 22u) ^ w2) >> 8u) * (1.0 / 16777216.0);
                        if (ur * maj < sigmaT)
                        {
                            tScatter = ts;
                            return true;
                        }
                    }
                }
            }
        }
        t = tCellEnd;
        if (t >= tExit - 1.0e-6)
            break;
        float eps = tCellEnd + 1.0e-6;
        if (tNext.x <= eps) { c.x += stepDir.x; tNext.x += tDelta.x; }
        if (tNext.y <= eps) { c.y += stepDir.y; tNext.y += tDelta.y; }
        if (tNext.z <= eps) { c.z += stepDir.z; tNext.z += tDelta.z; }
        if (c.x < 0 || c.y < 0 || c.z < 0 || c.x >= int(v.mdim.x) || c.y >= int(v.mdim.y) || c.z >= int(v.mdim.z))
            break;
    }
    return false;
}

VolumeScatter volumeSampleAll(
    StructuredBuffer<uint> sceneExt,
    uint volCount,
    uint volBase,
    float3 org,
    float3 dir,
    float tMax,
    inout uint rngState
)
{
    VolumeScatter res;
    res.scattered = false;
    res.tScatter = tMax;
    res.albedo = float3(0.0);
    res.anisotropy = 0.0;
    res.emitted = float3(0.0);

    uint count = min(volCount, 16u);
    if (count == 1u)
    {
        VolumeHeader v = loadVolumeHeader(sceneExt, volBase, 0u);
        float ts;
        if (volumeDeltaTrackOne(sceneExt, v, org, dir, tMax, rngState, ts, res.emitted))
        {
            res.scattered = true;
            res.tScatter = ts;
            res.albedo = v.albedo;
            res.anisotropy = v.anisotropy;
        }
        return res;
    }

    // Collect intersecting volumes and sort front-to-back by entry distance so nearer volumes
    // clip farther volumes accurately without leaking occluded volumetric emission.
    uint order[16];
    float enters[16];
    for (uint z = 0u; z < 16u; z++)
    {
        order[z] = 0u;
        enters[z] = 1.0e30;
    }
    uint nHit = 0u;
    for (uint vi = 0u; vi < count; vi++)
    {
        VolumeHeader v = loadVolumeHeader(sceneExt, volBase, vi);
        float t0, t1;
        if (volumeIntersectAABB(org, dir, v.bmin, v.bmax, tMax, t0, t1))
        {
            uint pos = nHit;
            while (pos > 0u && enters[pos - 1u] > t0)
            {
                enters[pos] = enters[pos - 1u];
                order[pos] = order[pos - 1u];
                pos--;
            }
            enters[pos] = t0;
            order[pos] = vi;
            nHit++;
        }
    }

    float bestT = tMax;
    for (uint k = 0u; k < nHit; k++)
    {
        if (enters[k] >= bestT)
            break;
        VolumeHeader v = loadVolumeHeader(sceneExt, volBase, order[k]);
        float ts;
        if (volumeDeltaTrackOne(sceneExt, v, org, dir, bestT, rngState, ts, res.emitted))
        {
            res.scattered = true;
            bestT = ts;
            res.tScatter = ts;
            res.albedo = v.albedo;
            res.anisotropy = v.anisotropy;
        }
    }
    return res;
}
