// Aerion RC ReSTIR-DI Pass 1: Initial Candidate RIS (M=16) + Visibility Reuse + Temporal Reuse.
// Runs only when `restir_di` is active and `lightCount > 8`.
// 1) Evaluates M=16 random dynamic light candidates -> builds initial reservoir.
// 2) Tests initial visibility with 1 Hardware RayQuery shadow ray (zeroes occluded reservoirs so
//    shadowed bright lights never poison temporal/spatial neighbors!).
// 3) Reprojects previous frame's converged reservoir via motion vectors + depth/normal/object gate
//    and combines via unbiased MIS weights (capped at M <= 20 for instant dynamic response).

#include "../include/rc_restir_common.slang"

RaytracingAccelerationStructure scene;
StructuredBuffer<float> materials;
StructuredBuffer<uint> lights;
StructuredBuffer<float> albedoDepth;
StructuredBuffer<uint> params;   // Aerion 60-word GI/camera params
StructuredBuffer<uint> rcParams; // 16-word RC params

Texture2D<float4> curGuide;
Texture2D<uint2> curIds;
Texture2D<float4> prevGuide;
Texture2D<uint2> prevIds;
Texture2D<float4> texSpec;       // packed (rough, metallic) in .a when >= 0
StructuredBuffer<float> curMotion;

StructuredBuffer<uint> prevReservoirs;
RWStructuredBuffer<uint> tempReservoirsOut;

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
void rc_restir_init(uint3 tid : SV_DispatchThreadID)
{
    uint w = params[0u];
    uint h = params[1u];
    if (tid.x >= w || tid.y >= h)
        return;

    uint pixel = tid.y * w + tid.x;
    uint lightCount = params[5u];

    RcDiReservoir emptyR;
    emptyR.lightIdx = RC_RESTIR_INVALID_LIGHT;
    emptyR.W = 0.0;
    emptyR.M = 0u;
    emptyR.pHat = 0.0;

    uint2 ids = curIds[tid.xy];
    float depth = albedoDepth[4u * pixel + 3u];
    if (ids.x == 0u || depth <= 0.0 || lightCount == 0u)
    {
        rcStoreReservoir(tempReservoirsOut, pixel, emptyR);
        return;
    }

    float3 n = normalize(curGuide[tid.xy].xyz);
    float3 albedo = float3(albedoDepth[4u * pixel], albedoDepth[4u * pixel + 1u], albedoDepth[4u * pixel + 2u]);
    uint mi = (ids.y - 1u) * 48u;
    float metallic = materials[mi + 6u];
    float rough = materials[mi + 7u];
    float packedA = texSpec[tid.xy].a;
    if (packedA >= 0.0)
    {
        uint packedRM = uint(round(packedA));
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
    uint seed = pixel * 1664525u + frameIdx * 1013904223u + 374761393u;

    // 1. Initial M=16 RIS candidate selection.
    uint M = min(lightCount, 16u);
    float wSum = 0.0;
    uint selLi = RC_RESTIR_INVALID_LIGHT;
    float selPHat = 0.0;
    float3 selWi = float3(0.0, 1.0, 0.0);
    float selDist = 0.0;

    for (uint cand = 0u; cand < M; cand++)
    {
        seed = rcPcg(seed + cand * 7919u);
        uint li = seed % lightCount;
        float3 cd, cs, wi;
        float dist, pHat;
        rcEvalDirectLight(lights, li, mask, p, n, wo, albedo, metallic, rough, transmission, ior, coat, cd, cs, wi, dist, pHat);
        float wCand = pHat * float(lightCount);
        wSum += wCand;
        seed = rcPcg(seed);
        float u = float(seed >> 8u) * (1.0 / 16777216.0);
        if (wCand > 0.0 && u * wSum < wCand)
        {
            selLi = li;
            selPHat = pHat;
            selWi = wi;
            selDist = dist;
        }
    }

    RcDiReservoir curR = emptyR;
    curR.M = 1u;
    if (selLi != RC_RESTIR_INVALID_LIGHT && selPHat > 1.0e-7 && wSum > 0.0)
    {
        // 2. Visibility reuse: reject shadowed candidates BEFORE temporal/spatial propagation!
        float3 shOrg = p + n * max(depth * 1.5e-3, 1.5e-3);
        float tr = shadowSimple(shOrg, selWi, selDist * (1.0 - 1.0e-3));
        if (tr > 0.0)
        {
            curR.lightIdx = selLi;
            curR.pHat = selPHat;
            curR.W = wSum / (float(M) * selPHat);
        }
    }

    // 3. Temporal Reservoir Reuse via screen-space motion reprojection.
    uint rcFlags = rcParams[8u];
    bool hasPrev = (rcFlags & 16u) != 0u;
    bool clearCache = (rcFlags & 32u) != 0u;
    if (hasPrev && !clearCache)
    {
        float2 mv = float2(curMotion[2u * pixel], curMotion[2u * pixel + 1u]);
        int2 prevIp = int2(round(float2(tid.xy) + mv));
        if (prevIp.x >= 0 && prevIp.y >= 0 && prevIp.x < int(w) && prevIp.y < int(h))
        {
            uint2 pIds = prevIds.Load(int3(prevIp, 0));
            float4 pG = prevGuide.Load(int3(prevIp, 0));
            if (pIds.x == ids.x && pG.w > 0.0
                && abs(pG.w - depth) < max(0.08 * depth, 0.05)
                && dot(normalize(pG.xyz), n) > 0.85)
            {
                uint prevPx = uint(prevIp.y) * w + uint(prevIp.x);
                RcDiReservoir prevR = rcLoadReservoir(prevReservoirs, prevPx);
                if (prevR.M > 0u)
                {
                    uint clampedPrevM = min(prevR.M, 20u);
                    float prevPHatCur = 0.0;
                    if (prevR.lightIdx < lightCount)
                    {
                        float3 cd, cs, wi;
                        float dist;
                        rcEvalDirectLight(lights, prevR.lightIdx, mask, p, n, wo, albedo, metallic, rough, transmission, ior, coat, cd, cs, wi, dist, prevPHatCur);
                    }
                    float wCur = curR.pHat * curR.W * float(curR.M);
                    float wPrev = prevPHatCur * prevR.W * float(clampedPrevM);
                    float combW = wCur + wPrev;
                    uint combM = curR.M + clampedPrevM;

                    seed = rcPcg(seed + 131071u);
                    float uT = float(seed >> 8u) * (1.0 / 16777216.0);
                    if (wPrev > 0.0 && uT * combW < wPrev)
                    {
                        curR.lightIdx = prevR.lightIdx;
                        curR.pHat = prevPHatCur;
                    }
                    curR.M = combM;
                    curR.W = (curR.pHat > 1.0e-7 && combM > 0u) ? (combW / (float(combM) * curR.pHat)) : 0.0;
                }
            }
        }
    }

    rcStoreReservoir(tempReservoirsOut, pixel, curR);
}
