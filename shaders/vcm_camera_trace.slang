// Verion RT (M9, ADR-0031): Stage 2 — Camera Subpath Tracing, NEE (s=1), Direct Hits (s=0),
// and BDPT Vertex Connections (s>=2, t>=2) with exact Georgiev-Hachisuka VCM MIS.
// Phase 2 adds Overflow-Free Counting-Sort Photon Merging (VM) at the same shading points.

#include "include/vcm_core.slang"

[shader("compute")]
[numthreads(8, 8, 1)]
void vcm_camera_trace(uint3 tid : SV_DispatchThreadID)
{
    uint w = params[0];
    uint h = params[1];
    if (tid.x >= w || tid.y >= h)
        return;

    uint pixel = tid.y * w + tid.x;
    uint iteration = vcmParams[2];
    uint maxDepth = params[7]; // maximum segments L = s + t - 1 <= maxDepth
    uint lightPathCount = vcmParams[0];
    float mergeRadius = vpf(8);
    float causticRadius = vpf(9);
    float etaVCM = vpf(10);
    float misVmWeight = vpf(11);
    float misVcWeight = vpf(12);
    float pAnalytic = vpf(13);
    float pEmitterEmit = vpf(14);
    float pBgEmit = vpf(15);
    uint realLights = vcmParams[16];
    float invCellSize = vpf(18);
    float etaCaustic = vpf(24);
    float misVcCaustic = vpf(26);
    float sceneRadius = vpf(7);
    bool vcOn = vcmVcEnabled();
    bool vmOn = vcmVmEnabled();
    bool ltOn = vcmLtEnabled();
    bool lightingOn = lightingCompiled && params[28] != 0u;

    // Generate primary camera ray using pt_core's exact lens / DoF / region / R2 QMC sampler.
    PathState camInit = generatePathFor(tid.x, tid.y, iteration);
    float3 org = camInit.org;
    float3 dir = camInit.dir;
    float3 thr = float3(1.0);
    Rng rng;
    rng.state = camInit.rng;

    // Initialize Georgiev-Hachisuka camera MIS state (Eq. 31).
    float camPdfW = vcmCameraRayPdfW(dir);
    VcmMisState mis;
    mis.dVCM = ltOn ? vcmMis(float(lightPathCount) / max(camPdfW, 1.0e-12)) : 0.0;
    mis.dVC = 0.0;
    mis.dVM = 0.0;

    float pathLen = 0.0;
    float heroLam = 0.0; // > 0 when camera path entered dispersive glass (Hero Wavelength in nm)
    bool inVolume = false;
    float3 volSigmaA = float3(0.0);
    float3 volTint = float3(1.0);
    float volDensity = 0.0;
    bool hasSpecularCam = false;
    uint prevInst = 0u;
    uint cls = 0u;
    float3 radiance = float3(0.0);
    Parts parts = (Parts)0;
    float visLit = 0.0;
    float visTotal = 0.0;

    // Pair this pixel with one light subpath for BDPT vertex connections (s>=2, t>=2),
    // rotating across iterations so pixels decorrelate when lightPathCount < w*h.
    uint pairedPath = (lightPathCount > 0u) ? ((pixel ^ pcg(iteration * 0x9E3779B9u + 0x517CC1B7u)) % lightPathCount) : 0u;
    uint lvStart = (vcOn && lightPathCount > 0u) ? vcmLightPaths[2u * pairedPath] : 0u;
    uint lvCount = (vcOn && lightPathCount > 0u) ? vcmLightPaths[2u * pairedPath + 1u] : 0u;

    uint emitterCount = params[23];
    float3 sky = float3(pf(20), pf(21), pf(22));
    bool hasEnv = params[24] > 0u;
    bool hasBg = hasEnv || any(sky > 0.0);
    float pEnvNee = hasBg ? (emitterCount > 0u ? 0.5 : 1.0) : 0.0;
    float pEmitterNee = emitterCount > 0u ? (1.0 - pEnvNee) : 0.0;

    for (uint depth = 0u; depth < maxDepth; depth++)
    {
        uint t = depth + 2u; // camera vertex count (x_0 on camera .. x_{depth+1} current hit)
        Hit hq = (depth == 0u) ? tracePrimary(org, dir) : traceBounce(org, dir, cls);

        if (!hq.hit)
        {
            if (depth == 0u && params[42] != 0u)
                break; // transparent background
            float3 bgLe;
            float pdfDir, directPdfW, emissionPdfW;
            vcmEvalBackground(dir, bgLe, pdfDir, directPdfW, emissionPdfW);
            if (depth == 0u && hasEnv)
                bgLe = envRadianceBilinear(dir) + sky;

            float misWeight = 1.0;
            if (depth > 0u)
            {
                float wCam = vcmMis(directPdfW) * mis.dVCM + vcmMis(emissionPdfW) * mis.dVC;
                misWeight = 1.0 / (1.0 + wCam);
            }
            float3 bgContrib = clampIndirect(depth, thr * bgLe * misWeight);
            radiance += bgContrib;
            if (lightingOn)
            {
                parts.file(depth, cls, bgContrib);
                addLightGroup(pixel, params[110] & 7u, bgContrib);
            }
            break;
        }

        // Holdout matte on primary ray.
        uint instFlags = instances[hq.inst * 16u + 3u] >> 24u;
        if (depth == 0u && (instFlags & 0x20u) != 0u)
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

        pathLen += hq.t;

        // UPBP Volumetric Caustics (Krivánek et al. 2014): 3D spherical photon gathering along
        // camera segments traversing a scattering/absorbing volume + exact Beer-Lambert extinction.
        if (inVolume && volDensity > 0.0)
        {
            float segLen = min(hq.t, 32.0);
            float sigmaS = clamp(volDensity * 0.25, 0.0, 2.0);
            if (vmOn && sigmaS > 1.0e-4 && segLen > 1.0e-4)
            {
                float rVol = mergeRadius;
                float rVol2 = rVol * rVol;
                // Normalized 3D Epanechnikov spherical kernel: 15 / (8 * pi * r^3) * (1 - d^2/r^2).
                float k3dScale = 15.0 / max(8.0 * PI * rVol * rVol * rVol * float(lightPathCount), 1.0e-8);
                static const uint VOL_STEPS = 4u;
                float dt = segLen / float(VOL_STEPS);
                float3 volRad = float3(0.0);
                for (uint ms = 0u; ms < VOL_STEPS; ms++)
                {
                    float tm = (float(ms) + rng.next()) * dt;
                    float3 pCam = org + dir * tm;
                    float3 trCam = exp(-(volSigmaA + float3(sigmaS)) * tm);
                    float3 cellF = pCam * invCellSize;
                    int3 baseCell = int3(floor(cellF - 0.5));
                    for (int dz = 0; dz <= 1; dz++)
                    for (int dy = 0; dy <= 1; dy++)
                    for (int dx = 0; dx <= 1; dx++)
                    {
                        uint cellH = vcmCellHash(baseCell + int3(dx, dy, dz));
                        uint cStart = vcmGridCounts[VCM_GRID_SIZE + cellH];
                        uint cEnd = vcmGridCounts[VCM_GRID_SIZE + cellH + 1u];
                        uint cellLen = cEnd - cStart;
                        if (cellLen == 0u)
                            continue;
                        const uint MAX_VOL_PROBES = 24u;
                        uint probes = min(cellLen, MAX_VOL_PROBES);
                        float cellStep = float(cellLen) / float(probes);
                        float cellPhase = (cellLen > MAX_VOL_PROBES) ? rng.next() : 0.0;
                        float cellScale = (cellLen > MAX_VOL_PROBES) ? cellStep : 1.0;
                        for (uint pk = 0u; pk < probes; pk++)
                        {
                            uint si = (cellLen > MAX_VOL_PROBES)
                                ? (cStart + min(uint((float(pk) + cellPhase) * cellStep), cellLen - 1u))
                                : (cStart + pk);
                            uint vIdx = vcmGridSorted[si];
                            float3 lvPos;
                            uint lvPathLen, lvFlags;
                            vcmLoadLightVertexHeader(vIdx, lvPos, lvPathLen, lvFlags);
                            if ((lvFlags & VCM_FLAG_VOLUME) == 0u)
                                continue;
                            float3 diff = pCam - lvPos;
                            float d2 = dot(diff, diff);
                            if (d2 >= rVol2)
                                continue;
                            float4 lvThr;
                            float lvDVCM, lvDVM, lvLambdaHero;
                            float3 lvWo, lvNg;
                            uint lvGuideKey;
                            vcmLoadLightVertexForVm(vIdx, lvThr, lvDVCM, lvDVM, lvLambdaHero, lvWo, lvNg, lvGuideKey);
                            float phase = vcmHgPhase(dot(-dir, lvWo), 0.45);
                            float k3d = (1.0 - d2 / rVol2) * k3dScale;
                            float3 pContrib = (lvLambdaHero > 0.0)
                                ? (spectralCmfRgb(lvLambdaHero) * (lvThr.x * phase * k3d))
                                : (lvThr.xyz * (phase * k3d));
                            // Note: volumetric photon density sum(lv.thr * K_3D) / N_light already
                            // carries sigma_s * fluence (W/m^3), so integrating along dt requires
                            // only `* dt` (no duplicate sigma_s!).
                            volRad += trCam * pContrib * (dt * cellScale);
                        }
                    }
                }
                float3 vContrib = clampIndirect(depth + 1u, thr * volRad);
                radiance += vContrib;
                if (lightingOn)
                    parts.file(depth + 1u, depth == 0u ? 2u : cls, vContrib);
            }
            // Beer-Lambert + out-scattering transmittance across the segment.
            if (heroLam > 0.0)
            {
                float saLam = -log(max(spectralUpsample(volTint, heroLam), 0.002)) * volDensity;
                thr *= exp(-(saLam + sigmaS) * segLen);
            }
            else
            {
                thr *= exp(-(volSigmaA + float3(sigmaS)) * segLen);
            }
            if (max(thr.x, max(thr.y, thr.z)) <= 1.0e-7)
                break;
        }

        // Hero Wavelength spectral transport (Wilkie et al. 2014):
        // Lock onto golden-ratio stratified Hero Wavelength in [380, 720] nm on first dispersive hit.
        uint miCheck = instances[hq.inst * 16u + 2u] * 56u;
        if (heroLam == 0.0 && vcmSpectralEnabled() && materials[miCheck + 21u] > 0.0 && materials[miCheck + 8u] > 0.0)
        {
            uint wHash = pixel ^ (params[43] * 0x9E3779B9u) ^ 0x517CC1B7u;
            float u0 = float(pcg(wHash)) * (1.0 / 4294967296.0);
            float4 lam4 = sampleHeroWavelengths(frac(u0 + float(iteration) * 0.61803398875));
            heroLam = lam4.x;
            thr *= spectralCmfRgb(heroLam);
        }

        VcmHitInfo hi = vcmDecodeHit(hq, org, dir, pathLen, heroLam);
        float3 wo = -dir;
        float cosIn = max(abs(dot(hi.n, wo)), 1.0e-4);

        // Update camera MIS state for segment x_{t-2} -> x_{t-1} (Georgiev 2012 Eq. 32).
        mis.dVCM *= vcmMis(hq.t * hq.t);
        float invCosInMis = 1.0 / vcmMis(cosIn);
        mis.dVCM *= invCosInMis;
        mis.dVC *= invCosInMis;
        mis.dVM *= invCosInMis;

        // ------------------------------------------------------------------
        // 1) Direct hit on emissive surface (s = 0, t = depth + 2)
        // ------------------------------------------------------------------
        float3 le = hi.le;
        if (prevInst != 0u && (emitMask(hq.inst) & recvMask(prevInst - 1u)) == 0u)
            le = float3(0.0);
        if (any(le > 0.0))
        {
            uint eb = instances[hq.inst * 16u + 3u] & 0x00FFFFFFu;
            float spHit = 1.0;
            float misWeight = 1.0;
            if (eb != 0u)
            {
                uint e = (eb - 1u + hq.prim) * 16u;
                float cosl = max(abs(dot(hi.nOut, dir)), 1.0e-5);
                spHit = areaSpreadFactor(cosl, emitters[e + 15u]);
                if (depth > 0u)
                {
                    float area = max(emitters[e + 12u], 1.0e-10);
                    float selPdf = emitters[e + 13u];
                    float directPdfA = pEmitterNee * selPdf / area;
                    float emissionPdfW = pEmitterEmit * (selPdf / area) * (0.5 * cosl / PI);
                    float wCam = vcmMis(directPdfA) * mis.dVCM + vcmMis(emissionPdfW) * mis.dVC;
                    misWeight = 1.0 / (1.0 + wCam);
                }
            }
            float3 emContrib = clampIndirect(depth, thr * le * spHit * misWeight);
            radiance += emContrib;
            if (lightingOn)
            {
                parts.file(depth, cls, emContrib);
                uint eGroup = eb != 0u ? emitterLightGroup(emitters[(eb - 1u + hq.prim) * 16u + 15u]) : 0u;
                addLightGroup(pixel, eGroup, emContrib);
            }
        }

        // Cannot extend or connect further if segments already reached maxDepth.
        if (depth + 1u >= maxDepth)
            break;

        float3 woL;
        Surface surf = vcmMakeSurface(hi, wo, woL);
        bool pureSpec = vcmIsPureSpecular(surf);

        if (!pureSpec)
        {
            // ------------------------------------------------------------------
            // 2) Next-Event Estimation (s = 1, t = depth + 2; segments = depth + 2 <= maxDepth)
            // ------------------------------------------------------------------

            // 2a) Deterministic loop over analytic lights (Point, Spot, Directional + virtual main light for Stylized).
            uint totalAnalytic = params[5];
            for (uint li = 0u; li < totalAnalytic; li++)
            {
                uint o = li * 20u;
                uint kind = lights[o];
                bool virt = (kind == 3u);
                if (virt && !(lightingOn && depth == 0u))
                    continue;
                if ((lights[o + 14u] & recvMask(hq.inst)) == 0u)
                    continue;

                float3 col = float3(asfloat(lights[o + 1u]), asfloat(lights[o + 2u]), asfloat(lights[o + 3u])) * asfloat(lights[o + 4u]);
                float3 vec = float3(asfloat(lights[o + 5u]), asfloat(lights[o + 6u]), asfloat(lights[o + 7u]));
                float lSelPdf = (!virt && li < realLights) ? vcmLightWeights[li] : 0.0;
                float lightPickProb = pAnalytic * lSelPdf;

                float3 wi;
                float dist;
                float3 liRad;
                float emissionPdfW;
                float directPdfW;

                if (kind == 1u || virt)
                {
                    wi = -normalize(vec);
                    dist = 1.0e30;
                    liRad = col;
                    float pdfPos = virt ? 0.0 : vcmDirLightPosPdf(hi.p, -wi);
                    emissionPdfW = lightPickProb * pdfPos;
                    directPdfW = 1.0;
                }
                else
                {
                    float3 toL = vec - hi.p;
                    float d2 = max(dot(toL, toL), 1.0e-8);
                    dist = sqrt(d2);
                    wi = toL / dist;
                    liRad = col / d2;
                    if (lights[o + 15u] != 0u)
                        liRad *= iesFactor(lights[o + 15u] - 1u, -wi);
                    float pdfDir;
                    if (kind == 2u)
                    {
                        float3 axis = normalize(float3(asfloat(lights[o + 8u]), asfloat(lights[o + 9u]), asfloat(lights[o + 10u])));
                        float scale = asfloat(lights[o + 11u]);
                        float offset = asfloat(lights[o + 12u]);
                        float att = saturate(dot(axis, -wi) * scale + offset);
                        liRad *= att * att;
                        float cosOuter = clamp(-offset / max(scale, 1.0e-5), -1.0, 0.9999);
                        pdfDir = vcmSpotLightDirPdf(vec, axis, cosOuter, -wi);
                    }
                    else
                    {
                        pdfDir = vcmPointLightDirPdf(li, vec, -wi);
                    }
                    emissionPdfW = lightPickProb * pdfDir;
                    directPdfW = d2; // directPdfA (1.0) * d^2
                }

                float cosi = dot(hi.n, wi);
                if (cosi > 1.0e-5 && dot(hi.ng, wi) > 0.0 && (liRad.x + liRad.y + liRad.z) > 0.0)
                {
                    bool occ = occluded(hi.p, wi, dist - 1.0e-3);
                    bool track = lightingOn && depth == 0u;
                    if (!occ || track)
                    {
                        float3 wiL = float3(dot(wi, hi.T), dot(wi, hi.B), cosi);
                        Lobes l = evalLobes(surf, woL, wiL);
                        float misWeight = 1.0;
                        if (!virt)
                        {
                            float3 revWoL;
                            Surface revSurf = vcmMakeSurface(hi, wi, revWoL);
                            float bsdfRevPdfW = reflectivePdf(revSurf, revWoL, woL);
                            float wCam = vcmMis(emissionPdfW * cosi / max(directPdfW, 1.0e-12))
                                * (misVmWeight + mis.dVCM + mis.dVC * vcmMis(bsdfRevPdfW));
                            misWeight = 1.0 / (1.0 + wCam);
                        }
                        float3 cd = thr * l.diffuse * liRad * misWeight;
                        float3 cs = thr * l.specular * liRad * misWeight;
                        if (!occ && !virt)
                        {
                            float3 cTot = clampIndirect(depth, cd + cs);
                            radiance += cTot;
                            if (lightingOn)
                                parts.addLight(depth, cls, cTot, cd, cs);
                        }
                        if (track)
                        {
                            float vv = virt ? 0.0 : lum(cd + cs);
                            visTotal += vv;
                            visLit += occ ? 0.0 : vv;
                            // For Stylized toon ramps, pass un-MIS'd full direct light into the light slot
                            // so direct shadow bands do not lose intensity to t=1/VM splits.
                            float3 cdSlot = thr * l.diffuse * liRad;
                            float3 csSlot = thr * l.specular * liRad;
                            addSlot(pixel, lights[o + 13u], cdSlot / cosi, csSlot / cosi, wi, occ ? 0.0 : 1.0, occ ? 0.0 : cosi);
                            if (!occ && !virt)
                                addLightGroup(pixel, lights[o + 17u], cd + cs);
                        }
                    }
                }
                else if (!virt && surf.transmission > 0.0 && surf.metallic < 1.0 && surf.alpha >= 0.002 && dot(hi.ng, wi) < 0.0)
                {
                    // Backlit rough dielectric (not covered by light tracing reflective splats).
                    float3 pBack = offsetRayT(hi.hit, -hi.ng, hi.hitT);
                    if (!occluded(pBack, wi, dist - 1.0e-3))
                    {
                        float3 bt = evalTransmissive(surf, woL, float3(dot(wi, hi.T), dot(wi, hi.B), cosi));
                        float3 ct = clampIndirect(depth, thr * bt * liRad);
                        radiance += ct;
                        if (lightingOn)
                            parts.file(depth + 1u, depth == 0u ? 2u : cls, ct);
                    }
                }
            }

            // 2b) Sampled Area Mesh Emitter OR Background (HDRI / Uniform Sky) NEE.
            if (emitterCount > 0u || hasBg)
            {
                bool chooseEnv = hasBg && (rng.next() < pEnvNee);
                if (!chooseEnv && emitterCount > 0u)
                {
                    uint lo = sampleAlias(emitCdf, 0u, emitterCount, rng.next());
                    uint e = lo * 16u;
                    float3 a = float3(emitters[e], emitters[e + 1u], emitters[e + 2u]);
                    float3 b = float3(emitters[e + 3u], emitters[e + 4u], emitters[e + 5u]);
                    float3 c = float3(emitters[e + 6u], emitters[e + 7u], emitters[e + 8u]);
                    float area = emitters[e + 12u];
                    float selPdf = emitters[e + 13u];
                    float su = sqrt(rng.next());
                    float ub = rng.next();
                    float3 xl = a * (1.0 - su) + b * (su * (1.0 - ub)) + c * (su * ub);
                    float3 toL = xl - hi.p;
                    float d2 = dot(toL, toL);
                    float dist = sqrt(d2);
                    float3 wi = toL / max(dist, 1.0e-6);
                    float cosl = abs(dot(normalize(cross(b - a, c - a)), wi));
                    float cosi = dot(hi.n, wi);
                    float sp = areaSpreadFactor(cosl, emitters[e + 15u]);

                    if (area > 1.0e-10 && cosi > 1.0e-5 && dot(hi.ng, wi) > 0.0 && cosl > 1.0e-5 && sp > 0.0
                        && (asuint(emitters[e + 14u]) & recvMask(hq.inst)) != 0u)
                    {
                        bool occ = occluded(hi.p, wi, dist * (1.0 - 1.0e-3));
                        bool track = lightingOn && depth == 0u;
                        if (!occ || track)
                        {
                            float directPdfA = pEmitterNee * selPdf / area;
                            float directPdfW = directPdfA * d2 / cosl;
                            float emissionPdfW = pEmitterEmit * (selPdf / area) * (0.5 * cosl / PI);

                            float3 wiL = float3(dot(wi, hi.T), dot(wi, hi.B), cosi);
                            float bsdfDirPdfW = reflectivePdf(surf, woL, wiL);
                            float3 revWoL;
                            Surface revSurf = vcmMakeSurface(hi, wi, revWoL);
                            float bsdfRevPdfW = reflectivePdf(revSurf, revWoL, woL);

                            float wLight = vcmMis(bsdfDirPdfW / max(directPdfW, 1.0e-12));
                            float wCam = vcmMis(emissionPdfW * cosi / max(directPdfW * cosl, 1.0e-12))
                                * (misVmWeight + mis.dVCM + mis.dVC * vcmMis(bsdfRevPdfW));
                            float misWeight = 1.0 / (wLight + 1.0 + wCam);

                            float3 le = float3(emitters[e + 9u], emitters[e + 10u], emitters[e + 11u]) * sp;
                            Lobes l = evalLobes(surf, woL, wiL);
                            float scale = misWeight / max(directPdfW, 1.0e-12);
                            float3 cd = thr * l.diffuse * le * scale;
                            float3 cs = thr * l.specular * le * scale;
                            if (!occ)
                            {
                                float3 cTot = clampIndirect(depth, cd + cs);
                                radiance += cTot;
                                if (lightingOn)
                                    parts.addLight(depth, cls, cTot, cd, cs);
                            }
                            if (track)
                            {
                                float vv = lum(cd + cs);
                                visTotal += vv;
                                visLit += occ ? 0.0 : vv;
                                addSlot(pixel, 3u, cd / cosi, cs / cosi, wi, occ ? 0.0 : 1.0, occ ? 0.0 : cosi);
                                if (!occ)
                                    addLightGroup(pixel, emitterLightGroup(emitters[e + 15u]), cd + cs);
                            }
                        }
                    }
                }
                else if (chooseEnv)
                {
                    float3 wi;
                    float3 leBg;
                    float pdfDir;
                    if (hasEnv)
                    {
                        float3 envLe;
                        wi = envSample(rng.next(), rng.next(), rng.next(), rng.next(), pdfDir, envLe);
                        leBg = envLe + sky;
                    }
                    else
                    {
                        float cosT = 1.0 - 2.0 * rng.next();
                        float sinT = sqrt(max(0.0, 1.0 - cosT * cosT));
                        float phi = 2.0 * PI * rng.next();
                        wi = float3(sinT * cos(phi), cosT, sinT * sin(phi));
                        leBg = sky;
                        pdfDir = 1.0 / (4.0 * PI);
                    }
                    float cosi = dot(hi.n, wi);
                    if (pdfDir > 1.0e-12 && cosi > 1.0e-5 && dot(hi.ng, wi) > 0.0)
                    {
                        bool occ = occluded(hi.p, wi, 1.0e30);
                        bool track = lightingOn && depth == 0u;
                        if (!occ || track)
                        {
                            float directPdfW = pEnvNee * pdfDir;
                            float pdfPos = 1.0 / (PI * sceneRadius * sceneRadius);
                            float emissionPdfW = pBgEmit * pdfDir * pdfPos;

                            float3 wiL = float3(dot(wi, hi.T), dot(wi, hi.B), cosi);
                            float bsdfDirPdfW = reflectivePdf(surf, woL, wiL);
                            float3 revWoL;
                            Surface revSurf = vcmMakeSurface(hi, wi, revWoL);
                            float bsdfRevPdfW = reflectivePdf(revSurf, revWoL, woL);

                            float wLight = vcmMis(bsdfDirPdfW / max(directPdfW, 1.0e-12));
                            // Infinite light: cosAtLight = 1.0.
                            float wCam = vcmMis(emissionPdfW * cosi / max(directPdfW, 1.0e-12))
                                * (misVmWeight + mis.dVCM + mis.dVC * vcmMis(bsdfRevPdfW));
                            float misWeight = 1.0 / (wLight + 1.0 + wCam);

                            Lobes l = evalLobes(surf, woL, wiL);
                            float scale = misWeight / max(directPdfW, 1.0e-12);
                            float3 cd = thr * l.diffuse * leBg * scale;
                            float3 cs = thr * l.specular * leBg * scale;
                            if (!occ)
                            {
                                float3 cTot = clampIndirect(depth, cd + cs);
                                radiance += cTot;
                                if (lightingOn)
                                    parts.addLight(depth, cls, cTot, cd, cs);
                            }
                            if (track)
                            {
                                float vv = lum(cd + cs);
                                visTotal += vv;
                                visLit += occ ? 0.0 : vv;
                                if (params[41] == 0u)
                                    addSlot(pixel, 3u, cd / cosi, cs / cosi, wi, occ ? 0.0 : 1.0, occ ? 0.0 : cosi);
                                if (!occ)
                                    addLightGroup(pixel, params[110] & 7u, cd + cs);
                            }
                        }
                    }
                }
            }

            // ------------------------------------------------------------------
            // 3) BDPT Vertex Connections (s >= 2, t >= 2; segments = s + t - 1 <= maxDepth)
            // ------------------------------------------------------------------
            if (vcOn && lvCount > 0u)
            {
                for (uint vi = 0u; vi < lvCount; vi++)
                {
                    VcmLightVertex lv = vcmLoadLightVertex(lvStart + vi);
                    if ((lv.flags & VCM_FLAG_VOLUME) != 0u)
                        continue;
                    if (lv.pathLen + t - 1u > maxDepth)
                        break; // light vertices are stored in ascending pathLen order

                    float3 toLight = lv.pos - hi.p;
                    float d2 = dot(toLight, toLight);
                    if (d2 < 1.0e-8)
                        continue;
                    float dist = sqrt(d2);
                    float3 wi = toLight / dist;
                    float3 wiLightToCam = -wi;

                    float cosCam = dot(hi.n, wi);
                    float cosCamGeo = dot(hi.ng, wi);
                    float cosLight = dot(lv.ns, wiLightToCam);
                    float cosLightGeo = dot(lv.ng, wiLightToCam);
                    if (cosCam <= 1.0e-5 || cosCamGeo <= 1.0e-5 || cosLight <= 1.0e-5 || cosLightGeo <= 1.0e-5)
                        continue;

                    // Camera-vertex BSDF (forward: wo -> wi, reverse: wi -> wo).
                    float3 wiCamL = float3(dot(wi, hi.T), dot(wi, hi.B), cosCam);
                    float3 fCamCos = evalReflective(surf, woL, wiCamL);
                    if (fCamCos.x + fCamCos.y + fCamCos.z <= 0.0)
                        continue;

                    // Light-vertex BSDF (evaluated from camera-side direction wiLightToCam for exact PT parity).
                    float3 lT, lB, lWoCamL;
                    Surface lSurfCam = vcmMakeLightVertSurface(lv, wiLightToCam, lT, lB, lWoCamL);
                    float3 lWiLightL = float3(dot(lv.wo, lT), dot(lv.wo, lB), max(dot(lv.wo, lv.ns), 1.0e-5));
                    float3 fLightCos = evalReflective(lSurfCam, lWoCamL, lWiLightL);
                    if (fLightCos.x + fLightCos.y + fLightCos.z <= 0.0)
                        continue;

                    if (occluded(hi.p, wi, dist * (1.0 - 1.0e-3)))
                        continue;

                    // Forward and reverse PDFs at both vertices for exact Georgiev-Hachisuka MIS.
                    float camDirPdfW = reflectivePdf(surf, woL, wiCamL);
                    float3 camRevWoL;
                    Surface camRevSurf = vcmMakeSurface(hi, wi, camRevWoL);
                    float camRevPdfW = reflectivePdf(camRevSurf, camRevWoL, woL);

                    // At light vertex: forward is from lv.wo -> wiLightToCam; reverse is wiLightToCam -> lv.wo.
                    float lightRevPdfW = reflectivePdf(lSurfCam, lWoCamL, lWiLightL);
                    float3 lT2, lB2, lWoLightL;
                    Surface lSurfLight = vcmMakeLightVertSurface(lv, lv.wo, lT2, lB2, lWoLightL);
                    float3 lWiCamL = float3(dot(wiLightToCam, lT2), dot(wiLightToCam, lB2), cosLight);
                    float lightDirPdfW = reflectivePdf(lSurfLight, lWoLightL, lWiCamL);

                    float camDirPdfA = camDirPdfW * cosLight / d2;
                    float lightDirPdfA = lightDirPdfW * cosCam / d2;

                    float vmFactorLight = ((lv.flags & VCM_FLAG_CAUSTIC) != 0u) ? vpf(25) : misVmWeight;
                    float wLight = vcmMis(camDirPdfA)
                        * (vmFactorLight + lv.dVCM + lv.dVC * vcmMis(lightRevPdfW));
                    float wCam = vcmMis(lightDirPdfA)
                        * (misVmWeight + mis.dVCM + mis.dVC * vcmMis(camRevPdfW));
                    float misWeight = 1.0 / (wLight + 1.0 + wCam);

                    // Geometry term: fCamCos has cosCam, fLightCos has (lv.wo . lv.ns).
                    // Exact adjoint factor: cosLightGeo / |lv.wo . lv.ng| / d2.
                    float geom = cosLightGeo / max(abs(dot(lv.wo, lv.ng)) * d2, 1.0e-8);
                    float3 contrib;
                    if (lv.lambdaHero > 0.0)
                    {
                        float fC = spectralUpsample(fCamCos, lv.lambdaHero);
                        float fL = spectralUpsample(fLightCos, lv.lambdaHero);
                        contrib = thr * spectralCmfRgb(lv.lambdaHero) * (lv.thr.x * fC * fL * geom * misWeight);
                    }
                    else
                    {
                        contrib = thr * lv.thr.xyz * fCamCos * fLightCos * (geom * misWeight);
                    }
                    float3 vcContrib = clampIndirect(depth + 1u, contrib);
                    radiance += vcContrib;
                    if (lightingOn)
                        parts.file(depth + 1u, depth == 0u ? 0u : cls, vcContrib);
                    vcmRecordGuideFeedback(lv.guideKey, max(contrib, float3(0.0)));
                }
            }

            // ------------------------------------------------------------------
            // 3b) Vertex Merging (VM): Overflow-Free Counting-Sort Spatial Hash Grid Gather
            //     with Epanechnikov Cone Kernel and Dual APPM Progressive Radii (Caustic vs GI)
            // ------------------------------------------------------------------
            if (vmOn && etaVCM > 1.0e-8)
            {
                float mergeR2 = mergeRadius * mergeRadius;
                float causticR2 = causticRadius * causticRadius;
                float3 cellF = hi.p * invCellSize;
                int3 baseCell = int3(floor(cellF - 0.5));
                float3 vmSum = float3(0.0);
                float3 vmDirect = float3(0.0);
                float3 vmIndirect = float3(0.0);

                for (int dz = 0; dz <= 1; dz++)
                for (int dy = 0; dy <= 1; dy++)
                for (int dx = 0; dx <= 1; dx++)
                {
                    uint cellH = vcmCellHash(baseCell + int3(dx, dy, dz));
                    uint cStart = vcmGridCounts[VCM_GRID_SIZE + cellH];
                    uint cEnd = vcmGridCounts[VCM_GRID_SIZE + cellH + 1u];
                    uint cellLen = cEnd - cStart;
                    if (cellLen == 0u)
                        continue;
                    // Unbiased stratified cell sub-sampling (exact Horvitz-Thompson expectation)
                    // caps worst-case dense caustic bucket walks without warp stalls or energy bias.
                    const uint MAX_CELL_PROBES = 24u;
                    uint probes = min(cellLen, MAX_CELL_PROBES);
                    float cellStep = float(cellLen) / float(probes);
                    float cellPhase = (cellLen > MAX_CELL_PROBES) ? rng.next() : 0.0;
                    float cellScale = (cellLen > MAX_CELL_PROBES) ? cellStep : 1.0;

                    for (uint pk = 0u; pk < probes; pk++)
                    {
                        uint si = (cellLen > MAX_CELL_PROBES)
                            ? (cStart + min(uint((float(pk) + cellPhase) * cellStep), cellLen - 1u))
                            : (cStart + pk);
                        uint vIdx = vcmGridSorted[si];
                        // 16-byte header early-reject (~95% of neighbors rejected before loading full vertex).
                        float3 lvPos;
                        uint lvPathLen, lvFlags;
                        vcmLoadLightVertexHeader(vIdx, lvPos, lvPathLen, lvFlags);
                        if ((lvFlags & VCM_FLAG_VOLUME) != 0u)
                            continue;
                        // Merged path has (lvPathLen - 1) + (t - 1) = lvPathLen + t - 2 segments.
                        if (lvPathLen + t - 2u > maxDepth)
                            continue;

                        bool isCaustic = (lvFlags & VCM_FLAG_CAUSTIC) != 0u;
                        float r2 = isCaustic ? causticR2 : mergeR2;
                        float3 diff = hi.p - lvPos;
                        float dist2 = dot(diff, diff);
                        if (dist2 >= r2)
                            continue;

                        float4 lvThr;
                        float lvDVCM, lvDVM, lvLambdaHero;
                        float3 lvWo, lvNg;
                        uint lvGuideKey;
                        vcmLoadLightVertexForVm(vIdx, lvThr, lvDVCM, lvDVM, lvLambdaHero, lvWo, lvNg, lvGuideKey);
                        if (dot(hi.ng, lvNg) < 0.5)
                            continue;

                        float cosLight = dot(hi.n, lvWo);
                        float cosLightGeo = dot(hi.ng, lvWo);
                        if (cosLight <= 1.0e-5 || cosLightGeo <= 1.0e-5)
                            continue;

                        float3 wiL = float3(dot(lvWo, hi.T), dot(lvWo, hi.B), cosLight);
                        float3 fCos = evalReflective(surf, woL, wiL);
                        if (fCos.x + fCos.y + fCos.z <= 0.0)
                            continue;

                        float camDirPdfW = reflectivePdf(surf, woL, wiL);
                        float camRevPdfW;
                        if (!layeredBsdfCompiled && (!transmissionCompiled || surf.transmission == 0.0))
                        {
                            // Fast exact reverse PDF without recomputing albedo LUTs on opaque/matte surfaces.
                            Surface revSurf = surf;
                            revSurf.fSel = fresnelDielectric(cosLight, surf.ior);
                            camRevPdfW = reflectivePdf(revSurf, wiL, woL);
                        }
                        else
                        {
                            float3 revWoL;
                            Surface revSurf = vcmMakeSurface(hi, lvWo, revWoL);
                            camRevPdfW = reflectivePdf(revSurf, revWoL, woL);
                        }

                        float vcFactor = isCaustic ? misVcCaustic : misVcWeight;
                        float etaHere = isCaustic ? etaCaustic : etaVCM;
                        float wLight = lvDVCM * vcFactor + lvDVM * vcmMis(camDirPdfW);
                        float wCam = mis.dVCM * vcFactor + mis.dVM * vcmMis(camRevPdfW);
                        float misWeight = 1.0 / (wLight + 1.0 + wCam);

                        // Normalized Epanechnikov cone kernel K(d) / N_light = 2 * (1 - d^2/r^2) / etaVCM.
                        float kernelNorm = 2.0 * (1.0 - dist2 / r2) / max(etaHere, 1.0e-8) * cellScale;
                        float3 contrib;
                        if (lvLambdaHero > 0.0)
                        {
                            // Continuous Hero Wavelength spectral photon merging (resolves SDS rainbows!).
                            float fLam = spectralUpsample(fCos, lvLambdaHero);
                            contrib = spectralCmfRgb(lvLambdaHero) * (lvThr.x * (fLam / cosLightGeo) * (kernelNorm * misWeight));
                        }
                        else
                        {
                            contrib = lvThr.xyz * (fCos / cosLightGeo) * (kernelNorm * misWeight);
                        }
                        vmSum += contrib;
                        if (lightingOn && depth == 0u)
                        {
                            if (lvPathLen == 2u && !isCaustic)
                                vmDirect += contrib;
                            else
                                vmIndirect += contrib;
                        }
                        if (iteration < 32u && ((pixel + pk) & 7u) == 0u)
                            vcmRecordGuideFeedback(lvGuideKey, max(thr * contrib, float3(0.0)));
                    }
                }
                float3 vmContrib = clampIndirect(depth + 1u, thr * vmSum);
                radiance += vmContrib;
                if (lightingOn)
                {
                    if (depth == 0u)
                    {
                        parts.directDiffuse += thr * vmDirect;
                        parts.indirectDiffuse += clampIndirect(1u, thr * vmIndirect);
                    }
                    else
                    {
                        parts.file(depth + 1u, cls, vmContrib);
                    }
                }
            }
        }

        // ------------------------------------------------------------------
        // 4) Extend camera subpath
        // ------------------------------------------------------------------
        VcmBsdfSample bs = vcmSampleBsdf(hi, wo, false, rng);
        if (!bs.ok)
            break;

        if (depth == 0u)
            cls = bs.lobeCls;

        thr *= bs.weight;
        if (any(isnan(thr)) || any(isinf(thr)) || (thr.x + thr.y + thr.z) <= 0.0)
            break;

        if (bs.isDelta)
        {
            hasSpecularCam = true;
            mis.dVCM = 0.0;
            float cMis = vcmMis(bs.cosOut);
            mis.dVC *= cMis;
            mis.dVM *= cMis;
        }
        else
        {
            float invPdf = 1.0 / max(bs.pdfFwd, 1.0e-6);
            float factor = vcmMis(bs.cosOut * invPdf);
            float revMis = vcmMis(bs.pdfRev);
            mis.dVC = factor * (mis.dVC * revMis + mis.dVCM + misVmWeight);
            mis.dVM = factor * (mis.dVM * revMis + mis.dVCM * misVcWeight + 1.0);
            mis.dVCM = vcmMis(invPdf);
        }

        // EARS-inspired Caustic-Aware Adaptive Russian Roulette (Rath et al. 2022).
        if (depth >= params[82])
        {
            float peak = max(thr.x, max(thr.y, thr.z));
            float pr = (bs.isDelta || hasSpecularCam)
                ? clamp(peak, 0.85, 0.98)
                : clamp(peak, 0.10, 0.95);
            if (rng.next() > pr)
                break;
            thr /= pr;
        }

        // Track interior participating medium across refractive boundaries.
        if (bs.refracted)
        {
            if (hi.outside && hi.volDensity > 0.0)
            {
                inVolume = true;
                volDensity = hi.volDensity;
                volTint = hi.volAbs;
                volSigmaA = vcmBeerLambertSigmaA(hi.volAbs, hi.volDensity);
            }
            else if (!hi.outside)
            {
                inVolume = false;
                volDensity = 0.0;
                volSigmaA = float3(0.0);
            }
        }

        prevInst = hq.inst + 1u;
        dir = bs.wiWorld;
        org = bs.refracted ? offsetRayT(hi.hit, -hi.ng, hi.hitT) : hi.p;
    }

    if (any(isnan(radiance)) || any(isinf(radiance)))
    {
        radiance = float3(0.0);
        if (lightingOn)
        {
            parts = (Parts)0;
            visLit = 0.0;
            visTotal = 0.0;
        }
    }

    uint o = 3u * pixel;
    accum[o] += radiance.x;
    accum[o + 1u] += radiance.y;
    accum[o + 2u] += radiance.z;

    if (lightingOn)
    {
        uint lo = LIGHTING_STRIDE * pixel;
        if (any(parts.directDiffuse != float3(0.0)))
        {
            lighting[lo + 0u] += parts.directDiffuse.x;
            lighting[lo + 1u] += parts.directDiffuse.y;
            lighting[lo + 2u] += parts.directDiffuse.z;
        }
        if (any(parts.indirectDiffuse != float3(0.0)))
        {
            lighting[lo + 3u] += parts.indirectDiffuse.x;
            lighting[lo + 4u] += parts.indirectDiffuse.y;
            lighting[lo + 5u] += parts.indirectDiffuse.z;
        }
        if (any(parts.specular != float3(0.0)))
        {
            lighting[lo + 6u] += parts.specular.x;
            lighting[lo + 7u] += parts.specular.y;
            lighting[lo + 8u] += parts.specular.z;
        }
        if (any(parts.transmission != float3(0.0)))
        {
            lighting[lo + 9u] += parts.transmission.x;
            lighting[lo + 10u] += parts.transmission.y;
            lighting[lo + 11u] += parts.transmission.z;
        }
        if (any(parts.emission != float3(0.0)))
        {
            lighting[lo + 12u] += parts.emission.x;
            lighting[lo + 13u] += parts.emission.y;
            lighting[lo + 14u] += parts.emission.z;
        }
        if (visLit != 0.0)
            lighting[lo + 15u] += visLit;
        if (visTotal != 0.0)
            lighting[lo + 16u] += visTotal;
    }
}
