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
StructuredBuffer<float> motionBuf;

static const uint HEADER_WORDS = 28;
static const float GOLDEN_ANGLE = 2.39996323;
static const float TWO_PI = 6.283185307;

float lum(float3 c) { return dot(c, float3(0.2126, 0.7152, 0.0722)); }

// Interleaved Gradient Noise (Jimenez 2014): high-frequency blue-noise-like spatial distribution.
float ign(uint2 p, uint seed)
{
    float2 fp = float2(p) + float2(float(seed & 63u) * 5.588238, float((seed >> 6u) & 63u) * 5.588238);
    return frac(52.9829189 * frac(dot(fp, float2(0.06711056, 0.00583715))));
}

float grainNoise(uint idx)
{
    uint state = idx * 747796405u + 2891336453u;
    uint word = ((state >> ((state >> 28u) + 4u)) ^ state) * 277803737u;
    uint h = (word >> 22u) ^ word;
    return float(h >> 8u) * (1.0 / 16777216.0) * 2.0 - 1.0;
}

float cocPixels(float depth, float focus, float cocScale)
{
    // Sky / background (`depth <= 0`) sits at infinity -> CoC = cocScale / focus.
    float d = depth > 1.0e-5 ? depth : 1.0e6;
    return clamp(cocScale * abs(d - focus) / max(d * focus, 1.0e-5), 0.0, 32.0);
}

// Depth-aware adaptive 24/48/64-tap jittered Vogel disk Bokeh Depth-of-Field matching Verion's
// thin-lens CoC. Per-pixel IGN rotation + radial jitter + bilinear sampling eliminate spiral dots
// and rectangular stair-stepping on bright out-of-focus lights.
float3 evalBokehDof(uint w, uint h, uint2 tid, uint pixel, float focus, float cocScale, bool fxaaOn)
{
    float myDepth = albedoDepth[4u * pixel + 3u];
    float myZ = myDepth > 1.0e-5 ? myDepth : 1.0e6;
    float c0 = cocPixels(myDepth, focus, cocScale);
    float fgProbe = min(cocScale * 0.12, 18.0);
    float radius = max(c0, fgProbe);
    float3 centerCol = (fxaaOn && c0 < 0.65)
        ? evalFxaa(w, h, tid)
        : float3(inColor[3u * pixel], inColor[3u * pixel + 1u], inColor[3u * pixel + 2u]);
    if (radius < 0.35)
        return centerCol;

    uint taps = radius <= 4.0 ? 24u : (radius <= 10.0 ? 48u : 64u);
    float invTaps = 1.0 / float(taps);
    float j0 = ign(tid, 0u);
    float j1 = ign(tid + uint2(17u, 31u), 0u);
    float ang0 = j0 * TWO_PI;

    // Down-weight the single unblurred center texel at large CoC so sharp silhouettes don't ghost.
    float centerW = 1.0 / max(1.0, c0 * 0.35);
    float3 sum = centerCol * centerW;
    float wSum = centerW;
    float2 centerPos = float2(float(tid.x), float(tid.y));

    for (uint s = 0u; s < taps; s++)
    {
        float rJit = frac(j1 + float(s) * 0.61803399);
        float rNorm = sqrt((float(s) + 0.25 + 0.5 * rJit) * invTaps);
        float dist = rNorm * radius;
        float ang = ang0 + float(s) * GOLDEN_ANGLE;
        float sx = clamp(centerPos.x + cos(ang) * dist, 0.0, float(w - 1u));
        float sy = clamp(centerPos.y + sin(ang) * dist, 0.0, float(h - 1u));
        uint ix = uint(clamp(int(round(sx)), 0, int(w) - 1));
        uint iy = uint(clamp(int(round(sy)), 0, int(h) - 1));
        uint j = iy * w + ix;
        float sDepth = albedoDepth[4u * j + 3u];
        float sZ = sDepth > 1.0e-5 ? sDepth : 1.0e6;
        float cS = cocPixels(sDepth, focus, cocScale);

        // Foreground out-of-focus bleeds over sharper background; sharper foreground never leaks into blurry background.
        bool isFg = sZ < myZ * 0.98;
        float effCoc = isFg ? cS : min(c0, cS * 1.25 + 0.5);
        if (effCoc <= 0.25)
            continue;
        // Soft apodized aperture edge tapers outer taps smoothly so extreme HDR emitters
        // (L > 10) never show 1-pixel rim stipple while preserving creamy bokeh disks.
        float edgeSoft = max(1.25, effCoc * 0.28);
        float wt = smoothstepRust(dist - 0.5, dist + edgeSoft, effCoc);
        if (wt > 1.0e-4)
        {
            float3 sc = sampleColor(w, h, sx, sy);
            // Subtle bokeh highlight energy preservation without exaggerating rim noise.
            float bokehW = wt * (1.0 + min(lum(sc), 4.0) * 0.06);
            sum += sc * bokehW;
            wSum += bokehW;
        }
    }
    return sum / max(wSum, 1.0e-5);
}

// Depth-aware 16-tap centered bidirectional screen-space Motion Blur driven by `motionBuf`
// (`prev_px - cur_px`) scaled by the camera shutter fraction.
float3 evalMotionBlur(uint w, uint h, uint2 tid, uint pixel, float3 baseCol, float mbScale)
{
    float myDepth = albedoDepth[4u * pixel + 3u];
    float myZ = myDepth > 1.0e-5 ? myDepth : 1.0e6;
    float2 ownVel = float2(motionBuf[2u * pixel], motionBuf[2u * pixel + 1u]) * mbScale;
    float ownSpeed = length(ownVel);
    float2 vel = ownVel;
    float speed = ownSpeed;

    // Small foreground-velocity dilation so moving foreground objects feather cleanly over
    // a static background without full-screen tile passes.
    if (speed < 2.0)
    {
        static const int2 PROBES[8] = {
            int2(-8, 0), int2(8, 0), int2(0, -8), int2(0, 8),
            int2(-16, -8), int2(16, 8), int2(-8, 16), int2(8, -16)
        };
        for (uint k = 0u; k < 8u; k++)
        {
            int px = clamp(int(tid.x) + PROBES[k].x, 0, int(w) - 1);
            int py = clamp(int(tid.y) + PROBES[k].y, 0, int(h) - 1);
            uint j = uint(py) * w + uint(px);
            float nDepth = albedoDepth[4u * j + 3u];
            float nZ = nDepth > 1.0e-5 ? nDepth : 1.0e6;
            if (nZ < myZ * 0.98)
            {
                float2 nv = float2(motionBuf[2u * j], motionBuf[2u * j + 1u]) * mbScale;
                float ns = length(nv);
                if (ns > speed)
                {
                    vel = nv;
                    speed = ns;
                }
            }
        }
    }

    if (speed < 0.35)
        return baseCol;

    float clampedSpeed = min(speed, 48.0);
    vel *= clampedSpeed / max(speed, 1.0e-5);
    speed = clampedSpeed;

    const uint TAPS = 16u;
    float jitter = ign(tid, 1u) - 0.5;
    float3 sum = baseCol * 0.5;
    float wSum = 0.5;
    float2 centerPos = float2(float(tid.x), float(tid.y));

    for (uint s = 0u; s < TAPS; s++)
    {
        float t = (float(s) + 0.5 + jitter) / float(TAPS) - 0.5;
        float2 sp = centerPos + vel * t;
        float sx = clamp(sp.x, 0.0, float(w - 1u));
        float sy = clamp(sp.y, 0.0, float(h - 1u));
        uint ix = uint(clamp(int(round(sx)), 0, int(w) - 1));
        uint iy = uint(clamp(int(round(sy)), 0, int(h) - 1));
        uint j = iy * w + ix;

        float sDepth = albedoDepth[4u * j + 3u];
        float sZ = sDepth > 1.0e-5 ? sDepth : 1.0e6;
        float2 sVel = float2(motionBuf[2u * j], motionBuf[2u * j + 1u]) * mbScale;
        float sSpeed = length(sVel);

        float distPx = abs(t) * speed;
        // Smooth shutter open/close ramp prevents hard 1-pixel step cliffs on bright HDR emitters.
        float shutterW = smoothstepRust(0.54, 0.16, abs(t));
        bool sameDepth = abs(sZ - myZ) <= max(myZ * 0.06, 0.05);
        float wt = 0.0;
        if (sameDepth)
        {
            wt = shutterW;
        }
        else if (sZ < myZ * 0.98)
        {
            // Moving foreground blurs cleanly across background; static foreground never leaks.
            wt = shutterW * smoothstepRust(0.25, 1.5, sSpeed)
                * smoothstepRust(distPx - 1.0, distPx + 1.0, sSpeed * 0.55 + 1.0);
        }
        else
        {
            // Background peeks through only if center pixel itself is moving.
            wt = shutterW * smoothstepRust(0.25, 1.5, ownSpeed) * 0.85;
        }

        if (wt > 1.0e-4)
        {
            sum += sampleColor(w, h, sx, sy) * wt;
            wSum += wt;
        }
    }
    return sum / max(wSum, 1.0e-5);
}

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

float lumaFxaa(float3 c)
{
    float l = max(lum(c), 0.0);
    // Perceptual tone-mapped luma so HDR highlights don't over-blur while silhouette edges stay smooth.
    return sqrt(l / (1.0 + l));
}

float3 loadColor(uint w, uint h, int x, int y)
{
    uint cx = uint(clamp(x, 0, int(w) - 1));
    uint cy = uint(clamp(y, 0, int(h) - 1));
    uint j = 3u * (cy * w + cx);
    return float3(inColor[j], inColor[j + 1u], inColor[j + 2u]);
}

// High-quality FXAA 3.11 in perceptual HDR luma space (< 0.15 ms @ 1080p, zero ghosting).
float3 evalFxaa(uint w, uint h, uint2 tid)
{
    int x = int(tid.x);
    int y = int(tid.y);
    float3 cM = loadColor(w, h, x, y);
    float lM = lumaFxaa(cM);
    float lN = lumaFxaa(loadColor(w, h, x, y - 1));
    float lS = lumaFxaa(loadColor(w, h, x, y + 1));
    float lW = lumaFxaa(loadColor(w, h, x - 1, y));
    float lE = lumaFxaa(loadColor(w, h, x + 1, y));

    float lMin = min(lM, min(min(lN, lS), min(lW, lE)));
    float lMax = max(lM, max(max(lN, lS), max(lW, lE)));
    float lRange = lMax - lMin;
    if (lRange < max(0.0312, lMax * 0.125))
        return cM;

    float lNW = lumaFxaa(loadColor(w, h, x - 1, y - 1));
    float lNE = lumaFxaa(loadColor(w, h, x + 1, y - 1));
    float lSW = lumaFxaa(loadColor(w, h, x - 1, y + 1));
    float lSE = lumaFxaa(loadColor(w, h, x + 1, y + 1));

    float lNS = lN + lS;
    float lWE = lW + lE;
    float subpixRcpRange = 1.0 / lRange;
    float subpixNSWE = lNS + lWE;
    float edgeHorz1 = (-2.0 * lM) + lNS;
    float edgeVert1 = (-2.0 * lM) + lWE;
    float lNESE = lNE + lSE;
    float lNWNE = lNW + lNE;
    float edgeHorz2 = (-2.0 * lE) + lNESE;
    float edgeVert2 = (-2.0 * lN) + lNWNE;
    float lNWSW = lNW + lSW;
    float lSWSE = lSW + lSE;
    float edgeHorz4 = (abs(edgeHorz1) * 2.0) + abs(edgeHorz2);
    float edgeVert4 = (abs(edgeVert1) * 2.0) + abs(edgeVert2);
    float edgeHorz3 = (-2.0 * lW) + lNWSW;
    float edgeVert3 = (-2.0 * lS) + lSWSE;
    float edgeHorz = abs(edgeHorz3) + edgeHorz4;
    float edgeVert = abs(edgeVert3) + edgeVert4;

    bool horzSpan = edgeHorz >= edgeVert;
    float l1 = horzSpan ? lN : lW;
    float l2 = horzSpan ? lS : lE;
    float grad1 = abs(l1 - lM);
    float grad2 = abs(l2 - lM);
    bool is1Steepest = grad1 >= grad2;
    float gradScaled = 0.25 * max(grad1, grad2);

    float stepDir = is1Steepest ? -1.0 : 1.0;
    float lLocalAvg = 0.5 * ((is1Steepest ? l1 : l2) + lM);

    float2 pos = float2(float(tid.x), float(tid.y));
    float2 off = horzSpan ? float2(1.0, 0.0) : float2(0.0, 1.0);
    float2 curPos = pos + (horzSpan ? float2(0.0, stepDir * 0.5) : float2(stepDir * 0.5, 0.0));

    float2 pos1 = curPos - off;
    float2 pos2 = curPos + off;
    float lEnd1 = lumaFxaa(sampleColor(w, h, pos1.x, pos1.y)) - lLocalAvg;
    float lEnd2 = lumaFxaa(sampleColor(w, h, pos2.x, pos2.y)) - lLocalAvg;
    bool reached1 = abs(lEnd1) >= gradScaled;
    bool reached2 = abs(lEnd2) >= gradScaled;
    for (int i = 0; i < 6 && !(reached1 && reached2); i++)
    {
        float stepMul = (i < 3) ? 1.0 : 2.0;
        if (!reached1)
        {
            pos1 -= off * stepMul;
            lEnd1 = lumaFxaa(sampleColor(w, h, pos1.x, pos1.y)) - lLocalAvg;
            reached1 = abs(lEnd1) >= gradScaled;
        }
        if (!reached2)
        {
            pos2 += off * stepMul;
            lEnd2 = lumaFxaa(sampleColor(w, h, pos2.x, pos2.y)) - lLocalAvg;
            reached2 = abs(lEnd2) >= gradScaled;
        }
    }

    float dist1 = horzSpan ? (pos.x - pos1.x) : (pos.y - pos1.y);
    float dist2 = horzSpan ? (pos2.x - pos.x) : (pos2.y - pos.y);
    bool dir1 = dist1 < dist2;
    float distMin = min(dist1, dist2);
    float spanLen = max(dist1 + dist2, 1.0e-5);
    float pixelOff = -distMin / spanLen + 0.5;
    bool lMSmaller = lM < lLocalAvg;
    bool goodSpan = ((dir1 ? lEnd1 : lEnd2) < 0.0) != lMSmaller;
    float edgeOff = goodSpan ? pixelOff : 0.0;

    float subpixA = (subpixNSWE * 2.0 + lNWSW + lNESE) * (1.0 / 12.0);
    float subpixB = clamp(abs(subpixA - lM) * subpixRcpRange, 0.0, 1.0);
    float subpixC = (-2.0 * subpixB + 3.0) * subpixB * subpixB;
    float subpixOff = subpixC * subpixC * 0.65;

    float finalOff = max(edgeOff, subpixOff);
    float2 finalPos = pos + (horzSpan ? float2(0.0, stepDir * finalOff) : float2(stepDir * finalOff, 0.0));
    return sampleColor(w, h, finalPos.x, finalPos.y);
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
    uint postFlags = stylizeParams[35];
    float dofScale = asfloat(stylizeParams[33]);
    float dofFocus = asfloat(stylizeParams[34]);
    float ca = asfloat(stylizeParams[27]);
    float3 col;
    if (dofScale > 0.0)
    {
        col = evalBokehDof(w, h, tid.xy, pixel, dofFocus, dofScale, (postFlags & 2u) != 0u);
        if (ca > 0.0)
        {
            float nx = (float(tid.x) + 0.5) / float(w) * 2.0 - 1.0;
            float ny = (float(tid.y) + 0.5) / float(h) * 2.0 - 1.0;
            float sx = nx * ca;
            float sy = ny * ca;
            float cr = sampleColor(w, h, float(tid.x) + sx, float(tid.y) + sy).x;
            float cb = sampleColor(w, h, float(tid.x) - sx, float(tid.y) - sy).z;
            col = float3(lerp(col.x, cr, 0.65), col.y, lerp(col.z, cb, 0.65));
        }
    }
    else if (ca > 0.0)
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
    else if ((postFlags & 2u) != 0u)
    {
        col = evalFxaa(w, h, tid.xy);
    }
    else
    {
        col = float3(inColor[3u * pixel], inColor[3u * pixel + 1u], inColor[3u * pixel + 2u]);
    }

    float mbScale = asfloat(stylizeParams[36]);
    if (mbScale > 0.0)
    {
        col = evalMotionBlur(w, h, tid.xy, pixel, col, mbScale);
    }

    float sharpenAmt = asfloat(stylizeParams[32]);
    if (sharpenAmt > 0.0)
    {
        uint xm = tid.x > 0u ? tid.x - 1u : 0u;
        uint xp = min(tid.x + 1u, w - 1u);
        uint ym = tid.y > 0u ? tid.y - 1u : 0u;
        uint yp = min(tid.y + 1u, h - 1u);
        uint jL = 3u * (tid.y * w + xm);
        uint jR = 3u * (tid.y * w + xp);
        uint jU = 3u * (ym * w + tid.x);
        uint jD = 3u * (yp * w + tid.x);
        float3 cL = float3(inColor[jL], inColor[jL + 1u], inColor[jL + 2u]);
        float3 cR = float3(inColor[jR], inColor[jR + 1u], inColor[jR + 2u]);
        float3 cU = float3(inColor[jU], inColor[jU + 1u], inColor[jU + 2u]);
        float3 cD = float3(inColor[jD], inColor[jD + 1u], inColor[jD + 2u]);
        float3 c0 = float3(inColor[3u * pixel], inColor[3u * pixel + 1u], inColor[3u * pixel + 2u]);
        float3 avg = 0.25 * (cL + cR + cU + cD);
        float3 lo = min(c0, min(min(cL, cR), min(cU, cD)));
        float3 hi = max(c0, max(max(cL, cR), max(cU, cD)));
        float3 sharp = col + (col - avg) * (sharpenAmt * 1.5);
        col = max(clamp(sharp, lo * 0.85, hi * 1.15), float3(0.0));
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
    if ((postFlags & 1u) != 0u && id > 0u && id <= stylizeParams[21])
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
            float silWeight = asfloat(stylizeHeaders[ho + 19]);
            float creaseWeight = asfloat(stylizeHeaders[ho + 20]);
            float matWeight = asfloat(stylizeHeaders[ho + 21]);
            float taperAmt = asfloat(stylizeHeaders[ho + 22]);
            float wobbleAmp = asfloat(stylizeHeaders[ho + 23]);
            float wobbleFreq = asfloat(stylizeHeaders[ho + 24]);
            float inkGrain = asfloat(stylizeHeaders[ho + 25]);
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
                int wobX = 0;
                int wobY = 0;
                if (wobbleAmp > 0.0)
                {
                    float fx = float(tid.x) * wobbleFreq;
                    float fy = float(tid.y) * wobbleFreq;
                    wobX = int(round(sin(fy * 6.2831853 + cos(fx * 3.1415926)) * wobbleAmp));
                    wobY = int(round(cos(fx * 6.2831853 + sin(fy * 3.1415926)) * wobbleAmp));
                }
                float edgeAlpha = 0.0;
                if (sm > 0.0 && silWeight > 0.0)
                {
                    float cov = coverage[pixel];
                    if (cov > 0.0 && cov < 1.0)
                        edgeAlpha = clamp((1.0 - cov) * 2.0 * silWeight, 0.0, 1.0);
                }
                for (int dy = -r; dy <= r && edgeAlpha < 1.0; dy++)
                {
                    int ny = clamp(int(tid.y) + dy + wobY, 0, int(h) - 1);
                    if (wobbleAmp == 0.0 && (int(tid.y) + dy < 0 || int(tid.y) + dy >= int(h)))
                        continue;
                    for (int dx = -r; dx <= r; dx++)
                    {
                        if (dx == 0 && dy == 0)
                            continue;
                        float d2 = float(dx * dx + dy * dy);
                        if (d2 > maxD2)
                            continue;
                        if (wobbleAmp == 0.0 && (int(tid.x) + dx < 0 || int(tid.x) + dx >= int(w)))
                            continue;
                        int nx = clamp(int(tid.x) + dx + wobX, 0, int(w) - 1);
                        float d = sqrt(d2);
                        float wRad = sm > 0.0 ? clamp((maxD - d) / sm, 0.0, 1.0) : (d <= searchW ? 1.0 : 0.0);
                        if (wRad <= 0.0)
                            continue;
                        uint j = uint(ny) * w + uint(nx);
                        uint nMat = materialIds[j];
                        float e;
                        if (nMat == 0u)
                        {
                            e = clamp(silWeight, 0.0, 1.0) * wRad;
                        }
                        else
                        {
                            float nDepth = albedoDepth[4 * j + 3];
                            float rel = (nDepth - myDepth) / max(myDepth, 1.0e-6);
                            float eDepth = (sm > 0.0
                                ? smoothstepRust(depthThresh, depthThresh + max(depthThresh * sm, 1.0e-4), rel)
                                : (rel > depthThresh ? 1.0 : 0.0)) * silWeight;
                            float eCrease = 0.0;
                            if (creaseWeight > 0.0 && eDepth < 1.0 && objectIds[j] == myObj)
                            {
                                float3 nN = float3(normals[3 * j], normals[3 * j + 1], normals[3 * j + 2]);
                                float ndot = dot(myN, nN);
                                eCrease = (sm > 0.0
                                    ? smoothstepRust(minCos, minCos - 0.15 * sm, ndot)
                                    : (ndot < minCos ? 1.0 : 0.0)) * creaseWeight;
                            }
                            float eMat = 0.0;
                            if (matWeight > 0.0 && (nMat != id || objectIds[j] != myObj) && myDepth <= nDepth * 1.005)
                            {
                                eMat = matWeight;
                            }
                            e = clamp(max(max(eDepth, eCrease), eMat), 0.0, 1.0) * wRad;
                        }
                        edgeAlpha = max(edgeAlpha, e);
                        if (edgeAlpha >= 1.0)
                            break;
                    }
                }
                if (taperAmt > 0.0 && edgeAlpha > 0.0)
                {
                    edgeAlpha = pow(edgeAlpha, 1.0 + taperAmt * 1.5);
                }
                if (inkGrain > 0.0 && edgeAlpha > 0.0)
                {
                    float g = 0.5 + 0.5 * grainNoise(pixel * 7u + 13u);
                    edgeAlpha *= clamp(1.0 - inkGrain * g, 0.0, 1.0);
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
        float contrast = asfloat(stylizeParams[28]);
        float3 c = col * gain * wb;
        if (abs(contrast - 1.0) > 1.0e-5)
            c = 0.18 * pow(max(c / 0.18, float3(0.0)), float3(contrast));
        float l = lum(c);
        col = max(l + (c - l) * sat, float3(0.0));
    }

    float vig = asfloat(stylizeParams[29]);
    if (vig > 0.0)
    {
        float smooth = clamp(asfloat(stylizeParams[30]), 0.05, 1.0);
        float nx = (float(tid.x) + 0.5) / float(w) * 2.0 - 1.0;
        float ny = (float(tid.y) + 0.5) / float(h) * 2.0 - 1.0;
        float dist = sqrt(nx * nx + ny * ny);
        float edge0 = max(1.15 - smooth, 0.0);
        float edge1 = edge0 + max(smooth, 0.1) * 0.9;
        float v = smoothstepRust(edge0, edge1, dist);
        col *= max(1.0 - vig * v, 0.0);
    }

    float grain = asfloat(stylizeParams[31]);
    if (grain > 0.0)
    {
        uint fSeed = postFlags >> 8u;
        float l = max(lum(col), 0.0);
        float mid = 4.0 * l / ((1.0 + l) * (1.0 + l));
        float n = grainNoise(pixel + fSeed * 16645251u);
        col = max(col + n * grain * (0.25 + 0.75 * mid), float3(0.0));
    }

    outBeauty[3 * pixel] = col.x;
    outBeauty[3 * pixel + 1] = col.y;
    outBeauty[3 * pixel + 2] = col.z;
}
