// Aerion RC ReSTIR-DI Pass 2: 4-Tap Bilateral Spatial Reservoir Reuse (Pairwise MIS) + Final Shading.
// Reads temporal reservoirs from `tempReservoirs`, combines 4 blue-noise disk neighbors with
// Bitterli 2022 Pairwise MIS (strict depth/normal/object bilateral rejection), stores the
// converged reservoir into `curReservoirsOut` for next frame's temporal reuse, and traces
// 1 final Hardware RayQuery visibility ray to accumulate unbiased direct diffuse + specular
// into `texDirectOut`, `texSpecOut`, `beautyOut`, and `lightingOut`.

#include "../include/rc_restir_common.slang"

static const uint LIGHTING_STRIDE = 89u;

RaytracingAccelerationStructure scene;
StructuredBuffer<float> materials;
StructuredBuffer<uint> lights;
StructuredBuffer<float> albedoDepth;
StructuredBuffer<uint> params;   // Aerion 60-word GI/camera params

Texture2D<float4> curGuide;
Texture2D<uint2> curIds;
StructuredBuffer<uint> tempReservoirs;

RWStructuredBuffer<uint> curReservoirsOut;
RWTexture2D<float4> texDirectOut;
RWTexture2D<float4> texSpecOut;
RWStructuredBuffer<float> beautyOut;
RWStructuredBuffer<float> lightingOut;

float pf(uint i) { return asfloat(params[i]); }
uint recvMask(uint inst) { return lights[params[5u] * 20u + RC_ALBEDO_WORDS + 2u * inst]; }

float3 pixelRay(float2 px, uint w, uint h, float t, float aspect, bool isOrtho, out float3 org, out float3 camDir)
{
    float u = (2.0 * px.x / float(w) - 1.0 + pf(17u)) * aspect * t;
    float v = (1.0 - 2.0 * px.y / float(h) + pf(18u)) * t;
    camDir = isOrtho ? float3(0.0, 0.0, -1.0) : normalize(float3(u, v, -1.0));
    float3 localOrg = isOrtho ? float3(u, v, 0.0) : float3(0.0);
    float3 worldDir;
    for (uint r = 0u; r < 3u; r++)
    {
        uint o = 21u + 4u * r;
        worldDir[r] = pf(o) * camDir.x + pf(o + 1u) * camDir.y + pf(o + 2u) * camDir.z;
        org[r] = pf(o) * localOrg.x + pf(o + 1u) * localOrg.y + pf(o + 2u) * localOrg.z + pf(o + 3u);
    }
    return normalize(worldDir);
}

float shadowSimple(float3 org, float3 dir, float maxT)
{
    RayDesc ray;
    ray.Origin = org;
    ray.Direction = dir;
    ray.TMin = 1.0e-4;
    ray.TMax = maxT;
    RayQuery<RAY_FLAG_FORCE_OPAQUE | RAY_FLAG_ACCEPT_FIRST_HIT_AND_END_SEARCH> q;
    q.TraceRayInline(scene, RAY_FLAG_NONE, 0x10u, ray);
    q.Proceed();
    return q.CommittedStatus() == COMMITTED_TRIANGLE_HIT ? 0.0 : 1.0;
}

[shader("compute")]
[numthreads(8, 8, 1)]
void rc_restir_spatial(uint3 tid : SV_DispatchThreadID)
{
    uint w = params[0u];
    uint h = params[1u];
    if (tid.x >= w || tid.y >= h)
        return;

    uint pixel = tid.y * w + tid.x;
    uint lightCount = params[5u];
    RcDiReservoir centerR = rcLoadReservoir(tempReservoirs, pixel);

    uint2 ids = curIds[tid.xy];
    float depth = albedoDepth[4u * pixel + 3u];
    if (ids.x == 0u || depth <= 0.0 || lightCount == 0u)
    {
        rcStoreReservoir(curReservoirsOut, pixel, centerR);
        return;
    }

    float3 n = normalize(curGuide[tid.xy].xyz);
    float3 albedo = float3(albedoDepth[4u * pixel], albedoDepth[4u * pixel + 1u], albedoDepth[4u * pixel + 2u]);
    uint mi = (ids.y - 1u) * 44u;
    float metallic = materials[mi + 6u];
    float rough = materials[mi + 7u];
    float4 curSpecVal = texSpecOut[tid.xy];
    if (curSpecVal.a >= 0.0)
    {
        uint packedRM = uint(round(curSpecVal.a));
        rough = float(packedRM & 63u) * (1.0 / 63.0);
        metallic = float((packedRM >> 6u) & 31u) * (1.0 / 31.0);
    }
    float transmission = materials[mi + 8u];
    float ior = max(materials[mi + 9u], 1.001);
    float coat = materials[mi + 15u];

    float tanHalf = pf(2u);
    float pixelAspect = max(pf(59u), 1.0e-4);
    float aspect = (float(w) / float(h)) * pixelAspect;
    bool isOrtho = (params[58u] & 1u) != 0u;
    float3 rayOrg, camDir;
    float3 rayDir = pixelRay(float2(tid.xy) + 0.5, w, h, tanHalf, aspect, isOrtho, rayOrg, camDir);
    float rayT = depth / max(-camDir.z, 1.0e-4);
    float3 p = rayOrg + rayDir * rayT;
    float3 wo = -rayDir;
    uint mask = recvMask(ids.x - 1u);

    uint frameIdx = params[4u];
    uint seed = pixel * 2246822519u + frameIdx * 3266489917u + 668265263u;

    // 4-tap bilateral spatial reuse with Pairwise MIS (Bitterli 2022).
    static const uint SPATIAL_TAPS = 4u;
    static const float RADIUS_PX = 14.0;
    float2 bn = rcBlueNoise2(tid.xy, frameIdx, 7u);
    float baseAngle = bn.x * (2.0 * RC_PI);

    float wSum = 0.0;
    float canonicalMis = 1.0;
    uint totalM = centerR.M;
    uint selLi = centerR.lightIdx;
    float selPHat = centerR.pHat;
    uint validNeighbors = 0u;

    for (uint k = 0u; k < SPATIAL_TAPS; k++)
    {
        float ang = baseAngle + float(k) * (2.0 * RC_PI / float(SPATIAL_TAPS));
        float rad = RADIUS_PX * sqrt(frac(bn.y + float(k) * 0.25));
        int2 nIp = int2(round(float2(tid.xy) + float2(cos(ang), sin(ang)) * rad));
        if (nIp.x < 0 || nIp.y < 0 || nIp.x >= int(w) || nIp.y >= int(h))
            continue;
        if (nIp.x == int(tid.x) && nIp.y == int(tid.y))
            continue;

        uint2 nIds = curIds.Load(int3(nIp, 0));
        if (nIds.x != ids.x)
            continue;
        float4 nG = curGuide.Load(int3(nIp, 0));
        if (nG.w <= 0.0 || abs(nG.w - depth) > max(0.06 * depth, 0.04) || dot(normalize(nG.xyz), n) < 0.88)
            continue;

        uint nPx = uint(nIp.y) * w + uint(nIp.x);
        RcDiReservoir nr = rcLoadReservoir(tempReservoirs, nPx);
        if (nr.M == 0u)
            continue;

        uint nM = min(nr.M, 20u);
        validNeighbors++;
        totalM += nM;

        float pHatC_of_n = 0.0;
        if (nr.lightIdx < lightCount && nr.W > 0.0)
        {
            float3 cd, cs, wi;
            float dist;
            rcEvalDirectLight(lights, nr.lightIdx, mask, p, n, wo, albedo, metallic, rough, transmission, ior, coat, cd, cs, wi, dist, pHatC_of_n);
        }

        // Pairwise MIS weight for neighbor sample `nr` (using neighbor's stored pHat as q_i).
        float cM = max(float(centerR.M), 1.0);
        float fNM = float(nM);
        float mNeighbor = (pHatC_of_n > 1.0e-7)
            ? (fNM * nr.pHat) / max(fNM * nr.pHat + cM * pHatC_of_n, 1.0e-7)
            : 0.0;
        // Canonical contribution from pairing with neighbor `k`.
        if (centerR.pHat > 1.0e-7)
        {
            float cPair = (cM * centerR.pHat) / max(cM * centerR.pHat + fNM * nr.pHat, 1.0e-7);
            canonicalMis += cPair;
        }

        float wN = mNeighbor * pHatC_of_n * nr.W;
        wSum += wN;
        seed = rcPcg(seed + k * 997u);
        float uS = float(seed >> 8u) * (1.0 / 16777216.0);
        if (wN > 0.0 && uS * wSum < wN)
        {
            selLi = nr.lightIdx;
            selPHat = pHatC_of_n;
        }
    }

    // Add canonical center sample weighted by pairwise MIS sum.
    float wCanon = canonicalMis * centerR.pHat * centerR.W;
    wSum += wCanon;
    seed = rcPcg(seed + 524287u);
    float uC = float(seed >> 8u) * (1.0 / 16777216.0);
    if (wCanon > 0.0 && uC * wSum < wCanon)
    {
        selLi = centerR.lightIdx;
        selPHat = centerR.pHat;
    }

    float normDiv = float(validNeighbors + 1u);
    RcDiReservoir finalR;
    finalR.lightIdx = selLi;
    finalR.pHat = selPHat;
    finalR.M = min(totalM, 20u);
    finalR.W = (selPHat > 1.0e-7 && wSum > 0.0) ? (wSum / (normDiv * selPHat)) : 0.0;

    // Final Hardware RayQuery visibility test & unbiased direct diffuse + specular accumulation!
    float3 addDiff = float3(0.0);
    float3 addSpec = float3(0.0);
    if (finalR.lightIdx < lightCount && finalR.W > 0.0)
    {
        float3 cd, cs, wi;
        float dist, pH;
        rcEvalDirectLight(lights, finalR.lightIdx, mask, p, n, wo, albedo, metallic, rough, transmission, ior, coat, cd, cs, wi, dist, pH);
        if (pH > 1.0e-7)
        {
            float3 shOrg = p + n * max(depth * 1.5e-3, 1.5e-3);
            float tr = shadowSimple(shOrg, wi, dist * (1.0 - 1.0e-3));
            if (tr > 0.0)
            {
                addDiff = cd * (finalR.W * tr);
                addSpec = cs * (finalR.W * tr);
            }
            else
            {
                // Zero occluded reservoir before storing so next frame does not reuse a shadowed light!
                finalR.W = 0.0;
            }
        }
    }

    rcStoreReservoir(curReservoirsOut, pixel, finalR);

    if (any(addDiff > float3(0.0)))
    {
        float4 prevD = texDirectOut[tid.xy];
        texDirectOut[tid.xy] = float4(prevD.rgb + addDiff, prevD.a);
    }
    if (any(addSpec > float3(0.0)))
    {
        texSpecOut[tid.xy] = float4(curSpecVal.rgb + addSpec, curSpecVal.a);
    }

    if (params[47u] == 0u)
    {
        beautyOut[3u * pixel + 0u] += addDiff.x + addSpec.x;
        beautyOut[3u * pixel + 1u] += addDiff.y + addSpec.y;
        beautyOut[3u * pixel + 2u] += addDiff.z + addSpec.z;
        if (params[12u] != 0u)
        {
            uint lo = LIGHTING_STRIDE * pixel;
            lightingOut[lo + 0u] += addDiff.x;
            lightingOut[lo + 1u] += addDiff.y;
            lightingOut[lo + 2u] += addDiff.z;
            lightingOut[lo + 6u] += addSpec.x;
            lightingOut[lo + 7u] += addSpec.y;
            lightingOut[lo + 8u] += addSpec.z;
        }
    }
}
