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
StructuredBuffer<float> uvSdf;
StructuredBuffer<float> coverage;
StructuredBuffer<uint> stylizeTexInfo;
StructuredBuffer<float> stylizeTexels;

static const uint HEADER_WORDS = 20;

float lum(float3 c) { return dot(c, float3(0.2126, 0.7152, 0.0722)); }

float smoothstepRust(float e0, float e1, float x)
{
    float t = clamp((x - e0) / (e1 - e0), 0.0, 1.0);
    return t * t * (3.0 - 2.0 * t);
}

float3 bilinearTex(uint texSlot, float u, float v)
{
    uint ti = (texSlot - 1u) * 3u;
    uint off = stylizeTexInfo[ti];
    uint w = stylizeTexInfo[ti + 1];
    uint h = stylizeTexInfo[ti + 2];
    float x = clamp(u * float(w) - 0.5, 0.0, float(w - 1u));
    float y = clamp(v * float(h) - 0.5, 0.0, float(h - 1u));
    uint x0 = uint(x);
    uint y0 = uint(y);
    uint x1 = min(x0 + 1u, w - 1u);
    uint y1 = min(y0 + 1u, h - 1u);
    float fx = x - float(x0);
    float fy = y - float(y0);
    uint o00 = 3u * (off + y0 * w + x0);
    uint o10 = 3u * (off + y0 * w + x1);
    uint o01 = 3u * (off + y1 * w + x0);
    uint o11 = 3u * (off + y1 * w + x1);
    float3 c00 = float3(stylizeTexels[o00], stylizeTexels[o00 + 1], stylizeTexels[o00 + 2]);
    float3 c10 = float3(stylizeTexels[o10], stylizeTexels[o10 + 1], stylizeTexels[o10 + 2]);
    float3 c01 = float3(stylizeTexels[o01], stylizeTexels[o01 + 1], stylizeTexels[o01 + 2]);
    float3 c11 = float3(stylizeTexels[o11], stylizeTexels[o11 + 1], stylizeTexels[o11 + 2]);
    return lerp(lerp(c00, c10, fx), lerp(c01, c11, fx), fy);
}

float3 sampleColor(uint w, uint h, float x, float y)
{
    float cx = clamp(x, 0.0, float(w - 1u));
    float cy = clamp(y, 0.0, float(h - 1u));
    uint x0 = uint(floor(cx));
    uint y0 = uint(floor(cy));
    uint x1 = min(x0 + 1u, w - 1u);
    uint y1 = min(y0 + 1u, h - 1u);
    float fx = cx - float(x0);
    float fy = cy - float(y0);
    uint i00 = 3u * (y0 * w + x0);
    uint i10 = 3u * (y0 * w + x1);
    uint i01 = 3u * (y1 * w + x0);
    uint i11 = 3u * (y1 * w + x1);
    float3 c00 = float3(inColor[i00], inColor[i00 + 1u], inColor[i00 + 2u]);
    float3 c10 = float3(inColor[i10], inColor[i10 + 1u], inColor[i10 + 2u]);
    float3 c01 = float3(inColor[i01], inColor[i01 + 1u], inColor[i01 + 2u]);
    float3 c11 = float3(inColor[i11], inColor[i11 + 1u], inColor[i11 + 2u]);
    return lerp(lerp(c00, c10, fx), lerp(c01, c11, fx), fy);
}

float3 softKneeBright(float3 c, float threshold)
{
    float l = max(lum(c), 0.0);
    float knee = max(threshold * 0.5, 1.0e-4);
    float soft = clamp(l - threshold + knee, 0.0, 2.0 * knee);
    soft = (soft * soft) / (4.0 * knee);
    float contrib = max(max(soft, l - threshold) / max(l, 1.0e-5), 0.0);
    return c * contrib;
}

[shader("compute")]
[numthreads(8, 8, 1)]
void postprocess(uint3 tid : SV_DispatchThreadID)
{
    uint w = stylizeParams[0];
    uint h = stylizeParams[1];
    if (tid.x >= w || tid.y >= h)
        return;
    uint pixel = tid.y * w + tid.x;
    float ca = asfloat(stylizeParams[27]);
    float3 col;
    if (ca > 0.0)
    {
        float nx = (float(tid.x) + 0.5) / float(w) * 2.0 - 1.0;
        float ny = (float(tid.y) + 0.5) / float(h) * 2.0 - 1.0;
        float sx = nx * ca;
        float sy = ny * ca;
        float cr = sampleColor(w, h, float(tid.x) + sx, float(tid.y) + sy).x;
        float cg = inColor[3u * pixel + 1u];
        float cb = sampleColor(w, h, float(tid.x) - sx, float(tid.y) - sy).z;
        col = float3(cr, cg, cb);
    }
    else
    {
        col = float3(inColor[3u * pixel], inColor[3u * pixel + 1u], inColor[3u * pixel + 2u]);
    }

    float bloomIntensity = asfloat(stylizeParams[24]);
    if (bloomIntensity > 0.0)
    {
        float threshold = asfloat(stylizeParams[25]);
        float radius = clamp(asfloat(stylizeParams[26]), 0.5, 16.0);
        int r = int(ceil(radius));
        float sigma = max(radius * 0.5, 0.5);
        float inv2sig2 = 0.5 / (sigma * sigma);
        float3 sum = float3(0.0);
        float wsum = 0.0;
        for (int dy = -r; dy <= r; dy++)
        {
            int sy = int(tid.y) + dy;
            if (sy < 0 || sy >= int(h))
                continue;
            for (int dx = -r; dx <= r; dx++)
            {
                int sx = int(tid.x) + dx;
                if (sx < 0 || sx >= int(w))
                    continue;
                uint j = 3u * (uint(sy) * w + uint(sx));
                float3 sc = float3(inColor[j], inColor[j + 1u], inColor[j + 2u]);
                float wt = exp(-float(dx * dx + dy * dy) * inv2sig2);
                sum += wt * softKneeBright(sc, threshold);
                wsum += wt;
            }
        }
        if (wsum > 0.0)
            col += sum * (bloomIntensity / wsum);
    }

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
            float sm = asfloat(stylizeHeaders[ho + 15]);
            float distFade = asfloat(stylizeHeaders[ho + 16]);
            uint maskSlot = stylizeHeaders[ho + 17];
            float myDepth = albedoDepth[4 * pixel + 3];
            float effW = lineW;
            if (distFade > 0.0 && myDepth > 0.0)
                effW *= clamp(distFade / myDepth, 0.0, 1.0);
            if (maskSlot > 0u)
            {
                float uWrap = uvSdf[3 * pixel] - floor(uvSdf[3 * pixel]);
                float vWrap = uvSdf[3 * pixel + 1] - floor(uvSdf[3 * pixel + 1]);
                effW *= clamp(bilinearTex(maskSlot, uWrap, vWrap).x, 0.0, 1.0);
            }
            if (effW > 1.0e-4)
            {
                float widthAlpha = clamp(effW, 0.0, 1.0);
                float searchW = max(effW, 1.0);
                float maxD = searchW + sm;
                float maxD2 = maxD * maxD;
                int r = int(ceil(maxD));
                uint myObj = objectIds[pixel];
                float3 myN = float3(normals[3 * pixel], normals[3 * pixel + 1], normals[3 * pixel + 2]);
                float edgeAlpha = 0.0;
                if (sm > 0.0)
                {
                    float cov = coverage[pixel];
                    if (cov > 0.0 && cov < 1.0)
                        edgeAlpha = clamp((1.0 - cov) * 2.0, 0.0, 1.0);
                }
                for (int dy = -r; dy <= r && edgeAlpha < 1.0; dy++)
                {
                    int ny = int(tid.y) + dy;
                    if (ny < 0 || ny >= int(h))
                        continue;
                    for (int dx = -r; dx <= r; dx++)
                    {
                        if (dx == 0 && dy == 0)
                            continue;
                        float d2 = float(dx * dx + dy * dy);
                        if (d2 > maxD2)
                            continue;
                        int nx = int(tid.x) + dx;
                        if (nx < 0 || nx >= int(w))
                            continue;
                        float d = sqrt(d2);
                        float wRad = sm > 0.0 ? clamp((maxD - d) / sm, 0.0, 1.0) : (d <= searchW ? 1.0 : 0.0);
                        if (wRad <= 0.0)
                            continue;
                        uint j = uint(ny) * w + uint(nx);
                        uint nMat = materialIds[j];
                        float nDepth = albedoDepth[4 * j + 3];
                        bool sameObj = objectIds[j] == myObj;
                        float3 nN = float3(normals[3 * j], normals[3 * j + 1], normals[3 * j + 2]);
                        float eSil = nMat == 0u ? 1.0 : 0.0;
                        float rel = (nDepth - myDepth) / max(myDepth, 1.0e-6);
                        float eDepth = sm > 0.0
                            ? smoothstepRust(depthThresh, depthThresh + max(depthThresh * sm, 1.0e-4), rel)
                            : (rel > depthThresh ? 1.0 : 0.0);
                        float eCrease = 0.0;
                        if (sameObj)
                        {
                            float ndot = dot(myN, nN);
                            eCrease = sm > 0.0
                                ? smoothstepRust(minCos, minCos - 0.15 * sm, ndot)
                                : (ndot < minCos ? 1.0 : 0.0);
                        }
                        float e = max(eSil, max(eDepth, eCrease)) * wRad;
                        edgeAlpha = max(edgeAlpha, e);
                        if (edgeAlpha >= 1.0)
                            break;
                    }
                }
                float alpha = clamp(opacity * widthAlpha * edgeAlpha, 0.0, 1.0);
                if (alpha > 0.0)
                    col = lerp(col, lineCol, alpha);
            }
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
