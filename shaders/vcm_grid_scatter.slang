// Verion RT (M9, ADR-0031): Phase 2 — Overflow-Free Counting-Sort Spatial Hash Grid Scatter.
// Places every stored light vertex index `0 .. min(vcmCounters[0], maxLightVerts)` into its
// exact exclusive-prefix-summed slot in `vcmGridSorted` with zero photon drops.

StructuredBuffer<uint> vcmParams;        // 0: 64-word VCM params
StructuredBuffer<uint> vcmLightVerts;    // 1: 20 u32 words per VcmLightVertex (pos in 0..2)
StructuredBuffer<uint> vcmCounters;      // 2: [0] = total stored light vertices
RWStructuredBuffer<uint> vcmGridCounts;  // 3: [0..262144) scatter cursors, [262144..=524288] offsets
RWStructuredBuffer<uint> vcmGridSorted;  // 4: sorted vertex indices

static const uint VCM_VERTEX_WORDS = 20u;
static const uint GRID_SIZE = 262144u;
static const uint GRID_MASK = 262143u;

uint hashCell(int3 cell)
{
    uint h = (uint(cell.x) * 73856093u) ^ (uint(cell.y) * 19349663u) ^ (uint(cell.z) * 83492791u);
    return h & GRID_MASK;
}

[shader("compute")]
[numthreads(64, 1, 1)]
void vcm_grid_scatter(uint3 tid : SV_DispatchThreadID)
{
    uint idx = tid.x;
    uint maxVerts = vcmParams[1];
    uint total = min(vcmCounters[0], maxVerts);
    if (idx >= total)
        return;

    uint o = idx * VCM_VERTEX_WORDS;
    float3 pos = float3(
        asfloat(vcmLightVerts[o]),
        asfloat(vcmLightVerts[o + 1u]),
        asfloat(vcmLightVerts[o + 2u])
    );
    float invCell = asfloat(vcmParams[18]);
    int3 cell = int3(floor(pos * invCell));
    uint h = hashCell(cell);

    uint localOff;
    InterlockedAdd(vcmGridCounts[h], 1u, localOff);
    uint dst = vcmGridCounts[GRID_SIZE + h] + localOff;
    if (dst < maxVerts)
        vcmGridSorted[dst] = idx;
}
