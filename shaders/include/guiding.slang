// GPU Online Spatial-Hash Path Guiding (Clarberg / pbrt-v4 equal-area octahedral mapping,
// 8x8 = 64 bins per spatial cell, double-buffered for 100% unbiased defensive BSDF+Guiding MIS).
// Mirrored in `crates/verion-gpu/src/guiding.rs`.

static const uint GUIDE_CELLS = 16384u;
static const uint GUIDE_CELL_MASK = 16383u;
static const uint GUIDE_OCT_RES = 8u;
static const uint GUIDE_BINS = 64u;
static const uint GUIDE_CELL_WORDS = 76u;
static const uint GUIDE_HALF_WORDS = GUIDE_CELLS * GUIDE_CELL_WORDS;

float3 guideEqualAreaSquareToSphere(float2 uv)
{
    float u = 2.0 * uv.x - 1.0;
    float v = 2.0 * uv.y - 1.0;
    float up = abs(u);
    float vp = abs(v);
    float signedDist = 1.0 - (up + vp);
    float d = abs(signedDist);
    float r = 1.0 - d;
    float phi = (r == 0.0) ? 1.0 : (((vp - up) / r + 1.0) * (3.14159265358979 * 0.25));
    float z = (signedDist < 0.0 ? -1.0 : 1.0) * (1.0 - r * r);
    float rad = r * sqrt(max(2.0 - r * r, 0.0));
    float x = (u < 0.0 ? -1.0 : 1.0) * abs(cos(phi)) * rad;
    float y = (v < 0.0 ? -1.0 : 1.0) * abs(sin(phi)) * rad;
    return normalize(float3(x, y, z));
}

float2 guideEqualAreaSphereToSquare(float3 d)
{
    float x = abs(d.x);
    float y = abs(d.y);
    float z = abs(d.z);
    float r = sqrt(max(1.0 - min(z, 1.0), 0.0));
    float a = max(x, y);
    float b = (a == 0.0) ? 0.0 : (min(x, y) / a);
    float phi = atan(b) * (2.0 / 3.14159265358979);
    if (x < y)
        phi = 1.0 - phi;
    float v = phi * r;
    float u = r - v;
    if (d.z < 0.0)
    {
        float tmp = u;
        u = 1.0 - v;
        v = 1.0 - tmp;
    }
    u = (d.x < 0.0) ? -u : u;
    v = (d.y < 0.0) ? -v : v;
    return float2(saturate(0.5 * (u + 1.0)), saturate(0.5 * (v + 1.0)));
}

uint guideCellHash(int3 c, out uint tag)
{
    uint ux = asuint(c.x);
    uint uy = asuint(c.y);
    uint uz = asuint(c.z);
    uint h = ux * 73856093u ^ uy * 19349663u ^ uz * 83492791u;
    h ^= h >> 16u;
    h *= 0x7feb352du;
    h ^= h >> 15u;
    h *= 0x846ca68bu;
    h ^= h >> 16u;
    uint t = ux * 2654435761u ^ uy * 2246822519u ^ uz * 3266489917u;
    t ^= t >> 16u;
    tag = (t == 0u) ? 1u : t;
    return h & GUIDE_CELL_MASK;
}

uint guideDirBin(float3 dir)
{
    float2 uv = guideEqualAreaSphereToSquare(dir);
    uint bx = min(uint(uv.x * float(GUIDE_OCT_RES)), GUIDE_OCT_RES - 1u);
    uint by = min(uint(uv.y * float(GUIDE_OCT_RES)), GUIDE_OCT_RES - 1u);
    return by * GUIDE_OCT_RES + bx;
}

// Records incident radiance luminance `radLum` arriving at `p` from world direction `dir`
// into the write half of `grid`. Lock-free atomic tag claim prevents hash-collision cross-talk.
void guideRecord(RWStructuredBuffer<uint> grid, uint writeHalf, float3 p, float3 dir, float invCellSize, float radLum)
{
    if (!(radLum > 1.0e-5) || isinf(radLum) || isnan(radLum))
        return;
    int3 voxel = int3(floor(p * invCellSize));
    uint tag;
    uint cell = guideCellHash(voxel, tag);
    uint cellBase = writeHalf * GUIDE_HALF_WORDS + cell * GUIDE_CELL_WORDS;
    uint prevTag;
    InterlockedCompareExchange(grid[cellBase + 73u], 0u, tag, prevTag);
    if (prevTag != 0u && prevTag != tag)
        return;
    uint bin = guideDirBin(dir);
    uint weight = clamp(uint(radLum * 128.0) + 1u, 1u, 32768u);
    InterlockedAdd(grid[cellBase + bin], weight);
    InterlockedAdd(grid[cellBase + 72u], 1u);
}

// Looks up a trained guiding distribution in the frozen read half.
bool guideLookup(RWStructuredBuffer<uint> grid, uint readHalf, float3 p, float invCellSize, out uint cellBase, out float totalW)
{
    int3 voxel = int3(floor(p * invCellSize));
    uint tag;
    uint cell = guideCellHash(voxel, tag);
    cellBase = readHalf * GUIDE_HALF_WORDS + cell * GUIDE_CELL_WORDS;
    totalW = 0.0;
    if (grid[cellBase + 73u] != tag)
        return false;
    totalW = asfloat(grid[cellBase + 72u]);
    return totalW > 0.0;
}

// Evaluates exact solid-angle PDF over S^2 of `wi` in a trained guiding cell.
float guidePdf(RWStructuredBuffer<uint> grid, uint cellBase, float totalW, float3 wi)
{
    uint bin = guideDirBin(wi);
    float w = asfloat(grid[cellBase + bin]);
    return (w / max(totalW, 1.0e-12)) * (float(GUIDE_BINS) / (4.0 * 3.14159265358979));
}

// Samples world direction `wi` from the trained 8x8 equal-area octahedral distribution using
// precomputed 8 row marginal sums (16 scalar loads total) and returns exact solid-angle PDF.
float3 guideSample(RWStructuredBuffer<uint> grid, uint cellBase, float totalW, float u1, float u2, out float pdfW)
{
    float targetY = u1 * totalW;
    float accY = 0.0;
    uint ry = GUIDE_OCT_RES - 1u;
    float rowW = 0.0;
    for (uint y = 0u; y < GUIDE_OCT_RES; y++)
    {
        float rw = asfloat(grid[cellBase + 64u + y]);
        if (targetY <= accY + rw || y == GUIDE_OCT_RES - 1u)
        {
            ry = y;
            rowW = rw;
            break;
        }
        accY += rw;
    }
    float subY = saturate((targetY - accY) / max(rowW, 1.0e-12));

    float targetX = u2 * rowW;
    float accX = 0.0;
    uint rx = GUIDE_OCT_RES - 1u;
    float binW = 0.0;
    uint rowBase = cellBase + ry * GUIDE_OCT_RES;
    for (uint x = 0u; x < GUIDE_OCT_RES; x++)
    {
        float bw = asfloat(grid[rowBase + x]);
        if (targetX <= accX + bw || x == GUIDE_OCT_RES - 1u)
        {
            rx = x;
            binW = bw;
            break;
        }
        accX += bw;
    }
    float subX = saturate((targetX - accX) / max(binW, 1.0e-12));

    float2 uv = (float2(float(rx) + subX, float(ry) + subY)) * (1.0 / float(GUIDE_OCT_RES));
    pdfW = (binW / max(totalW, 1.0e-12)) * (float(GUIDE_BINS) / (4.0 * 3.14159265358979));
    return guideEqualAreaSquareToSphere(uv);
}
