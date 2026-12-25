// GPU Procedural Shader Node Graph VM (Phase 6 — Cycles / MaterialX-compatible).
// Fixed 8-word (32-byte) instruction encoding stored in `sceneExt` after the volume section.
// Registers: `float4 r[16]`. Compiled out completely when `shaderGraphCompiled == false`.
//
// Instruction layout (`SG_OP_WORDS = 8`):
//   w0: opcode (bits 0..7) | dst (8..15) | srcA (16..23) | srcB (24..31)
//   w1: aux (flags/mode/srcC)
//   w2..w7: up to 6 float32 payload parameters (packed via `asfloat`)

static const uint SG_OP_WORDS = 8u;
static const uint SG_MAX_OPS = 64u;

static const uint SG_TEX_COORD = 1u;
static const uint SG_MAPPING = 2u;
static const uint SG_CONST = 3u;
static const uint SG_NOISE_3D = 4u;
static const uint SG_VORONOI_3D = 5u;
static const uint SG_WAVE = 6u;
static const uint SG_CHECKER = 7u;
static const uint SG_COLOR_RAMP = 8u;
static const uint SG_MIX = 9u;
static const uint SG_MATH = 10u;
static const uint SG_FRESNEL = 11u;
static const uint SG_LIGHT_PATH = 12u;
static const uint SG_BUMP_NOISE = 13u;
static const uint SG_OUTPUT = 14u;

float3 sgHash33(int3 p)
{
    uint3 u = uint3(p) * uint3(374761393u, 668265263u, 2147483647u);
    uint h1 = (u.x ^ u.y ^ u.z) * 1274126177u;
    h1 ^= h1 >> 16u;
    uint h2 = (h1 * 2246822519u) ^ 0x9E3779B9u;
    h2 ^= h2 >> 15u;
    uint h3 = (h2 * 3266489917u) ^ 0x85EBCA6Bu;
    h3 ^= h3 >> 16u;
    return float3(float(h1 & 0x00FFFFFFu), float(h2 & 0x00FFFFFFu), float(h3 & 0x00FFFFFFu)) * (1.0 / 16777216.0);
}

float sgHash31(int3 p)
{
    uint h = uint(p.x) * 374761393u + uint(p.y) * 668265263u + uint(p.z) * 2147483647u;
    h = (h ^ (h >> 13u)) * 1274126177u;
    h ^= h >> 16u;
    return float(h & 0x00FFFFFFu) * (1.0 / 16777216.0);
}

float sgValueNoise3(float3 p)
{
    int3 i = int3(floor(p));
    float3 f = p - float3(i);
    float3 u = f * f * (3.0 - 2.0 * f);

    float n000 = sgHash31(i + int3(0, 0, 0));
    float n100 = sgHash31(i + int3(1, 0, 0));
    float n010 = sgHash31(i + int3(0, 1, 0));
    float n110 = sgHash31(i + int3(1, 1, 0));
    float n001 = sgHash31(i + int3(0, 0, 1));
    float n101 = sgHash31(i + int3(1, 0, 1));
    float n011 = sgHash31(i + int3(0, 1, 1));
    float n111 = sgHash31(i + int3(1, 1, 1));

    float nx00 = lerp(n000, n100, u.x);
    float nx10 = lerp(n010, n110, u.x);
    float nx01 = lerp(n001, n101, u.x);
    float nx11 = lerp(n011, n111, u.x);
    return lerp(lerp(nx00, nx10, u.y), lerp(nx01, nx11, u.y), u.z);
}

float sgFbm3(float3 p, float detail, float roughness)
{
    uint octs = clamp(uint(ceil(max(detail, 1.0))), 1u, 8u);
    float rough = clamp(roughness, 0.1, 0.9);
    float sum = 0.0;
    float amp = 0.5;
    float norm = 0.0;
    for (uint o = 0u; o < octs; o++)
    {
        sum += amp * sgValueNoise3(p);
        norm += amp;
        p = p * 2.03 + float3(17.1, -9.7, 13.3);
        amp *= rough;
    }
    return norm > 0.0 ? (sum / norm) : 0.0;
}

float4 sgVoronoi3(float3 p, float randomness, uint mode)
{
    int3 cell = int3(floor(p));
    float3 fracP = p - float3(cell);
    float rand = clamp(randomness, 0.0, 1.0);

    float d1 = 8.0;
    float3 bestOffset = float3(0.0);
    float3 bestColor = float3(0.0);
    float smoothAcc = 0.0;

    for (int dz = -1; dz <= 1; dz++)
    {
        for (int dy = -1; dy <= 1; dy++)
        {
            for (int dx = -1; dx <= 1; dx++)
            {
                int3 nc = cell + int3(dx, dy, dz);
                float3 rnd = sgHash33(nc);
                float3 off = float3(float(dx), float(dy), float(dz)) + rnd * rand - fracP;
                float d = length(off);
                if (mode == 1u)
                {
                    smoothAcc += exp(-12.0 * d);
                }
                if (d < d1)
                {
                    d1 = d;
                    bestOffset = off;
                    bestColor = rnd;
                }
            }
        }
    }

    float outDist = d1;
    if (mode == 1u)
    {
        outDist = max(-log(max(smoothAcc, 1.0e-7)) / 12.0, 0.0);
    }
    else if (mode == 2u)
    {
        // Exact Voronoi Distance-to-Edge (Inigo Quilez / Cycles Distance-to-Edge).
        float dEdge = 8.0;
        for (int dz = -1; dz <= 1; dz++)
        {
            for (int dy = -1; dy <= 1; dy++)
            {
                for (int dx = -1; dx <= 1; dx++)
                {
                    int3 nc = cell + int3(dx, dy, dz);
                    float3 rnd = sgHash33(nc);
                    float3 off = float3(float(dx), float(dy), float(dz)) + rnd * rand - fracP;
                    float3 diff = off - bestOffset;
                    if (dot(diff, diff) > 1.0e-6)
                    {
                        float d = dot(0.5 * (bestOffset + off), normalize(diff));
                        dEdge = min(dEdge, d);
                    }
                }
            }
        }
        outDist = max(dEdge, 0.0);
    }
    return float4(outDist, bestColor);
}

struct ShaderGraphContext
{
    float3 worldPos;
    float3 objectPos;
    float2 uv0;
    float3 normal;
    float3 incoming; // wo
    uint depth;
    uint cls; // 0 diffuse, 1 glossy, 2 transmission
};

void evalShaderGraph(
    StructuredBuffer<uint> sceneExt,
    uint progBase,
    uint opCount,
    ShaderGraphContext ctx,
    inout float3 albedo,
    inout float rough,
    inout float metallic,
    inout float3 le,
    inout float3 n
)
{
    float4 r[16];
    for (uint k = 0u; k < 16u; k++)
        r[k] = float4(0.0);

    uint nOps = min(opCount, SG_MAX_OPS);
    for (uint pc = 0u; pc < nOps; pc++)
    {
        uint base = progBase + pc * SG_OP_WORDS;
        uint w0 = sceneExt[base + 0u];
        uint op = w0 & 0xFFu;
        uint dst = (w0 >> 8u) & 0xFu;
        uint srcA = (w0 >> 16u) & 0xFu;
        uint srcB = (w0 >> 24u) & 0xFFu;
        uint aux = sceneExt[base + 1u];
        float p0 = asfloat(sceneExt[base + 2u]);
        float p1 = asfloat(sceneExt[base + 3u]);
        float p2 = asfloat(sceneExt[base + 4u]);
        float p3 = asfloat(sceneExt[base + 5u]);
        float p4 = asfloat(sceneExt[base + 6u]);
        float p5 = asfloat(sceneExt[base + 7u]);

        if (op == SG_TEX_COORD)
        {
            if (aux == 0u) r[dst] = float4(ctx.worldPos, 1.0);
            else if (aux == 1u) r[dst] = float4(ctx.objectPos, 1.0);
            else if (aux == 2u) r[dst] = float4(ctx.uv0, 0.0, 1.0);
            else if (aux == 3u) r[dst] = float4(ctx.normal, 0.0);
            else r[dst] = float4(ctx.incoming, 0.0);
        }
        else if (op == SG_MAPPING)
        {
            float3 v = r[srcA].xyz;
            r[dst] = float4(v * float3(p0, p1, p2) + float3(p3, p4, p5), 1.0);
        }
        else if (op == SG_CONST)
        {
            r[dst] = float4(p0, p1, p2, p3);
        }
        else if (op == SG_NOISE_3D)
        {
            float3 p = r[srcA].xyz * p0;
            if (abs(p3) > 1.0e-4)
            {
                float3 warp = float3(
                    sgValueNoise3(p + float3(3.1, 7.4, -2.2)),
                    sgValueNoise3(p + float3(-5.7, 1.9, 6.3)),
                    sgValueNoise3(p + float3(8.2, -4.1, 2.7))
                ) * 2.0 - 1.0;
                p += warp * p3;
            }
            float f = sgFbm3(p, p1, p2);
            float cg = sgFbm3(p + float3(11.3, 5.7, -3.1), p1, p2);
            float cb = sgFbm3(p + float3(-7.9, 13.1, 4.7), p1, p2);
            r[dst] = float4(f, f, cg, cb);
        }
        else if (op == SG_VORONOI_3D)
        {
            float3 p = r[srcA].xyz * p0;
            r[dst] = sgVoronoi3(p, p1, aux);
        }
        else if (op == SG_WAVE)
        {
            float3 p = r[srcA].xyz * p0;
            float coordVal = (aux != 0u) ? length(p) * 6.2831853 : (p.x + p.y + p.z) * 3.14159265;
            if (abs(p1) > 1.0e-4)
                coordVal += p1 * (sgFbm3(p * 1.4, p2, 0.55) * 2.0 - 1.0);
            float w = 0.5 + 0.5 * sin(coordVal);
            r[dst] = float4(w, w, w, 1.0);
        }
        else if (op == SG_CHECKER)
        {
            float3 p = floor(r[srcA].xyz * p0 + float3(1.0e-4));
            int parity = (int(p.x) + int(p.y) + int(p.z)) & 1;
            float3 cA = float3(p1, p2, p3);
            // color_b packed in aux (RGB8) or fallback complementary
            float3 cB = float3(float(aux & 0xFFu), float((aux >> 8u) & 0xFFu), float((aux >> 16u) & 0xFFu)) * (1.0 / 255.0);
            r[dst] = float4(parity == 0 ? cA : cB, float(parity));
        }
        else if (op == SG_COLOR_RAMP)
        {
            float fac = r[srcA].x;
            float pos0 = p0;
            float pos1 = p4;
            float t = saturate((fac - pos0) / max(pos1 - pos0, 1.0e-5));
            if (aux != 0u)
                t = t * t * (3.0 - 2.0 * t);
            float3 c0 = float3(p1, p2, p3);
            // color1 packed as RGB8 in upper bits of `srcB`? No: use `asfloat(sceneExt[base+7])` packed f16/rgb!
            // Actually `p5` stores packed RGB10_10_10 (`uint` bits) for full 10-bit precision!
            uint c1Bits = sceneExt[base + 7u];
            float3 c1 = float3(
                float(c1Bits & 0x3FFu) * (1.0 / 1023.0),
                float((c1Bits >> 10u) & 0x3FFu) * (1.0 / 1023.0),
                float((c1Bits >> 20u) & 0x3FFu) * (1.0 / 1023.0)
            );
            r[dst] = float4(lerp(c0, c1, t), t);
        }
        else if (op == SG_MIX)
        {
            float4 a = r[srcA];
            float4 b = r[srcB & 0xFu];
            uint facReg = aux & 0xFFu;
            uint mode = (aux >> 8u) & 0xFFu;
            float f = (facReg < 16u) ? saturate(r[facReg].x) : saturate(p0);
            if (mode == 1u) r[dst] = lerp(a, a * b, f);
            else if (mode == 2u) r[dst] = a + b * f;
            else if (mode == 3u) r[dst] = lerp(a, float4(1.0) - (float4(1.0) - a) * (float4(1.0) - b), f);
            else r[dst] = lerp(a, b, f);
        }
        else if (op == SG_MATH)
        {
            float4 a = r[srcA];
            float4 b = (srcB < 16u) ? r[srcB] : float4(p0);
            if (aux == 0u) r[dst] = a + b;
            else if (aux == 1u) r[dst] = a - b;
            else if (aux == 2u) r[dst] = a * b;
            else if (aux == 3u) r[dst] = a / max(abs(b), float4(1.0e-5)) * sign(b + float4(1.0e-7));
            else if (aux == 4u) r[dst] = pow(max(a, float4(0.0)), b);
            else if (aux == 5u) r[dst] = sin(a);
            else if (aux == 6u) r[dst] = cos(a);
            else if (aux == 7u) r[dst] = abs(a);
            else if (aux == 8u) r[dst] = saturate(a);
            else if (aux == 9u) r[dst] = float4(1.0) - a;
            else if (aux == 10u) r[dst] = min(a, b);
            else if (aux == 11u) r[dst] = max(a, b);
            else if (aux == 12u) r[dst] = frac(a);
            else r[dst] = float4(a.x);
        }
        else if (op == SG_FRESNEL)
        {
            float eta = max(p0, 1.001);
            float cosI = clamp(dot(n, ctx.incoming), 0.0, 1.0);
            float sin2T = (1.0 - cosI * cosI) / (eta * eta);
            float f = 1.0;
            if (sin2T < 1.0)
            {
                float cosT = sqrt(max(0.0, 1.0 - sin2T));
                float rParl = (eta * cosI - cosT) / max(eta * cosI + cosT, 1.0e-6);
                float rPerp = (cosI - eta * cosT) / max(cosI + eta * cosT, 1.0e-6);
                f = 0.5 * (rParl * rParl + rPerp * rPerp);
            }
            r[dst] = float4(f, f, f, 1.0);
        }
        else if (op == SG_LIGHT_PATH)
        {
            r[dst] = float4(
                ctx.depth == 0u ? 1.0 : 0.0,
                ctx.depth > 0u && ctx.cls == 0u ? 1.0 : 0.0,
                ctx.depth > 0u && ctx.cls == 1u ? 1.0 : 0.0,
                ctx.depth > 0u && ctx.cls == 2u ? 1.0 : 0.0
            );
        }
        else if (op == SG_BUMP_NOISE)
        {
            float3 coord = r[srcA].xyz * p0;
            float eps = 0.015;
            float gx = sgFbm3(coord + float3(eps, 0.0, 0.0), p1, 0.5) - sgFbm3(coord - float3(eps, 0.0, 0.0), p1, 0.5);
            float gy = sgFbm3(coord + float3(0.0, eps, 0.0), p1, 0.5) - sgFbm3(coord - float3(0.0, eps, 0.0), p1, 0.5);
            float gz = sgFbm3(coord + float3(0.0, 0.0, eps), p1, 0.5) - sgFbm3(coord - float3(0.0, 0.0, eps), p1, 0.5);
            float3 grad = float3(gx, gy, gz) / (2.0 * eps);
            // Project 3D noise gradient onto tangent plane of `n` so perturbation is purely geometric.
            float3 surfGrad = grad - n * dot(grad, n);
            n = normalize(n - surfGrad * p2);
        }
        else if (op == SG_OUTPUT)
        {
            float4 v = r[srcA];
            if (aux == 0u) albedo = max(v.xyz, float3(0.0));
            else if (aux == 1u) rough = clamp(v.x, 0.01, 1.0);
            else if (aux == 2u) metallic = clamp(v.x, 0.0, 1.0);
            else if (aux == 3u) le += max(v.xyz, float3(0.0)) * p0;
        }
    }
}
