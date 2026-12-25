// Verion RT (M9, ADR-0031): Stage 1 — Light Subpath Tracing & t=1 Light Tracing Camera Splatting.
// Traces `vcmParams[0]` light subpaths from all scene lights (Point, Spot, Directional, Area
// Emitters, HDRI, Uniform Sky), records every connectable vertex into `vcmLightVerts` (with its
// exact Georgiev-Hachisuka `(dVCM, dVC, dVM)` MIS state), and splats t=1 connections directly
// onto the camera sensor (`vcmLightImage`) with exact VCM MIS weights.

#include "include/vcm_core.slang"

[shader("compute")]
[numthreads(64, 1, 1)]
void vcm_light_trace(uint3 tid : SV_DispatchThreadID)
{
    uint pathId = tid.x;
    uint lightPathCount = vcmParams[0];
    if (pathId >= lightPathCount)
        return;

    uint maxLightVerts = vcmParams[1];
    uint iteration = vcmParams[2];
    uint maxDepth = params[7]; // maximum path segments L = s + t - 1 <= maxDepth
    float misVmWeight = vpf(11);
    float misVcWeight = vpf(12);
    float invCellSize = vpf(18);
    float invNLight = vpf(23);
    float misVmCaustic = vpf(25);
    float misVcCaustic = vpf(26);
    bool vcOn = vcmVcEnabled();
    bool vmOn = vcmVmEnabled();
    bool ltOn = vcmLtEnabled();

    Rng rng;
    rng.state = pcg(pathId ^ pcg((iteration + 1u) * 0x9E3779B9u + 0xA5A5A5A5u + params[43] * 0x68E31DA4u));

    // Initialize path range to empty.
    vcmLightPaths[2u * pathId] = 0u;
    vcmLightPaths[2u * pathId + 1u] = 0u;

    if (maxDepth < 2u)
        return;

    VcmLightEmission em = vcmSampleLightEmission(rng);
    if (!em.valid)
        return;

    float3 org = em.org;
    float3 dir = em.dir;
    float3 thr = em.thr;
    VcmMisState mis = em.mis;
    bool isFinite = em.isFinite;
    uint lightLinkMask = em.lightLinkMask;
    uint guideKey = em.guideKey;

    float pathLen = 0.0;
    float lambdaDisp = -1.0;
    bool hasSpecularAncestor = false;
    uint storedStart = 0u;
    uint storedCount = 0u;

    // Reserve a contiguous slice of vertices in a small local array, then allocate once at the end
    // so vcmLightPaths[pathId] always refers to one contiguous block in vcmLightVerts!
    // (Max stored connectable vertices per light path capped at 12; typical depth is 2..7.)
    static const uint MAX_LOCAL_VERTS = 12u;
    VcmLightVertex localVerts[MAX_LOCAL_VERTS];

    // bounce = 0 corresponds to vertex y_1 (s = 2 light vertices: y_0 on light, y_1 first hit).
    // Maximum bounce where y_s can still connect to camera (t=1 -> segments = s <= maxDepth)
    // is bounce <= maxDepth - 2 (s <= maxDepth).
    uint maxBounces = min(maxDepth - 1u, 31u);
    for (uint bounce = 0u; bounce < maxBounces; bounce++)
    {
        uint s = bounce + 2u; // number of light vertices up to this hit (y_0 .. y_{s-1})
        Hit hq = traceClosest(org, dir);
        if (!hq.hit)
            break;

        // Alpha cutout pass-through matching pt_core.slang.
        if (params[81] != 0u)
        {
            float opacity = opacityAt(hq.inst, hq.prim, hq.bary);
            if (opacity < 1.0 && rng.next() >= opacity)
            {
                org = org + dir * (hq.t + 1.0e-4);
                pathLen += hq.t;
                continue;
            }
        }

        // Light linking on first hit from light source.
        if (bounce == 0u && (lightLinkMask & recvMask(hq.inst)) == 0u)
            break;

        pathLen += hq.t;

        // Lock continuous dispersion wavelength on first dispersive glass hit (Phase 1-2 fallback;
        // Phase 3 upgrades this to 4-wavelength Hero Spectral transport).
        uint miCheck = instances[hq.inst * 16u + 2u] * 44u;
        if (lambdaDisp < 0.0 && materials[miCheck + 21u] > 0.0 && materials[miCheck + 8u] > 0.0)
        {
            lambdaDisp = rng.next();
            thr *= spectralWeight(lambdaDisp);
        }

        VcmHitInfo hi = vcmDecodeHit(hq, org, dir, pathLen, lambdaDisp);
        float3 wo = -dir;
        float cosIn = max(abs(dot(hi.n, wo)), 1.0e-4);

        // Update MIS recursion for traversing the segment y_{s-2} -> y_{s-1} (Georgiev 2012 Eq. 20).
        // Infinite lights (Directional / Env / Sky) skip the d^2 factor on their first segment!
        if (bounce > 0u || isFinite)
            mis.dVCM *= vcmMis(hq.t * hq.t);
        float invCosInMis = 1.0 / vcmMis(cosIn);
        mis.dVCM *= invCosInMis;
        mis.dVC *= invCosInMis;
        mis.dVM *= invCosInMis;

        float3 woL;
        Surface surfIn = vcmMakeSurface(hi, wo, woL);
        bool pureSpec = vcmIsPureSpecular(surfIn);

        if (!pureSpec)
        {
            // 1) Record connectable light vertex for BDPT VC (s>=2, t>=2) and Phase-2 VM.
            if ((vcOn || vmOn) && storedCount < MAX_LOCAL_VERTS)
            {
                VcmLightVertex lv;
                lv.pos = hi.p;
                lv.pathLen = s;
                lv.flags = (hasSpecularAncestor ? VCM_FLAG_CAUSTIC : 0u)
                    | (hi.outside ? VCM_FLAG_OUTSIDE : 0u);
                lv.matIdx = hi.matIdx;
                lv.thr = float4(thr, 0.0);
                lv.dVCM = mis.dVCM;
                lv.dVC = mis.dVC;
                lv.dVM = mis.dVM;
                lv.lambdaHero = 0.0;
                lv.wo = wo;
                lv.ns = hi.n;
                lv.ng = hi.ng;
                lv.albedo = hi.albedo;
                lv.rough = hi.rough;
                lv.metallic = hi.metallic;
                lv.ior = hi.ior;
                lv.coat = hi.coat;
                lv.coatRough = hi.coatRough;
                lv.guideKey = guideKey;
                localVerts[storedCount] = lv;
                storedCount++;
            }

            // 2) Light Tracing (t = 1): connect this light vertex directly to the camera sensor!
            if (ltOn && s <= maxDepth)
            {
                VcmCamProj proj = vcmProjectToCamera(hi.p, hi.ng, rng);
                if (proj.valid)
                {
                    float cosToCam = dot(hi.n, proj.dirToCam);
                    if (cosToCam > 1.0e-5)
                    {
                        float3 woCamL;
                        Surface surfCam = vcmMakeSurface(hi, proj.dirToCam, woCamL);
                        float3 wiLightL = float3(dot(wo, hi.T), dot(wo, hi.B), max(dot(wo, hi.n), 1.0e-5));
                        float3 bsdfCos = evalReflective(surfCam, woCamL, wiLightL);
                        if (bsdfCos.x + bsdfCos.y + bsdfCos.z > 0.0)
                        {
                            if (!occluded(hi.p, proj.dirToCam, proj.distToCam * (1.0 - 1.0e-3)))
                            {
                                float bsdfRevPdfW = reflectivePdf(surfCam, woCamL, wiLightL);
                                float vmFactor = hasSpecularAncestor ? misVmCaustic : misVmWeight;
                                float wLight = vcmMis(proj.cameraPdfA * invNLight)
                                    * (vmFactor + mis.dVCM + mis.dVC * vcmMis(bsdfRevPdfW));
                                float misWeight = 1.0 / (1.0 + wLight);
                                float geoDen = max(abs(dot(wo, hi.ng)), 1.0e-4);
                                float3 contrib = thr * bsdfCos * (proj.cameraPdfA / geoDen) * misWeight;
                                contrib = clampIndirect(s > 2u ? 1u : 0u, contrib);
                                vcmSplatPixel(proj.pixel, contrib);
                                vcmRecordGuideFeedback(guideKey, contrib * invNLight);
                            }
                        }
                    }
                }
            }
        }

        // Stop if another bounce could not form any path with segments <= maxDepth.
        if (bounce + 1u >= maxBounces)
            break;

        // Sample next light subpath direction.
        VcmBsdfSample bs = vcmSampleBsdf(hi, wo, true, rng);
        if (!bs.ok)
            break;

        thr *= bs.weight;
        if (any(isnan(thr)) || any(isinf(thr)) || (thr.x + thr.y + thr.z) <= 0.0)
            break;

        if (bs.isDelta)
        {
            hasSpecularAncestor = true;
            // Specular / delta bounce MIS update (Georgiev 2012 Eq. 37-39).
            mis.dVCM = 0.0;
            float cMis = vcmMis(bs.cosOut);
            mis.dVC *= cMis;
            mis.dVM *= cMis;
        }
        else
        {
            // Smooth bounce MIS update (Georgiev 2012 Eq. 34-36).
            float vmFactor = hasSpecularAncestor ? misVmCaustic : misVmWeight;
            float vcFactor = hasSpecularAncestor ? misVcCaustic : misVcWeight;
            float invPdf = 1.0 / max(bs.pdfFwd, 1.0e-6);
            float factor = vcmMis(bs.cosOut * invPdf);
            float revMis = vcmMis(bs.pdfRev);
            mis.dVC = factor * (mis.dVC * revMis + mis.dVCM + vmFactor);
            mis.dVM = factor * (mis.dVM * revMis + mis.dVCM * vcFactor + 1.0);
            mis.dVCM = vcmMis(invPdf);
        }

        // Russian roulette (starts at params[82]): use dimensionless local bounce reflectance
        // (not flux in Watts) and keep RR outside MIS ratios so E[sum_k w_k F_k^RR] is exact.
        if (bounce + 1u >= params[82])
        {
            float pr = clamp(max(bs.weight.x, max(bs.weight.y, bs.weight.z)), 0.1, 0.95);
            if (rng.next() > pr)
                break;
            thr /= pr;
        }

        dir = bs.wiWorld;
        org = bs.refracted ? offsetRayT(hi.hit, -hi.ng, hi.hitT) : hi.p;
    }

    // Flush stored vertices into a single contiguous range in vcmLightVerts.
    if (storedCount > 0u)
    {
        uint baseIdx;
        InterlockedAdd(vcmCounters[0], storedCount, baseIdx);
        if (baseIdx + storedCount <= maxLightVerts)
        {
            storedStart = baseIdx;
            for (uint i = 0u; i < storedCount; i++)
            {
                vcmStoreLightVertex(storedStart + i, localVerts[i]);
                if (vmOn)
                {
                    uint cellH = vcmCellHash(vcmCellCoord(localVerts[i].pos, invCellSize));
                    InterlockedAdd(vcmGridCounts[cellH], 1u);
                }
            }
            vcmLightPaths[2u * pathId] = storedStart;
            vcmLightPaths[2u * pathId + 1u] = storedCount;
        }
        else
        {
            InterlockedAdd(vcmCounters[2], storedCount);
        }
    }
}
