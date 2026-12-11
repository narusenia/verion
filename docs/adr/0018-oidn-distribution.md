# ADR-0018: Bundle Only the CPU Build of OIDN; Let Users Add GPU Modules Manually

- Status: Accepted (policy only; bundling and GUI guidance will be implemented when building the distribution package)
- Date: 2026-11-06

## Context

Two decisions carried over from M4: how to distribute OIDN dynamic libraries, and when to decide Verion's own license (ADR-0004).

## Findings

Primary sources are the official OIDN repository (`README`, `LICENSE.txt`, and `third-party-programs.txt`, retrieved 2026-11-06):

- OIDN itself is Apache 2.0, permitting commercial redistribution (satisfying `AGENTS.md`).
- Third-party components listed are oneTBB (Apache 2.0), CUTLASS (BSD-3), and LLVM / DPC++ (Apache 2.0 with LLVM Exception). PyTorch, `pytorch-msssim`, and Catch2 are listed for training and testing only.
- Verion loads OIDN dynamically at runtime via `libloading` without linking against it, so OIDN does not constrain Verion's license choice.
- **Unverified**: Redistribution terms for vendor runtimes shipped with GPU modules (such as CUDA), and how the provenance of pretrained weights is documented in official binary releases.

## Decision

- Bundle **only the CPU build** of OIDN, unmodified from official binaries, alongside the Apache 2.0 `LICENSE.txt` and `third-party-programs.txt` (covering oneTBB and others) in the release license directory.
- Do not bundle GPU modules (CUDA, etc.). Allow users to install them manually and provide guidance in GUI tools such as the Viewer (setup instructions and path configuration for `VERION_OIDN_LIB`). This keeps vendor runtime redistribution terms out of our distribution.
- The speed difference is small (denoising 16 spp Cornell Box took 0.34 s on CPU vs. 0.15 s on CUDA in M4), so CPU alone suffices for default usage.
- Keep existing runtime loading behavior (`VERION_OIDN_LIB` override plus default search paths).
- Decide Verion's own license (ADR-0004) **before the first external release** (whether binary or source). Because we do not use the NVIDIA SDK that ADR-0004 was waiting on, OIDN is no longer a gating factor; licensing remains deferred until then.

## Consequences

- Release checklist: record the official CPU OIDN binary, its license documents, and version number, and verify compliance with Apache 2.0 notice preservation.
- Schedule the GPU module setup flow and verification (already verified on Windows CUDA in M4) when defining the distribution package.
- If we later choose to bundle GPU modules, verify vendor runtime redistribution terms from primary sources and amend this ADR.

## Addendum (2026-11-06, M6 Distribution — Approved by User)

Do not bundle OIDN in the Blender add-on. Blender already ships its own OIDN (CPU plus the platform GPU module: Metal on macOS, CUDA/HIP/etc. on Windows and Linux), so the add-on passes Blender's library path via `verion.set_oidn_library` (`native.py`; search order: `VERION_OIDN_LIB`, Blender's bundled library, system defaults).

- Because nothing is redistributed, the add-on zip does not need OIDN license files (they ship with Blender).
- Manual GPU installation and GUI setup guidance are no longer needed for Blender; the denoiser Device selector (CPU / Metal / CUDA / HIP) serves as the user entry point.
- Standalone distributions outside Blender (`render-cli`, Viewer) still bundle the CPU build per the main body of this ADR, with procedures and documentation created at packaging time.
