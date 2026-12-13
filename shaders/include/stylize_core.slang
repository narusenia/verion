// Shared Stylization layer evaluator (REQ-STY-007) used by both `shaders/stylize.slang` (Verion PT
// and Aerion direct) and `shaders/aerion/upsample_stylize.slang` (Aerion fused bilateral upsample +
// stylize). Expects caller to declare:
//   stylizeParams, stylizeHeaders, stylizeLayers, stylizeData, stylizeTexInfo, stylizeTexels,
//   ambientSums, instances, normals, albedoDepth, objectIds, uvSdf, tangents.

static const float STY_PI = 3.14159265358979323846;
static const uint LIGHTING_STRIDE = 65u;
static const uint SLOT_WORDS = 12u;
static const uint LIGHT_SLOTS = 4u;
static const uint HEADER_WORDS = 28u;
static const uint LAYER_WORDS = 16u;

static const uint LAYER_TOON_RAMP = 0u;
static const uint LAYER_SHADOW_PALETTE = 1u;
static const uint LAYER_RIM_LIGHT = 2u;
static const uint LAYER_MATCAP = 3u;
static const uint LAYER_STYLIZED_SPECULAR = 4u;
static const uint LAYER_FACE_SHADOW = 5u;
static const uint LAYER_HAIR_HIGHLIGHT = 6u;
static const uint LAYER_HATCH = 7u;
static const uint LAYER_PAINTERLY = 8u;

static const uint SHAPE_BAND = 0u;
static const uint SHAPE_ELLIPSE = 1u;
static const uint SHAPE_IMAGE = 2u;

static const uint FLAG_SLOTS = 1u;
static const uint FLAG_VIEW = 2u;
static const uint FLAG_SPEC_SPLIT = 4u;
static const uint FLAG_NORMALS = 8u;
static const uint FLAG_ALBEDO = 16u;
static const uint FLAG_ACTIVE = 32u;

float styLum(float3 c) { return dot(c, float3(0.2126, 0.7152, 0.0722)); }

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
    float3 col = float3(stylizeData[palOff], stylizeData[palOff + 1u], stylizeData[palOff + 2u]);
    for (uint i = 0u; i < count; i++)
    {
        float t = stylizeData[dataOff + i];
        uint po = palOff + (i + 1u) * 3u;
        float3 nextCol = float3(stylizeData[po], stylizeData[po + 1u], stylizeData[po + 2u]);
        float w = feather > 0.0 ? smoothstepRust(t - 0.5 * feather, t + 0.5 * feather, r) : (r >= t ? 1.0 : 0.0);
        col = col + (nextCol - col) * w;
    }
    return col;
}

float3 bilinearTex(uint texSlot, float u, float v)
{
    uint ti = (texSlot - 1u) * 3u;
    uint off = stylizeTexInfo[ti];
    uint w = stylizeTexInfo[ti + 1u];
    uint h = stylizeTexInfo[ti + 2u];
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
    float3 c00 = float3(stylizeTexels[o00], stylizeTexels[o00 + 1u], stylizeTexels[o00 + 2u]);
    float3 c10 = float3(stylizeTexels[o10], stylizeTexels[o10 + 1u], stylizeTexels[o10 + 2u]);
    float3 c01 = float3(stylizeTexels[o01], stylizeTexels[o01 + 1u], stylizeTexels[o01 + 2u]);
    float3 c11 = float3(stylizeTexels[o11], stylizeTexels[o11 + 1u], stylizeTexels[o11 + 2u]);
    return lerp(lerp(c00, c10, fx), lerp(c01, c11, fx), fy);
}

struct StySlots
{
    float3 u[LIGHT_SLOTS];
    float resp[LIGHT_SLOTS];
    float3 s[LIGHT_SLOTS];
    float3 dir[LIGHT_SLOTS];
    float lit[LIGHT_SLOTS];
};

float3 evalStylizePixel(
    uint2 tid,
    uint w,
    uint h,
    uint pixel,
    uint matId,
    uint layerFlags,
    uint slotMask,
    float3 directDiffuse,
    float3 indirectDiffuse,
    float3 physSpecular,
    float3 transmission,
    float3 emission,
    StySlots sl)
{
    uint ho = (matId - 1u) * HEADER_WORDS;
    float hDiffuse = asfloat(stylizeHeaders[ho + 0u]);
    float hSpec = asfloat(stylizeHeaders[ho + 1u]);
    float hGi = asfloat(stylizeHeaders[ho + 2u]);
    float hShadow = asfloat(stylizeHeaders[ho + 3u]);
    float hRefl = asfloat(stylizeHeaders[ho + 5u]);
    uint layerOff = stylizeHeaders[ho + 6u];
    uint layerCount = stylizeHeaders[ho + 7u];

    float3 n = (layerFlags & FLAG_NORMALS) != 0u
        ? float3(normals[3u * pixel], normals[3u * pixel + 1u], normals[3u * pixel + 2u])
        : float3(0.0);
    float3 albedo = (layerFlags & FLAG_ALBEDO) != 0u
        ? float3(albedoDepth[4u * pixel], albedoDepth[4u * pixel + 1u], albedoDepth[4u * pixel + 2u])
        : float3(0.0);

    float3 view = float3(0.0);
    float3 camRight = float3(1.0, 0.0, 0.0);
    float2 normalView = float2(0.0);
    if ((layerFlags & FLAG_VIEW) != 0u)
    {
        float tFov = asfloat(stylizeParams[4u]);
        float aspect = float(w) / float(h);
        float3 dv = float3(
            (2.0 * (float(tid.x) + 0.5) / float(w) - 1.0 + asfloat(stylizeParams[5u])) * aspect * tFov,
            (1.0 - 2.0 * (float(tid.y) + 0.5) / float(h) + asfloat(stylizeParams[6u])) * tFov,
            -1.0
        );
        float invLen = rsqrt(dot(dv, dv));
        float3 r0 = float3(asfloat(stylizeParams[7u]), asfloat(stylizeParams[8u]), asfloat(stylizeParams[9u]));
        float3 r1 = float3(asfloat(stylizeParams[10u]), asfloat(stylizeParams[11u]), asfloat(stylizeParams[12u]));
        float3 r2 = float3(asfloat(stylizeParams[13u]), asfloat(stylizeParams[14u]), asfloat(stylizeParams[15u]));
        view = -float3(dot(r0, dv), dot(r1, dv), dot(r2, dv)) * invLen;
        camRight = float3(r0.x, r1.x, r2.x);
        float3 camUp = float3(r0.y, r1.y, r2.y);
        normalView = float2(dot(n, camRight), dot(n, camUp));
    }

    float3 ambient = float3(0.0);
    if (hGi > 0.0)
    {
        uint matCount = stylizeParams[21u];
        float3 sumInd = float3(0.0);
        float3 sumAlb = float3(0.0);
        for (uint b = 0u; b < 8u; b++)
        {
            uint ab = ((b * matCount) + (matId - 1u)) * 6u;
            sumInd += float3(asfloat(ambientSums[ab + 0u]), asfloat(ambientSums[ab + 1u]), asfloat(ambientSums[ab + 2u]));
            sumAlb += float3(asfloat(ambientSums[ab + 3u]), asfloat(ambientSums[ab + 4u]), asfloat(ambientSums[ab + 5u]));
        }
        ambient = float3(
            sumAlb.x > 1.0e-6 ? sumInd.x / sumAlb.x : 0.0,
            sumAlb.y > 1.0e-6 ? sumInd.y / sumAlb.y : 0.0,
            sumAlb.z > 1.0e-6 ? sumInd.z / sumAlb.z : 0.0
        );
    }

    float3 diffuse = directDiffuse;
    float3 indirect = lerp(indirectDiffuse, albedo * ambient, hGi);
    float3 specular = physSpecular;
    float3 reflections = float3(0.0);
    if ((layerFlags & FLAG_SPEC_SPLIT) != 0u)
    {
        specular = float3(0.0);
        for (uint s = 0u; s < LIGHT_SLOTS; s++)
        {
            if ((slotMask & (1u << s)) == 0u)
                continue;
            specular += sl.s[s] * (max(dot(n, sl.dir[s]), 0.0) * sl.lit[s]);
        }
        specular = clamp(specular, float3(0.0), max(physSpecular, float3(0.0)));
        reflections = physSpecular - specular;
    }
    float reflectionKept = 1.0 - hRefl;
    float3 added = float3(0.0);

    for (uint li = 0u; li < layerCount; li++)
    {
        uint lo2 = (layerOff + li) * LAYER_WORDS;
        uint kind = stylizeLayers[lo2];
        if (kind == LAYER_TOON_RAMP)
        {
            float feather = asfloat(stylizeLayers[lo2 + 1u]);
            float wrap = asfloat(stylizeLayers[lo2 + 2u]);
            uint count = stylizeLayers[lo2 + 3u];
            uint dataOff = stylizeLayers[lo2 + 4u];
            float3 toon = float3(0.0);
            for (uint s = 0u; s < LIGHT_SLOTS; s++)
            {
                if ((slotMask & (1u << s)) == 0u)
                    continue;
                toon += sl.u[s] * rampColor(feather, wrap, count, dataOff, sl.resp[s]);
            }
            diffuse = lerp(diffuse, toon, hDiffuse);
        }
        else if (kind == LAYER_SHADOW_PALETTE)
        {
            float3 potential = float3(0.0);
            for (uint s = 0u; s < LIGHT_SLOTS; s++)
            {
                if ((slotMask & (1u << s)) != 0u)
                    potential += sl.u[s];
            }
            float full = styLum(potential);
            float wSh = (full > 1.0e-6 ? clamp(1.0 - styLum(diffuse) / full, 0.0, 1.0) : 0.0) * hShadow;
            float3 gd = gradeColor(diffuse, asfloat(stylizeLayers[lo2 + 1u]), asfloat(stylizeLayers[lo2 + 2u]), asfloat(stylizeLayers[lo2 + 3u]));
            float3 gi = gradeColor(indirect, asfloat(stylizeLayers[lo2 + 4u]), asfloat(stylizeLayers[lo2 + 5u]), asfloat(stylizeLayers[lo2 + 6u]));
            diffuse = lerp(diffuse, gd, wSh);
            indirect = lerp(indirect, gi, wSh);
        }
        else if (kind == LAYER_RIM_LIGHT)
        {
            float3 rimCol = float3(asfloat(stylizeLayers[lo2 + 1u]), asfloat(stylizeLayers[lo2 + 2u]), asfloat(stylizeLayers[lo2 + 3u]));
            float rimWidth = asfloat(stylizeLayers[lo2 + 4u]);
            float rimFeather = asfloat(stylizeLayers[lo2 + 5u]);
            float followLight = asfloat(stylizeLayers[lo2 + 6u]);
            float rimStrength = asfloat(stylizeLayers[lo2 + 7u]);
            if (rimStrength > 0.0 && dot(n, n) >= 0.5)
            {
                float x = 1.0 - max(dot(n, view), 0.0);
                float edge = 1.0 - rimWidth;
                float band = rimFeather > 0.0 ? smoothstepRust(edge - 0.5 * rimFeather, edge + 0.5 * rimFeather, x) : (x >= edge ? 1.0 : 0.0);
                float totalW = 0.0;
                for (uint s = 0u; s < LIGHT_SLOTS; s++)
                {
                    if ((slotMask & (1u << s)) != 0u)
                        totalW += styLum(sl.u[s]) + styLum(sl.s[s]);
                }
                if (totalW > 0.0)
                {
                    float lit = 0.0;
                    for (uint s = 0u; s < LIGHT_SLOTS; s++)
                    {
                        if ((slotMask & (1u << s)) == 0u)
                            continue;
                        float ws = styLum(sl.u[s]) + styLum(sl.s[s]);
                        float face = clamp(dot(n, sl.dir[s]), 0.0, 1.0);
                        float follow = 1.0 + (face - 1.0) * followLight;
                        lit += (ws / totalW) * follow * sl.lit[s];
                    }
                    added += rimCol * (rimStrength * band * lit);
                }
            }
        }
        else if (kind == LAYER_MATCAP)
        {
            uint texSlot = stylizeLayers[lo2 + 1u];
            if (texSlot > 0u)
            {
                float mcStrength = asfloat(stylizeLayers[lo2 + 2u]);
                float mcAlbedo = asfloat(stylizeLayers[lo2 + 3u]);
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
            uint shape = stylizeLayers[lo2 + 1u];
            uint param0 = stylizeLayers[lo2 + 2u];
            float angle = asfloat(stylizeLayers[lo2 + 3u]);
            float spSize = asfloat(stylizeLayers[lo2 + 4u]);
            float spFeather = asfloat(stylizeLayers[lo2 + 5u]);
            float3 spCol = float3(asfloat(stylizeLayers[lo2 + 6u]), asfloat(stylizeLayers[lo2 + 7u]), asfloat(stylizeLayers[lo2 + 8u]));
            float spStrength = asfloat(stylizeLayers[lo2 + 9u]);
            uint hasRamp = stylizeLayers[lo2 + 10u];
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
                for (uint s = 0u; s < LIGHT_SLOTS; s++)
                {
                    if ((slotMask & (1u << s)) == 0u)
                        continue;
                    float3 hv = sl.dir[s] + view;
                    float len2 = dot(hv, hv);
                    if (styLum(sl.s[s]) < 1.0e-6 || len2 < 1.0e-8)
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
                        sumSp += bilinearTex(param0, u, v) * sl.lit[s];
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
                        band = rampColor(asfloat(stylizeLayers[lo2 + 11u]), asfloat(stylizeLayers[lo2 + 12u]), stylizeLayers[lo2 + 13u], stylizeLayers[lo2 + 14u], resp);
                    }
                    else if (spFeather > 0.0)
                    {
                        band = float3(1.0 - smoothstepRust(spSize - 0.5 * spFeather, spSize + 0.5 * spFeather, xVal));
                    }
                    else
                    {
                        band = float3(xVal <= spSize ? 1.0 : 0.0);
                    }
                    sumSp += band * sl.lit[s];
                }
                st = spCol * spStrength * sumSp;
            }
            specular = lerp(specular, st, hSpec);
        }
        else if (kind == LAYER_FACE_SHADOW)
        {
            uint texSlot = stylizeLayers[lo2 + 1u];
            float3 fwdLoc = float3(asfloat(stylizeLayers[lo2 + 2u]), asfloat(stylizeLayers[lo2 + 3u]), asfloat(stylizeLayers[lo2 + 4u]));
            float3 rgtLoc = float3(asfloat(stylizeLayers[lo2 + 5u]), asfloat(stylizeLayers[lo2 + 6u]), asfloat(stylizeLayers[lo2 + 7u]));
            float3 shCol = float3(asfloat(stylizeLayers[lo2 + 8u]), asfloat(stylizeLayers[lo2 + 9u]), asfloat(stylizeLayers[lo2 + 10u]));
            float fsFeather = asfloat(stylizeLayers[lo2 + 11u]);
            float fsOffset = asfloat(stylizeLayers[lo2 + 12u]);
            float fsStrength = asfloat(stylizeLayers[lo2 + 13u]);
            bool fsFlip = stylizeLayers[lo2 + 14u] != 0u;
            float2 hitUv = float2(uvSdf[3u * pixel], uvSdf[3u * pixel + 1u]);
            float hitFaceSdf = uvSdf[3u * pixel + 2u];
            bool hasInput = (texSlot > 0u) || (hitFaceSdf >= 0.0);
            if (fsStrength > 0.0 && dot(n, n) >= 0.5 && hasInput)
            {
                uint objId = objectIds[pixel];
                float3 wf0 = fwdLoc;
                float3 wr0 = rgtLoc;
                if (objId > 0u)
                {
                    uint ib = (objId - 1u) * 16u + 4u;
                    float3 m0 = float3(asfloat(instances[ib]), asfloat(instances[ib + 1u]), asfloat(instances[ib + 2u]));
                    float3 m1 = float3(asfloat(instances[ib + 4u]), asfloat(instances[ib + 5u]), asfloat(instances[ib + 6u]));
                    float3 m2 = float3(asfloat(instances[ib + 8u]), asfloat(instances[ib + 9u]), asfloat(instances[ib + 10u]));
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
                        for (uint s = 0u; s < LIGHT_SLOTS; s++)
                        {
                            if ((slotMask & (1u << s)) == 0u)
                                continue;
                            float3 ld = sl.dir[s];
                            if (dot(ld, ld) < 1.0e-6)
                            {
                                faceDiff += sl.u[s] * sl.resp[s];
                                continue;
                            }
                            float lx = dot(ld, wr);
                            float lz = dot(ld, wf);
                            float hlen2 = lx * lx + lz * lz;
                            float fDot = hlen2 > 1.0e-12 ? clamp(lz * rsqrt(hlen2), -1.0, 1.0) : 0.0;
                            bool rightSide = fsFlip ? (lx < 0.0) : (lx >= 0.0);
                            float thresh = clamp(acos(fDot) / STY_PI + fsOffset, 0.0, 1.0);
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
                            float lit = fLit * sl.lit[s];
                            float3 tint = shCol + (float3(1.0) - shCol) * lit;
                            faceDiff += sl.u[s] * tint;
                        }
                        diffuse = lerp(diffuse, faceDiff, hDiffuse * fsStrength);
                    }
                }
            }
        }
        else if (kind == LAYER_HAIR_HIGHLIGHT)
        {
            uint shiftTex = stylizeLayers[lo2 + 1u];
            float3 hCol = float3(asfloat(stylizeLayers[lo2 + 2u]), asfloat(stylizeLayers[lo2 + 3u]), asfloat(stylizeLayers[lo2 + 4u]));
            float hStr = asfloat(stylizeLayers[lo2 + 5u]);
            float hSize = asfloat(stylizeLayers[lo2 + 6u]);
            float hFeather = asfloat(stylizeLayers[lo2 + 7u]);
            float hShift = asfloat(stylizeLayers[lo2 + 8u]);
            float hShiftScale = asfloat(stylizeLayers[lo2 + 9u]);
            float hAngle = asfloat(stylizeLayers[lo2 + 10u]);
            float3 secCol = float3(asfloat(stylizeLayers[lo2 + 11u]), asfloat(stylizeLayers[lo2 + 12u]), asfloat(stylizeLayers[lo2 + 13u]));
            float secStr = asfloat(stylizeLayers[lo2 + 14u]);
            float secShift = asfloat(stylizeLayers[lo2 + 15u]);
            float3 hairSp = float3(0.0);
            if ((hStr > 0.0 || secStr > 0.0) && dot(n, n) >= 0.5)
            {
                float3 hitTangent = float3(tangents[3u * pixel], tangents[3u * pixel + 1u], tangents[3u * pixel + 2u]);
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
                    float2 hitUv = float2(uvSdf[3u * pixel], uvSdf[3u * pixel + 1u]);
                    float uWrap = hitUv.x - floor(hitUv.x);
                    float vWrap = hitUv.y - floor(hitUv.y);
                    texShift = (bilinearTex(shiftTex, uWrap, vWrap).x - 0.5) * hShiftScale;
                }
                float3 t1v = tDir + n * (hShift + texShift);
                float3 t1 = t1v / max(length(t1v), 1.0e-6);
                float3 t2v = tDir + n * (secShift + texShift);
                float3 t2 = t2v / max(length(t2v), 1.0e-6);

                for (uint s = 0u; s < LIGHT_SLOTS; s++)
                {
                    if ((slotMask & (1u << s)) == 0u)
                        continue;
                    float3 hv = sl.dir[s] + view;
                    float len2 = dot(hv, hv);
                    if (styLum(sl.s[s]) < 1.0e-6 || len2 < 1.0e-8)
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
                        hairSp += hCol * (hStr * b1 * sl.lit[s]);
                    }
                    if (secStr > 0.0)
                    {
                        float td2 = clamp(dot(t2, hn), -1.0, 1.0);
                        float x2 = 1.0 - sqrt(max(1.0 - td2 * td2, 0.0));
                        float b2 = hFeather > 0.0
                            ? (1.0 - smoothstepRust(hSize - 0.5 * hFeather, hSize + 0.5 * hFeather, x2))
                            : (x2 <= hSize ? 1.0 : 0.0);
                        hairSp += secCol * (secStr * b2 * sl.lit[s]);
                    }
                }
            }
            specular = lerp(specular, hairSp, hSpec);
        }
        else if (kind == LAYER_HATCH)
        {
            uint hStyle = stylizeLayers[lo2 + 1u];
            uint hProj = stylizeLayers[lo2 + 2u];
            float3 inkCol = float3(
                asfloat(stylizeLayers[lo2 + 3u]),
                asfloat(stylizeLayers[lo2 + 4u]),
                asfloat(stylizeLayers[lo2 + 5u])
            );
            float hDensity = asfloat(stylizeLayers[lo2 + 6u]);
            float hAngle = asfloat(stylizeLayers[lo2 + 7u]);
            float hThick = asfloat(stylizeLayers[lo2 + 8u]);
            float t0 = asfloat(stylizeLayers[lo2 + 9u]);
            float t1 = asfloat(stylizeLayers[lo2 + 10u]);
            float t2 = asfloat(stylizeLayers[lo2 + 11u]);
            float hStr = asfloat(stylizeLayers[lo2 + 12u]);
            float paperBoost = asfloat(stylizeLayers[lo2 + 13u]);
            if (hStr > 0.0 || paperBoost > 0.0)
            {
                float tone = clamp(sqrt(max(styLum(diffuse + indirect), 0.0)), 0.0, 1.0);
                float2 coord = hProj == 1u
                    ? float2(uvSdf[3u * pixel], uvSdf[3u * pixel + 1u]) * hDensity
                    : float2(float(tid.x), float(tid.y)) * (hDensity * 0.01);
                float rad = radians(hAngle);
                float cs = cos(rad);
                float sn = sin(rad);
                float2 rp = float2(cs * coord.x - sn * coord.y, sn * coord.x + cs * coord.y);
                float ink = 0.0;
                if (hStyle == 1u)
                {
                    // Manga Halftone circular screentone dots.
                    float2 cell = frac(rp) - 0.5;
                    float dist = length(cell);
                    float dark = clamp((t0 - tone) / max(t0 - t2, 0.05), 0.0, 1.0);
                    float dotR = dark * (0.55 * (0.5 + hThick));
                    ink = smoothstepRust(dotR + 0.06, dotR - 0.06, dist);
                }
                else
                {
                    // CrossHatch (0) or ParallelLines (2).
                    float aa = 0.08;
                    float d1 = abs(frac(rp.y) - 0.5) * 2.0;
                    float w1 = hThick * smoothstepRust(t0, max(t0 * 0.45, 0.01), tone);
                    ink = smoothstepRust(w1 + aa, max(w1 - aa, 0.0), d1);
                    if (hStyle == 0u)
                    {
                        float d2 = abs(frac(rp.x) - 0.5) * 2.0;
                        float w2 = hThick * smoothstepRust(t1, max(t1 * 0.45, 0.01), tone);
                        float ink2 = smoothstepRust(w2 + aa, max(w2 - aa, 0.0), d2);
                        float diag = (rp.x + rp.y) * 0.70710678;
                        float d3 = abs(frac(diag) - 0.5) * 2.0;
                        float w3 = hThick * 0.9 * smoothstepRust(t2, 0.0, tone);
                        float ink3 = smoothstepRust(w3 + aa, max(w3 - aa, 0.0), d3);
                        ink = max(ink, max(ink2, ink3));
                    }
                }
                if (paperBoost > 0.0)
                {
                    float lift = paperBoost * smoothstepRust(t0, min(t0 + 0.2, 1.0), tone);
                    diffuse = lerp(diffuse, max(diffuse, float3(0.95)), lift);
                }
                float m = clamp(ink * hStr, 0.0, 1.0);
                diffuse = lerp(diffuse, inkCol, m);
                indirect *= 1.0 - m;
            }
        }
        else if (kind == LAYER_PAINTERLY)
        {
            float bScale = asfloat(stylizeLayers[lo2 + 1u]);
            float bStr = asfloat(stylizeLayers[lo2 + 2u]);
            float wcEdge = asfloat(stylizeLayers[lo2 + 3u]);
            float pGrain = asfloat(stylizeLayers[lo2 + 4u]);
            float pBleed = asfloat(stylizeLayers[lo2 + 5u]);
            float pOp = asfloat(stylizeLayers[lo2 + 6u]);
            if (pOp > 0.0)
            {
                float2 sp = float2(float(tid.x), float(tid.y)) * (bScale * 0.01);
                float2 cell = floor(sp);
                float h1 = frac(sin(dot(cell, float2(127.1, 311.7))) * 43758.5453);
                float h2 = frac(sin(dot(cell + float2(19.3, 7.1), float2(269.5, 183.3))) * 43758.5453);
                float2 localP = frac(sp) - 0.5;
                float stroke = sin((localP.x * cos(h1 * 6.28318) + localP.y * sin(h1 * 6.28318)) * 6.28318);
                float dab = 1.0 + (h1 - 0.5) * 0.28 * bStr + stroke * 0.10 * bStr;

                float3 lit = diffuse + indirect;
                float l = max(styLum(lit), 1.0e-5);
                float q = (floor(l * 5.0 + 0.5 * h1) + 0.5) / 5.0;
                float lMod = lerp(l, q, bStr * 0.45) * dab;
                float3 painted = lit * (lMod / l);

                float3 warmCool = float3(1.0 + (h2 - 0.5) * 0.18 * pBleed, 1.0, 1.0 - (h2 - 0.5) * 0.18 * pBleed);
                painted *= warmCool;

                float ndv = abs(dot(n, view));
                float rimPool = pow(clamp(1.0 - ndv, 0.0, 1.0), 2.2) + max(0.0, length(localP) - 0.35) * 0.9;
                painted *= 1.0 - clamp(rimPool * wcEdge * 0.45, 0.0, 0.55);

                float tooth = frac(sin(dot(float2(float(tid.x), float(tid.y)), float2(12.9898, 78.233))) * 43758.5453);
                painted *= 1.0 + (tooth - 0.5) * 0.22 * pGrain;

                diffuse = lerp(diffuse, painted * 0.85, pOp);
                indirect = lerp(indirect, painted * 0.15, pOp);
            }
        }
    }

    return diffuse + indirect + specular + reflections * reflectionKept + transmission + emission + added;
}
