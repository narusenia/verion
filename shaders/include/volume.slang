// Participating media lookups shared by the path tracer (pt_core.slang) and Aerion's volume pass.
// The includer declares `StructuredBuffer<uint> lights` and `PI`. Each volume is a 48-word header in
// `lights` followed by its grids; the layout is documented in crates/verion-gpu/src/volume.rs.

static const uint VOL_WORDS = 48;

float volF(uint i) { return asfloat(lights[i]); }

float volRemap(float x, float4 r)
{
    if (r.x == 0.0 && r.y == 1.0 && r.z == 1.0 && r.w == 0.0)
        return x;
    float span = max(r.y - r.x, 1.0e-6);
    float t = max(x - r.x, 0.0) / span;
    return pow(t, max(r.z, 1.0e-3)) + r.w;
}

float3 volToGrid(uint h, float3 p, float w)
{
    float3 g;
    for (uint r = 0; r < 3; r++)
        g[r] = volF(h + 4 * r) * p.x + volF(h + 4 * r + 1) * p.y + volF(h + 4 * r + 2) * p.z + volF(h + 4 * r + 3) * w;
    return g;
}

uint3 volRes(uint h) { return uint3(lights[h + 12], lights[h + 13], lights[h + 14]); }

// The part of the ray o + t d within [tMin, tMax] inside volume `h`'s box. An affine map keeps t,
// so the slab test runs in grid space.
bool volInterval(uint h, float3 o, float3 d, float tMin, float tMax, out float t0, out float t1)
{
    float3 go = volToGrid(h, o, 1.0);
    float3 gd = volToGrid(h, d, 0.0);
    gd = select(abs(gd) < 1.0e-12, float3(1.0e-12), gd);
    float3 inv = 1.0 / gd;
    float3 ta = (float3(-0.5) - go) * inv;
    float3 tb = (float3(volRes(h)) - 0.5 - go) * inv;
    float3 tn = min(ta, tb);
    float3 tf = max(ta, tb);
    t0 = max(tMin, max(tn.x, max(tn.y, tn.z)));
    t1 = min(tMax, min(tf.x, min(tf.y, tf.z)));
    return t0 < t1;
}

static const uint VOL_BRICK = 8; // MAJORANT_BRICK in crates/verion-gpu/src/volume.rs

// The summed majorant at distance t along the ray (from the majorant-grid bricks of the volumes holding
// the ray there), and tNext, where it may change next: a brick or box boundary of any volume, or tEnd.
// The majorant is constant on [t, tNext).
float volMajorantAt(uint base, uint count, float3 o, float3 d, float t, float tEnd, out float tNext)
{
    float mu = 0.0;
    tNext = tEnd;
    for (uint i = 0; i < count; i++)
    {
        uint h = base + VOL_WORDS * i;
        float t0, t1;
        if (!volInterval(h, o, d, t, tEnd, t0, t1))
            continue;
        if (t0 > t)
        {
            tNext = min(tNext, t0);
            continue;
        }
        float3 go = volToGrid(h, o, 1.0);
        float3 gd = volToGrid(h, d, 0.0);
        gd = select(abs(gd) < 1.0e-12, float3(1.0e-12), gd);
        // The brick a thousandth of a voxel ahead, so a point on a boundary picks the brick it enters.
        float3 g = go + gd * t + gd * (1.0e-3 / length(gd));
        uint3 res = volRes(h);
        uint3 nb = (res + VOL_BRICK - 1) / VOL_BRICK;
        uint3 c = min(uint3(max((g + 0.5) / float(VOL_BRICK), float3(0.0))), nb - 1);
        float3 lo = float3(c * VOL_BRICK) - 0.5;
        float3 hi = float3(min((c + 1) * VOL_BRICK, res)) - 0.5;
        float3 inv = 1.0 / gd;
        float3 tf = max((lo - go) * inv, (hi - go) * inv);
        tNext = min(tNext, max(min(tf.x, min(tf.y, tf.z)), t));
        mu += volF(lights[h + 29] + c.x + nb.x * (c.y + nb.y * c.z));
    }
    return mu;
}

float volVoxel(uint off, uint brickOff, uint3 res, uint3 nb, uint3 p, uint stride, uint c, float emptyVal)
{
    if (brickOff == 0u)
    {
        return volF(off + stride * (p.x + res.x * (p.y + res.y * p.z)) + c);
    }
    uint3 b = p >> 3u;
    uint slot = lights[brickOff - 1u + b.x + nb.x * (b.y + nb.y * b.z)];
    if (slot == 0xFFFFFFFFu)
    {
        return emptyVal;
    }
    uint localIdx = (p.x & 7u) | ((p.y & 7u) << 3u) | ((p.z & 7u) << 6u);
    return volF(off + stride * ((slot << 9u) + localIdx) + c);
}

// Trilinear lookup of a dense or sparse 8^3-brick grid with `stride` words per voxel (component `c`).
float volGrid(uint off, uint brickOff, uint3 res, float3 g, uint stride, uint c, float emptyVal)
{
    g = clamp(g, float3(0.0), float3(res - 1));
    uint3 i0 = min(uint3(g), res - 1);
    uint3 i1 = min(i0 + 1, res - 1);
    float3 f = g - float3(i0);
    uint3 nb = (res + VOL_BRICK - 1u) / VOL_BRICK;
    float c00 = lerp(volVoxel(off, brickOff, res, nb, uint3(i0.x, i0.y, i0.z), stride, c, emptyVal), volVoxel(off, brickOff, res, nb, uint3(i1.x, i0.y, i0.z), stride, c, emptyVal), f.x);
    float c10 = lerp(volVoxel(off, brickOff, res, nb, uint3(i0.x, i1.y, i0.z), stride, c, emptyVal), volVoxel(off, brickOff, res, nb, uint3(i1.x, i1.y, i0.z), stride, c, emptyVal), f.x);
    float c01 = lerp(volVoxel(off, brickOff, res, nb, uint3(i0.x, i0.y, i1.z), stride, c, emptyVal), volVoxel(off, brickOff, res, nb, uint3(i1.x, i0.y, i1.z), stride, c, emptyVal), f.x);
    float c11 = lerp(volVoxel(off, brickOff, res, nb, uint3(i0.x, i1.y, i1.z), stride, c, emptyVal), volVoxel(off, brickOff, res, nb, uint3(i1.x, i1.y, i1.z), stride, c, emptyVal), f.x);
    return lerp(lerp(c00, c10, f.y), lerp(c01, c11, f.y), f.z);
}

// Local dual-lobe phase + cloud multi-scatter parameters at a scattering event.
struct VolPhase
{
    float g;
    float gBack;
    float blend;
    float msBoost;
};

// The medium at one point, summed over the volumes that contain it.
struct VolPoint
{
    float3 sigS;
    float3 sigA;
    float3 emit;   // radiance per world unit
    float gW;      // sum of primary g weighted by mean sigma_s
    float gBackW;  // sum of secondary g weighted by mean sigma_s
    float blendW;  // sum of lobe_blend weighted by mean sigma_s
    float msW;     // sum of multi_scatter_boost weighted by mean sigma_s
    float sW;      // sum of mean sigma_s
};

float avg3(float3 v) { return (v.x + v.y + v.z) * (1.0 / 3.0); }

VolPhase volPhaseOf(VolPoint v)
{
    VolPhase p = (VolPhase)0;
    if (v.sW > 0.0)
    {
        float inv = 1.0 / v.sW;
        p.g = v.gW * inv;
        p.gBack = v.gBackW * inv;
        p.blend = clamp(v.blendW * inv, 0.0, 1.0);
        p.msBoost = clamp(v.msW * inv, 0.0, 2.0);
    }
    return p;
}

VolPoint volAt(uint base, uint count, float3 p, bool withEmission)
{
    VolPoint v = (VolPoint)0;
    for (uint i = 0; i < count; i++)
    {
        uint h = base + VOL_WORDS * i;
        float3 g = volToGrid(h, p, 1.0);
        uint3 res = volRes(h);
        if (any(g < float3(-0.5)) || any(g > float3(res) - 0.5))
            continue;
        uint brickOff = lights[h + 42];
        float4 dRemap = float4(volF(h + 31), volF(h + 32), volF(h + 33), volF(h + 34));
        float d = volRemap(volGrid(lights[h + 15], brickOff, res, g, 1, 0, 0.0), dRemap);
        float3 scCol = float3(1.0);
        if (lights[h + 30] != 0)
        {
            uint sco = lights[h + 30] - 1;
            scCol = float3(
                volGrid(sco, brickOff, res, g, 3, 0, 1.0),
                volGrid(sco, brickOff, res, g, 3, 1, 1.0),
                volGrid(sco, brickOff, res, g, 3, 2, 1.0));
        }
        float3 sS = d * float3(volF(h + 18), volF(h + 19), volF(h + 20)) * scCol;
        float w = avg3(sS);
        v.sigS += sS;
        v.sigA += d * float3(volF(h + 21), volF(h + 22), volF(h + 23));
        v.gW += w * volF(h + 24);
        v.gBackW += w * volF(h + 39);
        v.blendW += w * volF(h + 40);
        v.msW += w * volF(h + 41);
        v.sW += w;
        if (!withEmission)
            continue;
        if (lights[h + 16] != 0)
        {
            float top = volF(h + 27);
            float x = clamp(volGrid(lights[h + 16] - 1, brickOff, res, g, 1, 0, 0.0) / max(top, 1.0e-20), 0.0, 1.0) * 63.0;
            uint k = min(uint(x), 62u);
            uint tb = lights[h + 26] - 1 + 3 * k;
            float3 a = float3(volF(tb), volF(tb + 1), volF(tb + 2));
            float3 b = float3(volF(tb + 3), volF(tb + 4), volF(tb + 5));
            v.emit += lerp(a, b, x - float(k));
        }
        if (lights[h + 17] != 0)
        {
            uint eo = lights[h + 17] - 1;
            float4 eRemap = float4(volF(h + 35), volF(h + 36), volF(h + 37), volF(h + 38));
            float3 er = float3(
                volRemap(volGrid(eo, brickOff, res, g, 3, 0, 0.0), eRemap),
                volRemap(volGrid(eo, brickOff, res, g, 3, 1, 0.0), eRemap),
                volRemap(volGrid(eo, brickOff, res, g, 3, 2, 0.0), eRemap));
            v.emit += volF(h + 28) * er;
        }
    }
    return v;
}

// Henyey-Greenstein density per steradian; `c` is the cosine between the incoming travel direction
// and the scattered one (g > 0 scatters forward).
float hgPhase(float g, float c)
{
    float den = 1.0 + g * g - 2.0 * g * c;
    return (1.0 - g * g) / (4.0 * PI * den * sqrt(max(den, 1.0e-12)));
}

// Dual-lobe Henyey-Greenstein phase function (reduces to single-lobe HG when blend == 0).
float dualHgPhase(VolPhase ph, float c)
{
    if (ph.blend <= 0.0)
        return hgPhase(ph.g, c);
    return lerp(hgPhase(ph.g, c), hgPhase(ph.gBack, c), ph.blend);
}
