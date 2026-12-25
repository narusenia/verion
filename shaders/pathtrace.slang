// Megakernel path tracer: one thread runs whole paths, params[35] samples of its pixel in a row
// from sample params[6] (M1 items 6b and 6c). Only this thread touches its pixel's sums, so the
// image equals one dispatch per sample. The path code lives in include/pt_core.slang, shared with the wavefront kernels.

#define HAS_GUIDE_GRID 1
#define HAS_SCENE_EXT 1
#include "include/pt_core.slang"

RWStructuredBuffer<uint> guideGrid; // 20 (Metal) / 19 (Vulkan): online spatial-hash path guiding table
StructuredBuffer<uint> sceneExt;    // 21 (Metal) / 20 (Vulkan): heterogeneous volumes & procedural shader graphs

[shader("compute")]
[numthreads(8, 8, 1)]
void pathtrace(uint3 tid : SV_DispatchThreadID)
{
    if (tid.x >= params[0] || tid.y >= params[1])
        return;
    uint pixel = tid.y * params[0] + tid.x;
    uint o = 3 * pixel;
    float3 accRad = float3(accum[o], accum[o + 1], accum[o + 2]);
    bool ran = false;
    for (uint k = 0; k < params[35]; k++)
    {
        if (params[32] != 0 && !pixelActive(pixel))
            break; // adaptive sampling: converged
        uint sampleIdx = params[6] + k;
        PathState st = generatePathFor(tid.x, tid.y, sampleIdx);
        for (uint depth = 0; depth < params[7]; depth++)
        {
            Hit h = (depth == 0) ? tracePrimary(st.org, st.dir) : traceBounce(st.org, st.dir, st.cls);
            if (!shadePathGuided(st, h, depth, pixel, sampleIdx, guideGrid, sceneExt))
                break;
        }
        finishPathInto(st, pixel, accRad);
        ran = true;
    }
    if (ran)
    {
        accum[o] = accRad.x;
        accum[o + 1] = accRad.y;
        accum[o + 2] = accRad.z;
    }
}
