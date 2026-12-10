// GPU Stylization Pass (REQ-STY-007): mirrors `verion-stylization::stylize_image` on the GPU
// directly from the accumulated lighting AOVs and G-Buffer, eliminating 260 bytes/px readback.

StructuredBuffer<uint> stylizeParams;
StructuredBuffer<float> lighting;
StructuredBuffer<float> pixelStats;
StructuredBuffer<float> normals;
StructuredBuffer<float> albedoDepth;
StructuredBuffer<uint> materialIds;
StructuredBuffer<uint> stylizeHeaders;
StructuredBuffer<uint> stylizeLayers;
StructuredBuffer<float> stylizeData;
StructuredBuffer<uint> stylizeTexInfo;
StructuredBuffer<float> stylizeTexels;
StructuredBuffer<uint> ambientSums;
RWStructuredBuffer<float> outColor;
StructuredBuffer<uint> objectIds;
StructuredBuffer<uint> instances;
StructuredBuffer<float> uvSdf;
StructuredBuffer<float> tangents;

static const float PI = 3.14159265358979323846;
static const uint LIGHTING_STRIDE = 65;
static const uint SLOT_WORDS = 12;
static const uint LIGHT_SLOTS = 4;
static const uint HEADER_WORDS = 16;
static const uint LAYER_WORDS = 16;

static const uint LAYER_TOON_RAMP = 0;
static const uint LAYER_SHADOW_PALETTE = 1;
static const uint LAYER_RIM_LIGHT = 2;
static const uint LAYER_MATCAP = 3;
static const uint LAYER_STYLIZED_SPECULAR = 4;
static const uint LAYER_FACE_SHADOW = 5;
static const uint LAYER_HAIR_HIGHLIGHT = 6;

static const uint SHAPE_BAND = 0;
static const uint SHAPE_ELLIPSE = 1;
static const uint SHAPE_IMAGE = 2;

float lum(float3 c) { return dot(c, float3(0.2126, 0.7152, 0.0722)); }

float fmod6(float x) { return x - 6.0 * floor(x / 6.0); }

float smoothstepRust(float e0, float e1, float x)
{
    float t = clamp((x - e0) / (e1 - e0), 0.0, 1.0);
    return t * t * (3.0 - 2.0 * t);
}

float3 gradeColor(float3 c, float hueShift, float saturation, float value)
{
    float v = max(c.x, max(c.y, c.z));
    if (v <= 0.0)
        return c;
    float mn = min(c.x, min(c.y, c.z));
    float chroma = v - mn;
    float s = chroma / v;
    float h = 0.0;
    if (chroma > 0.0)
    {
        if (v == c.x)
            h = fmod6((c.y - c.z) / chroma);
        else if (v == c.y)
            h = (c.z - c.x) / chroma + 2.0;
        else
            h = (c.x - c.y) / chroma + 4.0;
    }
    h = fmod6(h + hueShift / 60.0);
    s = min(s * saturation, 1.0);
    v = v * value;
    float3 k = float3(fmod6(5.0 + h), fmod6(3.0 + h), fmod6(1.0 + h));
    return v * (1.0 - s * clamp(min(k, 4.0 - k), 0.0, 1.0));
}

float3 rampColor(float feather, float lightWrap, uint count, uint dataOff, float response)
{
    float r = clamp((response + lightWrap) / (1.0 + lightWrap), 0.0, 1.0);
    uint palOff = dataOff + count;
    float3 col = float3(stylizeData[palOff], stylizeData[palOff + 1], stylizeData[palOff + 2]);
    for (uint i = 0; i < count; i++)
    {
        float t = stylizeData[dataOff + i];
        uint po = palOff + (i + 1) * 3;
        float3 nextCol = float3(stylizeData[po], stylizeData[po + 1], stylizeData[po + 2]);
        float w = feather > 0.0 ? smoothstepRust(t - 0.5 * feather, t + 0.5 * feather, r) : (r >= t ? 1.0 : 0.0);
        col = col + (nextCol - col) * w;
    }
    return col;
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

[shader("compute")]
[numthreads(8, 8, 1)]
void stylize(uint3 tid : SV_DispatchThreadID)
{
    uint w = stylizeParams[0];
    uint h = stylizeParams[1];
    if (tid.x >= w || tid.y >= h)
        return;
    uint pixel = tid.y * w + tid.x;
    uint lo = pixel * LIGHTING_STRIDE;

    float invS = stylizeParams[3] != 0
        ? (1.0 / max(pixelStats[3 * pixel], 1.0))
        : (1.0 / float(max(stylizeParams[2], 1u)));

    float3 directDiffuse = float3(lighting[lo], lighting[lo + 1], lighting[lo + 2]) * invS;
    float3 indirectDiffuse = float3(lighting[lo + 3], lighting[lo + 4], lighting[lo + 5]) * invS;
    float3 physSpecular = float3(lighting[lo + 6], lighting[lo + 7], lighting[lo + 8]) * invS;
    float3 transmission = float3(lighting[lo + 9], lighting[lo + 10], lighting[lo + 11]) * invS;
    float3 emission = float3(lighting[lo + 12], lighting[lo + 13], lighting[lo + 14]) * invS;

    uint matId = materialIds[pixel];
    if (matId == 0 || matId > stylizeParams[21])
    {
        float3 sum = directDiffuse + indirectDiffuse + physSpecular + transmission + emission;
        outColor[3 * pixel] = sum.x;
        outColor[3 * pixel + 1] = sum.y;
        outColor[3 * pixel + 2] = sum.z;
        return;
    }

    float3 n = float3(normals[3 * pixel], normals[3 * pixel + 1], normals[3 * pixel + 2]);
    float3 albedo = float3(albedoDepth[4 * pixel], albedoDepth[4 * pixel + 1], albedoDepth[4 * pixel + 2]);
    float2 hitUv = float2(uvSdf[3 * pixel], uvSdf[3 * pixel + 1]);
    float hitFaceSdf = uvSdf[3 * pixel + 2];
    float3 hitTangent = float3(tangents[3 * pixel], tangents[3 * pixel + 1], tangents[3 * pixel + 2]);
    uint objId = objectIds[pixel];

    float tFov = asfloat(stylizeParams[4]);
    float aspect = float(w) / float(h);
    float3 dv = float3(
        (2.0 * (float(tid.x) + 0.5) / float(w) - 1.0 + asfloat(stylizeParams[5])) * aspect * tFov,
        (1.0 - 2.0 * (float(tid.y) + 0.5) / float(h) + asfloat(stylizeParams[6])) * tFov,
        -1.0
    );
    float invLen = rsqrt(dot(dv, dv));
    float3 r0 = float3(asfloat(stylizeParams[7]), asfloat(stylizeParams[8]), asfloat(stylizeParams[9]));
    float3 r1 = float3(asfloat(stylizeParams[10]), asfloat(stylizeParams[11]), asfloat(stylizeParams[12]));
    float3 r2 = float3(asfloat(stylizeParams[13]), asfloat(stylizeParams[14]), asfloat(stylizeParams[15]));
    float3 view = -float3(dot(r0, dv), dot(r1, dv), dot(r2, dv)) * invLen;
    float3 camRight = float3(r0.x, r1.x, r2.x);
    float3 camUp = float3(r0.y, r1.y, r2.y);
    float2 normalView = float2(dot(n, camRight), dot(n, camUp));

    float3 lightU[LIGHT_SLOTS];
    float lightResp[LIGHT_SLOTS];
    float3 lightS[LIGHT_SLOTS];
    float3 lightDir[LIGHT_SLOTS];
    float lightLit[LIGHT_SLOTS];
    for (uint s = 0; s < LIGHT_SLOTS; s++)
    {
        uint so = lo + 17u + SLOT_WORDS * s;
        lightU[s] = float3(lighting[so], lighting[so + 1], lighting[so + 2]) * invS;
        float lu = lighting[so + 3];
        lightResp[s] = lu > 0.0 ? (lighting[so + 4] / lu) : 0.0;
        lightS[s] = float3(lighting[so + 5], lighting[so + 6], lighting[so + 7]) * invS;
        float wd = lu + lum(float3(lighting[so + 5], lighting[so + 6], lighting[so + 7]));
        if (wd > 0.0)
        {
            lightDir[s] = float3(lighting[so + 8], lighting[so + 9], lighting[so + 10]) / wd;
            lightLit[s] = lighting[so + 11] / wd;
        }
        else
        {
            lightDir[s] = float3(0.0);
            lightLit[s] = 0.0;
        }
    }

    uint ho = (matId - 1u) * HEADER_WORDS;
    float hDiffuse = asfloat(stylizeHeaders[ho + 0]);
    float hSpec = asfloat(stylizeHeaders[ho + 1]);
    float hGi = asfloat(stylizeHeaders[ho + 2]);
    float hShadow = asfloat(stylizeHeaders[ho + 3]);
    float hRefl = asfloat(stylizeHeaders[ho + 5]);
    uint layerOff = stylizeHeaders[ho + 6];
    uint layerCount = stylizeHeaders[ho + 7];

    float3 ambient = float3(0.0);
    if (hGi > 0.0)
    {
        uint matCount = stylizeParams[21];
        float3 sumInd = float3(0.0);
        float3 sumAlb = float3(0.0);
        for (uint b = 0; b < 8u; b++)
        {
            uint ab = ((b * matCount) + (matId - 1u)) * 6u;
            sumInd += float3(asfloat(ambientSums[ab + 0]), asfloat(ambientSums[ab + 1]), asfloat(ambientSums[ab + 2]));
            sumAlb += float3(asfloat(ambientSums[ab + 3]), asfloat(ambientSums[ab + 4]), asfloat(ambientSums[ab + 5]));
        }
        ambient = float3(
            sumAlb.x > 1.0e-6 ? sumInd.x / sumAlb.x : 0.0,
            sumAlb.y > 1.0e-6 ? sumInd.y / sumAlb.y : 0.0,
            sumAlb.z > 1.0e-6 ? sumInd.z / sumAlb.z : 0.0
        );
    }

    float3 diffuse = directDiffuse;
    float3 indirect = lerp(indirectDiffuse, albedo * ambient, hGi);
    float3 specular = float3(0.0);
    for (uint s = 0; s < LIGHT_SLOTS; s++)
    {
        specular += lightS[s] * (max(dot(n, lightDir[s]), 0.0) * lightLit[s]);
    }
    specular = clamp(specular, float3(0.0), max(physSpecular, float3(0.0)));
    float3 reflections = physSpecular - specular;
    float reflectionKept = 1.0 - hRefl;
    float3 added = float3(0.0);

    for (uint li = 0; li < layerCount; li++)
    {
        uint lo2 = (layerOff + li) * LAYER_WORDS;
        uint kind = stylizeLayers[lo2];
        if (kind == LAYER_TOON_RAMP)
        {
            float feather = asfloat(stylizeLayers[lo2 + 1]);
            float wrap = asfloat(stylizeLayers[lo2 + 2]);
            uint count = stylizeLayers[lo2 + 3];
            uint dataOff = stylizeLayers[lo2 + 4];
            float3 toon = float3(0.0);
            for (uint s = 0; s < LIGHT_SLOTS; s++)
                toon += lightU[s] * rampColor(feather, wrap, count, dataOff, lightResp[s]);
            diffuse = lerp(diffuse, toon, hDiffuse);
        }
        else if (kind == LAYER_SHADOW_PALETTE)
        {
            float3 potential = lightU[0] + lightU[1] + lightU[2] + lightU[3];
            float full = lum(potential);
            float wSh = (full > 1.0e-6 ? clamp(1.0 - lum(diffuse) / full, 0.0, 1.0) : 0.0) * hShadow;
            float3 gd = gradeColor(diffuse, asfloat(stylizeLayers[lo2 + 1]), asfloat(stylizeLayers[lo2 + 2]), asfloat(stylizeLayers[lo2 + 3]));
            float3 gi = gradeColor(indirect, asfloat(stylizeLayers[lo2 + 4]), asfloat(stylizeLayers[lo2 + 5]), asfloat(stylizeLayers[lo2 + 6]));
            diffuse = lerp(diffuse, gd, wSh);
            indirect = lerp(indirect, gi, wSh);
        }
        else if (kind == LAYER_RIM_LIGHT)
        {
            float3 rimCol = float3(asfloat(stylizeLayers[lo2 + 1]), asfloat(stylizeLayers[lo2 + 2]), asfloat(stylizeLayers[lo2 + 3]));
            float rimWidth = asfloat(stylizeLayers[lo2 + 4]);
            float rimFeather = asfloat(stylizeLayers[lo2 + 5]);
            float followLight = asfloat(stylizeLayers[lo2 + 6]);
            float rimStrength = asfloat(stylizeLayers[lo2 + 7]);
            if (rimStrength > 0.0 && dot(n, n) >= 0.5)
            {
                float x = 1.0 - max(dot(n, view), 0.0);
                float edge = 1.0 - rimWidth;
                float band = rimFeather > 0.0 ? smoothstepRust(edge - 0.5 * rimFeather, edge + 0.5 * rimFeather, x) : (x >= edge ? 1.0 : 0.0);
                float totalW = 0.0;
                for (uint s = 0; s < LIGHT_SLOTS; s++)
                    totalW += lum(lightU[s]) + lum(lightS[s]);
                if (totalW > 0.0)
                {
                    float lit = 0.0;
                    for (uint s = 0; s < LIGHT_SLOTS; s++)
                    {
                        float ws = lum(lightU[s]) + lum(lightS[s]);
                        float face = clamp(dot(n, lightDir[s]), 0.0, 1.0);
                        float follow = 1.0 + (face - 1.0) * followLight;
                        lit += (ws / totalW) * follow * lightLit[s];
                    }
                    added += rimCol * (rimStrength * band * lit);
                }
            }
        }
        else if (kind == LAYER_MATCAP)
        {
            uint texSlot = stylizeLayers[lo2 + 1];
            if (texSlot > 0u)
            {
                float mcStrength = asfloat(stylizeLayers[lo2 + 2]);
                float mcAlbedo = asfloat(stylizeLayers[lo2 + 3]);
                float3 mc = bilinearTex(texSlot, 0.5 + 0.5 * normalView.x, 0.5 - 0.5 * normalView.y);
                mc *= 1.0 + (albedo - 1.0) * mcAlbedo;
                diffuse = lerp(diffuse, mc, mcStrength);
                indirect *= 1.0 - mcStrength;
                specular *= 1.0 - mcStrength;
                reflectionKept *= 1.0 - mcStrength;
            }
        }
        else if (kind == LAYER_STYLIZED_SPECULAR)
        {
            uint shape = stylizeLayers[lo2 + 1];
            uint param0 = stylizeLayers[lo2 + 2];
            float angle = asfloat(stylizeLayers[lo2 + 3]);
            float spSize = asfloat(stylizeLayers[lo2 + 4]);
            float spFeather = asfloat(stylizeLayers[lo2 + 5]);
            float3 spCol = float3(asfloat(stylizeLayers[lo2 + 6]), asfloat(stylizeLayers[lo2 + 7]), asfloat(stylizeLayers[lo2 + 8]));
            float spStrength = asfloat(stylizeLayers[lo2 + 9]);
            uint hasRamp = stylizeLayers[lo2 + 10];
            float3 st = float3(0.0);
            if (spStrength > 0.0 && dot(n, n) >= 0.5)
            {
                float3 r = dot(camRight, camRight) > 0.5 ? camRight : float3(1.0, 0.0, 0.0);
                float3 tx = r - n * dot(r, n);
                if (dot(tx, tx) < 1.0e-8)
                {
                    tx = abs(n.x) < 0.9 ? float3(1.0, 0.0, 0.0) : float3(0.0, 1.0, 0.0);
                    tx = tx - n * dot(tx, n);
                }
                tx = normalize(tx);
                float3 ty = cross(n, tx);
                float rad = radians(angle);
                float sn = sin(rad);
                float cs = cos(rad);
                float3 sumSp = float3(0.0);
                for (uint s = 0; s < LIGHT_SLOTS; s++)
                {
                    float3 hv = lightDir[s] + view;
                    float len2 = dot(hv, hv);
                    if (lum(lightS[s]) < 1.0e-6 || len2 < 1.0e-8)
                        continue;
                    float3 hn = hv * rsqrt(len2);
                    float nDotH = dot(n, hn);
                    if (nDotH <= 0.0)
                        continue;
                    float ox = dot(hn, tx);
                    float oy = dot(hn, ty);
                    if (shape == SHAPE_IMAGE)
                    {
                        if (param0 == 0u)
                            continue;
                        float a = cs * ox + sn * oy;
                        float b = -sn * ox + cs * oy;
                        float rr = max(sqrt(2.0 * spSize), 1.0e-4);
                        float u = 0.5 + 0.5 * a / rr;
                        float v = 0.5 - 0.5 * b / rr;
                        if (u < 0.0 || u > 1.0 || v < 0.0 || v > 1.0)
                            continue;
                        sumSp += bilinearTex(param0, u, v) * lightLit[s];
                        continue;
                    }
                    float xVal = 0.0;
                    if (shape == SHAPE_BAND)
                    {
                        xVal = 1.0 - nDotH;
                    }
                    else
                    {
                        float stretch = asfloat(param0);
                        float a = cs * ox + sn * oy;
                        float b = -sn * ox + cs * oy;
                        xVal = 0.5 * ((a / stretch) * (a / stretch) + b * b);
                    }
                    float3 band = float3(0.0);
                    if (hasRamp != 0u)
                    {
                        float resp = spSize > 0.0 ? clamp(1.0 - xVal / spSize, 0.0, 1.0) : (xVal <= 0.0 ? 1.0 : 0.0);
                        band = rampColor(asfloat(stylizeLayers[lo2 + 11]), asfloat(stylizeLayers[lo2 + 12]), stylizeLayers[lo2 + 13], stylizeLayers[lo2 + 14], resp);
                    }
                    else if (spFeather > 0.0)
                    {
                        band = float3(1.0 - smoothstepRust(spSize - 0.5 * spFeather, spSize + 0.5 * spFeather, xVal));
                    }
                    else
                    {
                        band = float3(xVal <= spSize ? 1.0 : 0.0);
                    }
                    sumSp += band * lightLit[s];
                }
                st = spCol * spStrength * sumSp;
            }
            specular = lerp(specular, st, hSpec);
        }
        else if (kind == LAYER_FACE_SHADOW)
        {
            uint texSlot = stylizeLayers[lo2 + 1];
            float3 fwdLoc = float3(asfloat(stylizeLayers[lo2 + 2]), asfloat(stylizeLayers[lo2 + 3]), asfloat(stylizeLayers[lo2 + 4]));
            float3 rgtLoc = float3(asfloat(stylizeLayers[lo2 + 5]), asfloat(stylizeLayers[lo2 + 6]), asfloat(stylizeLayers[lo2 + 7]));
            float3 shCol = float3(asfloat(stylizeLayers[lo2 + 8]), asfloat(stylizeLayers[lo2 + 9]), asfloat(stylizeLayers[lo2 + 10]));
            float fsFeather = asfloat(stylizeLayers[lo2 + 11]);
            float fsOffset = asfloat(stylizeLayers[lo2 + 12]);
            float fsStrength = asfloat(stylizeLayers[lo2 + 13]);
            bool fsFlip = stylizeLayers[lo2 + 14] != 0u;
            bool hasInput = (texSlot > 0u) || (hitFaceSdf >= 0.0);
            if (fsStrength > 0.0 && dot(n, n) >= 0.5 && hasInput)
            {
                float3 wf0 = fwdLoc;
                float3 wr0 = rgtLoc;
                if (objId > 0u)
                {
                    uint ib = (objId - 1u) * 16u + 4u;
                    float3 m0 = float3(asfloat(instances[ib]), asfloat(instances[ib + 1]), asfloat(instances[ib + 2]));
                    float3 m1 = float3(asfloat(instances[ib + 4]), asfloat(instances[ib + 5]), asfloat(instances[ib + 6]));
                    float3 m2 = float3(asfloat(instances[ib + 8]), asfloat(instances[ib + 9]), asfloat(instances[ib + 10]));
                    wf0 = float3(dot(m0, fwdLoc), dot(m1, fwdLoc), dot(m2, fwdLoc));
                    wr0 = float3(dot(m0, rgtLoc), dot(m1, rgtLoc), dot(m2, rgtLoc));
                }
                float wfLen2 = dot(wf0, wf0);
                if (wfLen2 >= 1.0e-12)
                {
                    float3 wf = wf0 * rsqrt(wfLen2);
                    float3 wr1 = wr0 - wf * dot(wr0, wf);
                    float wrLen2 = dot(wr1, wr1);
                    if (wrLen2 >= 1.0e-12)
                    {
                        float3 wr = wr1 * rsqrt(wrLen2);
                        float uWrap = hitUv.x - floor(hitUv.x);
                        float vWrap = hitUv.y - floor(hitUv.y);
                        float3 faceDiff = float3(0.0);
                        for (uint s = 0; s < LIGHT_SLOTS; s++)
                        {
                            float3 ld = lightDir[s];
                            if (dot(ld, ld) < 1.0e-6)
                            {
                                faceDiff += lightU[s] * lightResp[s];
                                continue;
                            }
                            float lx = dot(ld, wr);
                            float lz = dot(ld, wf);
                            float hlen2 = lx * lx + lz * lz;
                            float fDot = hlen2 > 1.0e-12 ? clamp(lz * rsqrt(hlen2), -1.0, 1.0) : 0.0;
                            bool rightSide = fsFlip ? (lx < 0.0) : (lx >= 0.0);
                            float thresh = clamp(acos(fDot) / PI + fsOffset, 0.0, 1.0);
                            float sdf = 0.0;
                            if (texSlot > 0u)
                            {
                                float su = rightSide ? uWrap : (1.0 - uWrap);
                                sdf = bilinearTex(texSlot, su, vWrap).x;
                            }
                            else
                            {
                                float sc = clamp(hitFaceSdf, 0.0, 1.0);
                                sdf = rightSide ? sc : (1.0 - sc);
                            }
                            float fLit = fsFeather > 0.0
                                ? smoothstepRust(thresh - 0.5 * fsFeather, thresh + 0.5 * fsFeather, sdf)
                                : (sdf >= thresh ? 1.0 : 0.0);
                            float lit = fLit * lightLit[s];
                            float3 tint = shCol + (float3(1.0) - shCol) * lit;
                            faceDiff += lightU[s] * tint;
                        }
                        diffuse = lerp(diffuse, faceDiff, hDiffuse * fsStrength);
                    }
                }
            }
        }
        else if (kind == LAYER_HAIR_HIGHLIGHT)
        {
            uint shiftTex = stylizeLayers[lo2 + 1];
            float3 hCol = float3(asfloat(stylizeLayers[lo2 + 2]), asfloat(stylizeLayers[lo2 + 3]), asfloat(stylizeLayers[lo2 + 4]));
            float hStr = asfloat(stylizeLayers[lo2 + 5]);
            float hSize = asfloat(stylizeLayers[lo2 + 6]);
            float hFeather = asfloat(stylizeLayers[lo2 + 7]);
            float hShift = asfloat(stylizeLayers[lo2 + 8]);
            float hShiftScale = asfloat(stylizeLayers[lo2 + 9]);
            float hAngle = asfloat(stylizeLayers[lo2 + 10]);
            float3 secCol = float3(asfloat(stylizeLayers[lo2 + 11]), asfloat(stylizeLayers[lo2 + 12]), asfloat(stylizeLayers[lo2 + 13]));
            float secStr = asfloat(stylizeLayers[lo2 + 14]);
            float secShift = asfloat(stylizeLayers[lo2 + 15]);
            float3 hairSp = float3(0.0);
            if ((hStr > 0.0 || secStr > 0.0) && dot(n, n) >= 0.5)
            {
                float3 t0 = dot(hitTangent, hitTangent) > 0.25
                    ? hitTangent
                    : (abs(n.y) < 0.9 ? float3(0.0, 1.0, 0.0) : float3(1.0, 0.0, 0.0));
                float3 t = t0 - n * dot(t0, n);
                if (dot(t, t) < 1.0e-8)
                {
                    float3 fb = abs(n.x) < 0.9 ? float3(1.0, 0.0, 0.0) : float3(0.0, 1.0, 0.0);
                    t = fb - n * dot(fb, n);
                }
                t = normalize(t);
                float3 b = cross(n, t);
                float rad = radians(hAngle);
                float3 tDir = cos(rad) * t + sin(rad) * b;

                float texShift = 0.0;
                if (shiftTex > 0u)
                {
                    float uWrap = hitUv.x - floor(hitUv.x);
                    float vWrap = hitUv.y - floor(hitUv.y);
                    texShift = (bilinearTex(shiftTex, uWrap, vWrap).x - 0.5) * hShiftScale;
                }
                float3 t1v = tDir + n * (hShift + texShift);
                float3 t1 = t1v / max(length(t1v), 1.0e-6);
                float3 t2v = tDir + n * (secShift + texShift);
                float3 t2 = t2v / max(length(t2v), 1.0e-6);

                for (uint s = 0; s < LIGHT_SLOTS; s++)
                {
                    float3 hv = lightDir[s] + view;
                    float len2 = dot(hv, hv);
                    if (lum(lightS[s]) < 1.0e-6 || len2 < 1.0e-8)
                        continue;
                    float3 hn = hv * rsqrt(len2);
                    if (dot(n, hn) <= 0.0)
                        continue;
                    if (hStr > 0.0)
                    {
                        float td1 = clamp(dot(t1, hn), -1.0, 1.0);
                        float x1 = 1.0 - sqrt(max(1.0 - td1 * td1, 0.0));
                        float b1 = hFeather > 0.0
                            ? (1.0 - smoothstepRust(hSize - 0.5 * hFeather, hSize + 0.5 * hFeather, x1))
                            : (x1 <= hSize ? 1.0 : 0.0);
                        hairSp += hCol * (hStr * b1 * lightLit[s]);
                    }
                    if (secStr > 0.0)
                    {
                        float td2 = clamp(dot(t2, hn), -1.0, 1.0);
                        float x2 = 1.0 - sqrt(max(1.0 - td2 * td2, 0.0));
                        float b2 = hFeather > 0.0
                            ? (1.0 - smoothstepRust(hSize - 0.5 * hFeather, hSize + 0.5 * hFeather, x2))
                            : (x2 <= hSize ? 1.0 : 0.0);
                        hairSp += secCol * (secStr * b2 * lightLit[s]);
                    }
                }
            }
            specular = lerp(specular, hairSp, hSpec);
        }
    }

    float3 fin = diffuse + indirect + specular + reflections * reflectionKept + transmission + emission + added;
    outColor[3 * pixel] = fin.x;
    outColor[3 * pixel + 1] = fin.y;
    outColor[3 * pixel + 2] = fin.z;
}
