// Motion-vector temporal reprojection for ReSTIR DI/GI reservoirs (M8 item 5, REQ-ACC-002 / 005).
// Warps the previous frame's winning reservoirs into the current frame's pixel grid (`dstHalf`),
// rejecting disocclusions with the same depth, normal and object/material ID checks as M8 item 4.

StructuredBuffer<uint> reprojParams;  // 0 width, 1 height, 2 srcHalf, 3 dstHalf, 4 historyCap, 5 depthThresh (float), 6 normalThresh (float)
StructuredBuffer<float> prevRestir;   // previous frame's reservoir buffer (80 floats/px)
RWStructuredBuffer<float> curRestir;  // current frame's reservoir buffer (80 floats/px)
StructuredBuffer<float> motion;       // xy motion vector (prev_px - cur_px) in pixels
StructuredBuffer<float> normals;      // current frame world-space normals (xyz/px)
StructuredBuffer<float> albedoDepth;  // current frame albedo rgb + camera-forward depth (4 floats/px)
StructuredBuffer<uint> objectIds;     // current frame instance index + 1 (0 = miss)
StructuredBuffer<uint> materialIds;   // current frame material index + 1 (0 = miss)

static const uint RESTIR_HALF = 28;
static const uint RESTIR_STRIDE = 80;

[shader("compute")]
[numthreads(8, 8, 1)]
void restir_reproject(uint3 tid : SV_DispatchThreadID)
{
    uint w = reprojParams[0];
    uint h = reprojParams[1];
    if (tid.x >= w || tid.y >= h)
        return;

    uint pixel = tid.y * w + tid.x;
    uint srcHalf = reprojParams[2] & 1u;
    uint dstHalf = reprojParams[3] & 1u;
    uint dst = pixel * RESTIR_STRIDE + dstHalf * RESTIR_HALF;

    curRestir[dst + 14] = asfloat(0u);
    curRestir[dst + 27] = asfloat(0u);

    uint curMat = materialIds[pixel];
    if (curMat == 0u)
        return;

    float2 mv = float2(motion[2u * pixel], motion[2u * pixel + 1u]);
    int rx = int(round(float(tid.x) + mv.x));
    int ry = int(round(float(tid.y) + mv.y));
    if (rx < 0 || ry < 0 || rx >= int(w) || ry >= int(h))
        return;

    uint srcPx = uint(ry) * w + uint(rx);
    uint src = srcPx * RESTIR_STRIDE + srcHalf * RESTIR_HALF;
    if (asuint(prevRestir[src + 14]) == 0u)
        return;

    uint curObjMat = ((objectIds[pixel] & 0xFFFFu) << 16u) | (curMat & 0xFFFFu);
    if (asuint(prevRestir[src + 7]) != curObjMat)
        return;

    float curDepth = albedoDepth[4u * pixel + 3u];
    float prevDepth = prevRestir[src + 15];
    float depthThresh = asfloat(reprojParams[5]);
    if (abs(prevDepth - curDepth) > depthThresh * max(curDepth, 0.01))
        return;

    float3 curN = float3(normals[3u * pixel], normals[3u * pixel + 1u], normals[3u * pixel + 2u]);
    float3 prevN = float3(prevRestir[src + 11], prevRestir[src + 12], prevRestir[src + 13]);
    float normalThresh = asfloat(reprojParams[6]);
    if (dot(curN, prevN) < normalThresh)
        return;

    float cap = float(max(reprojParams[4], 1u));
    for (uint i = 0; i < RESTIR_HALF; i++)
        curRestir[dst + i] = prevRestir[src + i];

    curRestir[dst + 5] = min(prevRestir[src + 5], cap);
    curRestir[dst + 26] = min(prevRestir[src + 26], cap);
    curRestir[dst + 15] = curDepth;
}
