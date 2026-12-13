// Aerion volume composite: ray-marches the scene's participating media (include/volume.slang, the
// layout Verion path traces) per native pixel up to the G-buffer depth and blends them over the color
// that feeds post-processing. Approximations against the path tracer: single scattering of the delta
// lights with shadows from the volumes only (meshes do not shadow the medium), the sky as an unshadowed
// isotropic ambient term instead of multiple scattering, no IES profiles, no emissive triangles or
// environment map lighting the medium, volumes neither shadow nor light surfaces, and a fixed number
// of steps with a per-pixel static jitter (stable under the temporal filters it runs after).

// Params (25 words): 0 width, 1 height, 2 tan(fov/2), 3 / 4 lens shift x / y, 5..16 camera-to-world
// 3x4 (floats), 17 light count, 18 volume header offset in `lights`, 19 volume count, 20..22 sky rgb,
// 23 view steps, 24 shadow steps.
StructuredBuffer<uint> params;
StructuredBuffer<uint> lights;
StructuredBuffer<float> albedoDepth; // 4 per pixel; w is the view-space depth, 0 where nothing was hit
RWStructuredBuffer<float> color;     // rgb per pixel, composited in place

static const float PI = 3.14159265358979;
#include "../include/volume.slang"

float pf(uint i) { return asfloat(params[i]); }

// The span of the ray over the union of the volume boxes within [0, tMax]; false when it misses them all.
bool volSpan(float3 o, float3 d, float tMax, out float tA, out float tB)
{
    tA = tMax;
    tB = 0.0;
    for (uint i = 0; i < params[19]; i++)
    {
        float t0, t1;
        if (volInterval(params[18] + VOL_WORDS * i, o, d, 0.0, tMax, t0, t1))
        {
            tA = min(tA, t0);
            tB = max(tB, t1);
        }
    }
    return tA < tB;
}

float3 shadowTr(float3 x, float3 wi, float dist)
{
    float tA, tB;
    if (!volSpan(x, wi, dist, tA, tB))
        return float3(1.0);
    uint n = params[24];
    float ds = (tB - tA) / float(n);
    float3 tau = float3(0.0);
    for (uint k = 0; k < n; k++)
    {
        VolPoint v = volAt(params[18], params[19], x + wi * (tA + (float(k) + 0.5) * ds), false);
        tau += (v.sigS + v.sigA) * ds;
    }
    return exp(-tau);
}

[shader("compute")]
[numthreads(8, 8, 1)]
void volume_march(uint3 tid : SV_DispatchThreadID)
{
    uint w = params[0];
    uint h = params[1];
    if (tid.x >= w || tid.y >= h)
        return;
    uint pixel = tid.y * w + tid.x;
    float t = pf(2);
    float aspect = float(w) / float(h);
    float3 cd = normalize(float3((2.0 * (tid.x + 0.5) / w - 1.0 + pf(3)) * aspect * t, (1.0 - 2.0 * (tid.y + 0.5) / h + pf(4)) * t, -1.0));
    float3 org, dir;
    for (uint r = 0; r < 3; r++)
    {
        org[r] = pf(8 + 4 * r);
        dir[r] = pf(5 + 4 * r) * cd.x + pf(6 + 4 * r) * cd.y + pf(7 + 4 * r) * cd.z;
    }
    dir = normalize(dir);
    float depth = albedoDepth[4 * pixel + 3];
    float tEnd = depth > 1.0e-5 ? depth / max(-cd.z, 1.0e-4) : 1.0e30;
    float tA, tB;
    if (!volSpan(org, dir, tEnd, tA, tB))
        return;

    uint n = params[23];
    float dt = (tB - tA) / float(n);
    // Interleaved gradient noise: a fixed per-pixel offset turns banding into fine noise.
    float jitter = frac(52.9829189 * frac(0.06711056 * float(tid.x) + 0.00583715 * float(tid.y)));
    float3 sky = float3(pf(20), pf(21), pf(22));
    float3 tr = float3(1.0);
    float3 radiance = float3(0.0);
    for (uint k = 0; k < n; k++)
    {
        float3 x = org + dir * (tA + (float(k) + jitter) * dt);
        VolPoint v = volAt(params[18], params[19], x, true);
        float3 sigT = v.sigS + v.sigA;
        if (all(sigT <= 0.0) && all(v.emit <= 0.0))
            continue;
        VolPhase ph = volPhaseOf(v);
        float3 src = v.emit + v.sigS * sky * (1.0 + ph.msBoost * 0.25);
        for (uint li = 0; li < params[17]; li++)
        {
            uint o = 16 * li;
            uint kind = lights[o];
            if (kind == 3)
                continue; // the virtual main light only feeds stylization
            float3 col = float3(asfloat(lights[o + 1]), asfloat(lights[o + 2]), asfloat(lights[o + 3])) * asfloat(lights[o + 4]);
            float3 vec = float3(asfloat(lights[o + 5]), asfloat(lights[o + 6]), asfloat(lights[o + 7]));
            float3 wi;
            float dist;
            if (kind == 1)
            {
                wi = -normalize(vec);
                dist = 1.0e30;
            }
            else
            {
                float3 toL = vec - x;
                float d2 = max(dot(toL, toL), 1.0e-8);
                dist = sqrt(d2);
                wi = toL / dist;
                col /= d2;
                if (kind == 2)
                {
                    float3 axis = float3(asfloat(lights[o + 8]), asfloat(lights[o + 9]), asfloat(lights[o + 10]));
                    float att = saturate(dot(axis, -wi) * asfloat(lights[o + 11]) + asfloat(lights[o + 12]));
                    col *= att * att;
                }
            }
            if (any(col > 0.0))
            {
                float c = dot(dir, wi);
                float3 trL = shadowTr(x, wi, dist);
                float3 scatter = dualHgPhase(ph, c) * trL;
                if (ph.msBoost > 0.0)
                {
                    // Wrenninge/Oz 2nd octave approximation for luminous multi-scattered clouds.
                    float3 tr2 = pow(max(trL, float3(0.0)), float3(0.35));
                    scatter += ph.msBoost * 0.45 * hgPhase(ph.g * 0.35, c) * tr2;
                }
                src += v.sigS * scatter * col;
            }
        }
        // Integrates the constant source over the step exactly (Hillaire 2015), so dense steps stay energy conserving.
        float3 stepTr = exp(-sigT * dt);
        float3 gain = select(sigT > 1.0e-6, (float3(1.0) - stepTr) / max(sigT, float3(1.0e-6)), float3(dt));
        radiance += tr * src * gain;
        tr *= stepTr;
        if (max(tr.x, max(tr.y, tr.z)) < 1.0e-3)
        {
            tr = float3(0.0);
            break;
        }
    }
    float3 c = float3(color[3 * pixel], color[3 * pixel + 1], color[3 * pixel + 2]) * tr + radiance;
    color[3 * pixel] = c.x;
    color[3 * pixel + 1] = c.y;
    color[3 * pixel + 2] = c.z;
}
