// GPU PostProcess pass (REQ-STY-009 / 011): screen-space outline and color grade.
// Serves as the landing spot for M8 bloom and chromatic aberration as well.

StructuredBuffer<uint> stylizeParams;
StructuredBuffer<float> inColor;
StructuredBuffer<float> normals;
StructuredBuffer<float> albedoDepth;
StructuredBuffer<uint> objectIds;
StructuredBuffer<uint> materialIds;
StructuredBuffer<uint> stylizeHeaders;
RWStructuredBuffer<float> outBeauty;

static const uint HEADER_WORDS = 16;

float lum(float3 c) { return dot(c, float3(0.2126, 0.7152, 0.0722)); }

[shader("compute")]
[numthreads(8, 8, 1)]
void postprocess(uint3 tid : SV_DispatchThreadID)
{
    uint w = stylizeParams[0];
    uint h = stylizeParams[1];
    if (tid.x >= w || tid.y >= h)
        return;
    uint pixel = tid.y * w + tid.x;
    float3 col = float3(inColor[3 * pixel], inColor[3 * pixel + 1], inColor[3 * pixel + 2]);

    uint id = materialIds[pixel];
    if (id > 0u && id <= stylizeParams[21])
    {
        uint ho = (id - 1u) * HEADER_WORDS;
        if (stylizeHeaders[ho + 8] != 0u)
        {
            float opacity = asfloat(stylizeHeaders[ho + 4]);
            float3 lineCol = float3(
                asfloat(stylizeHeaders[ho + 9]),
                asfloat(stylizeHeaders[ho + 10]),
                asfloat(stylizeHeaders[ho + 11])
            );
            float lineW = asfloat(stylizeHeaders[ho + 12]);
            float depthThresh = asfloat(stylizeHeaders[ho + 13]);
            float minCos = asfloat(stylizeHeaders[ho + 14]);
            int r = int(ceil(lineW));
            float w2 = lineW * lineW;
            float myDepth = albedoDepth[4 * pixel + 3];
            uint myObj = objectIds[pixel];
            float3 myN = float3(normals[3 * pixel], normals[3 * pixel + 1], normals[3 * pixel + 2]);
            bool edge = false;
            for (int dy = -r; dy <= r && !edge; dy++)
            {
                int ny = int(tid.y) + dy;
                if (ny < 0 || ny >= int(h))
                    continue;
                for (int dx = -r; dx <= r; dx++)
                {
                    if (dx == 0 && dy == 0)
                        continue;
                    if (float(dx * dx + dy * dy) > w2)
                        continue;
                    int nx = int(tid.x) + dx;
                    if (nx < 0 || nx >= int(w))
                        continue;
                    uint j = uint(ny) * w + uint(nx);
                    uint nMat = materialIds[j];
                    float nDepth = albedoDepth[4 * j + 3];
                    bool sameObj = objectIds[j] == myObj;
                    float3 nN = float3(normals[3 * j], normals[3 * j + 1], normals[3 * j + 2]);
                    if (nMat == 0u || nDepth > myDepth * (1.0 + depthThresh) || (sameObj && dot(myN, nN) < minCos))
                    {
                        edge = true;
                        break;
                    }
                }
            }
            if (edge)
                col = lerp(col, lineCol, opacity);
        }
    }

    if (stylizeParams[23] != 0u)
    {
        float gain = asfloat(stylizeParams[16]);
        float sat = asfloat(stylizeParams[17]);
        float3 wb = float3(asfloat(stylizeParams[18]), asfloat(stylizeParams[19]), asfloat(stylizeParams[20]));
        float3 c = col * gain * wb;
        float l = lum(c);
        col = max(l + (c - l) * sat, float3(0.0));
    }

    outBeauty[3 * pixel] = col.x;
    outBeauty[3 * pixel + 1] = col.y;
    outBeauty[3 * pixel + 2] = col.z;
}
