// Separable 1D horizontal soft-knee bright-extract + Gaussian bloom pass.
// Paired with the 1D vertical reduction in `shaders/postprocess.slang`, this matches the exact
// 2D Gaussian kernel `exp(-(dx^2 + dy^2) / (2 * sigma^2))` at every pixel (including image borders)
// while reducing cost from O(R^2) to O(R).

StructuredBuffer<uint> stylizeParams;
StructuredBuffer<float> inColor;
RWStructuredBuffer<float> outBloomH;

float bloomLum(float3 c) { return dot(c, float3(0.2126, 0.7152, 0.0722)); }

float3 softKneeBright(float3 c, float threshold)
{
    float l = max(bloomLum(c), 0.0);
    float knee = max(threshold * 0.5, 1.0e-4);
    float soft = clamp(l - threshold + knee, 0.0, 2.0 * knee);
    soft = (soft * soft) / (4.0 * knee);
    float contrib = max(max(soft, l - threshold) / max(l, 1.0e-5), 0.0);
    return c * contrib;
}

[shader("compute")]
[numthreads(8, 8, 1)]
void bloom_h(uint3 tid : SV_DispatchThreadID)
{
    uint w = stylizeParams[0];
    uint h = stylizeParams[1];
    if (tid.x >= w || tid.y >= h)
        return;

    float threshold = asfloat(stylizeParams[25]);
    float radius = clamp(asfloat(stylizeParams[26]), 0.5, 16.0);
    int r = int(ceil(radius));
    float sigma = max(radius * 0.5, 0.5);
    float inv2sig2 = 0.5 / (sigma * sigma);

    uint rowBase = tid.y * w;
    float3 sum = float3(0.0);
    float wsum = 0.0;
    for (int dx = -r; dx <= r; dx++)
    {
        int sx = int(tid.x) + dx;
        if (sx < 0 || sx >= int(w))
            continue;
        uint j = 3u * (rowBase + uint(sx));
        float3 sc = float3(inColor[j], inColor[j + 1u], inColor[j + 2u]);
        float wt = exp(-float(dx * dx) * inv2sig2);
        sum += wt * softKneeBright(sc, threshold);
        wsum += wt;
    }

    float3 outVal = wsum > 0.0 ? (sum / wsum) : float3(0.0);
    uint dst = 3u * (rowBase + tid.x);
    outBloomH[dst] = outVal.x;
    outBloomH[dst + 1u] = outVal.y;
    outBloomH[dst + 2u] = outVal.z;
}
