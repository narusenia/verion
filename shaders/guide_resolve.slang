// Resolves one training batch of the GPU online spatial-hash Path Guiding table:
// blends fixed-point atomic radiance counts from `writeHalf` into the frozen `readHalf`
// with a small defensive uniform floor, precomputes the 8 row marginal sums + total weight,
// and resets `writeHalf` for the next batch.
#include "include/guiding.slang"

StructuredBuffer<uint> guideParams; // 0: writeHalf, 1: readHalf, 2: minSamples, 3: pad
RWStructuredBuffer<uint> guideGrid; // 1: 2 * GUIDE_HALF_WORDS u32

[shader("compute")]
[numthreads(64, 1, 1)]
void guide_resolve(uint3 tid : SV_DispatchThreadID)
{
    uint cell = tid.x;
    if (cell >= GUIDE_CELLS)
        return;

    uint writeHalf = guideParams[0] & 1u;
    uint readHalf = guideParams[1] & 1u;
    uint minSamples = max(guideParams[2], 1u);

    uint wBase = writeHalf * GUIDE_HALF_WORDS + cell * GUIDE_CELL_WORDS;
    uint rBase = readHalf * GUIDE_HALF_WORDS + cell * GUIDE_CELL_WORDS;

    uint wTag = guideGrid[wBase + 73u];
    uint wSamples = guideGrid[wBase + 72u];
    if (wTag == 0u || wSamples < minSamples)
    {
        // Not enough new data yet: leave existing trained read cell untouched, clear write half.
        if (wTag != 0u)
        {
            for (uint i = 0u; i < 64u; i++)
                guideGrid[wBase + i] = 0u;
            guideGrid[wBase + 72u] = 0u;
            guideGrid[wBase + 73u] = 0u;
        }
        return;
    }

    uint rTag = guideGrid[rBase + 73u];
    bool mergeOld = (rTag == wTag) && (asfloat(guideGrid[rBase + 72u]) > 0.0);

    float wSum = 0.0;
    float newBins[64];
    for (uint i = 0u; i < 64u; i++)
    {
        float v = float(guideGrid[wBase + i]);
        newBins[i] = v;
        wSum += v;
        guideGrid[wBase + i] = 0u;
    }
    guideGrid[wBase + 72u] = 0u;
    guideGrid[wBase + 73u] = 0u;

    if (wSum <= 0.0)
        return;

    float invNew = 1.0 / wSum;
    float oldTotal = mergeOld ? asfloat(guideGrid[rBase + 72u]) : 0.0;
    float invOld = mergeOld ? (1.0 / max(oldTotal, 1.0e-12)) : 0.0;

    // 3% uniform defensive floor keeps every bin positive so MIS never develops variance spikes.
    float floorVal = 0.03 / float(GUIDE_BINS);
    float totalW = 0.0;
    for (uint y = 0u; y < GUIDE_OCT_RES; y++)
    {
        float rowSum = 0.0;
        for (uint x = 0u; x < GUIDE_OCT_RES; x++)
        {
            uint idx = y * GUIDE_OCT_RES + x;
            float pNew = newBins[idx] * invNew;
            float p = mergeOld
                ? lerp(asfloat(guideGrid[rBase + idx]) * invOld, pNew, 0.35)
                : pNew;
            float val = p * 0.97 + floorVal;
            guideGrid[rBase + idx] = asuint(val);
            rowSum += val;
        }
        guideGrid[rBase + 64u + y] = asuint(rowSum);
        totalW += rowSum;
    }
    guideGrid[rBase + 72u] = asuint(totalW);
    guideGrid[rBase + 73u] = wTag;
}
