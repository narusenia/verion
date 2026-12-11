# Verion — Agent Guide

Verion is a GPU rendering suite written in Rust for Blender, Cinema 4D, and Maya. Its core is **Art-Directable Physical Rendering**: a physically based GPU path tracer (**Verion**, Metal & Vulkan) paired with a real-time hybrid dynamic GI engine (**Aerion**, Metal), unified by a shared scene graph, Slang shader codebase, and continuous Stylized PBR / Hybrid NPR pipeline. Personal research project; the license is undecided ([ADR-0004](docs/adr/0004-positioning-and-license-deferral.md)).

## Where Things Are

- Documentation index: `docs/README.md`
- Reference manuals: `docs/reference/` (`architecture.md`, `materials.md`, `stylization.md`, `camera-and-postprocess.md`, `aerion.md`, `tools-and-api.md`)
- Technical guide: `docs/guide/rendering-techniques.md`
- Specifications: `docs/specifications/` (`architecture.md`, `gltf-stylization-extension.md`, JSON schema)
- Requirements: `docs/requirements/` (`REQ-{SCOPE}-{SEQ}`; start at `overview.md`)
- Implementation plans: `docs/implementation/roadmap.md`, `docs/implementation/M{n}-*/README.md`, and `docs/implementation/aerion/`
- Architecture decisions: `docs/adr/` (`0000`–`0029`)

## Commands

- `mise run check` — canonical verification (`fmt` + `clippy` + `deny` + `test`). CI and the pre-commit hook run the same tasks.
- `mise run fmt:fix` — apply `rustfmt` formatting
- `mise run shaders:check` — verify compiled MSL / SPIR-V shaders and `sources.cksum` match `shaders/*.slang`
- `mise run test:gpu` — GPU tests of the Vulkan backend (needs a Vulkan ray tracing GPU; not run in CI)
- `mise run bench` — run Metal path tracer benchmarks
- `mise run hooks:install` — install lefthook hooks

## Rules

- **Crate dependencies** follow `docs/specifications/architecture.md`. GPU-independent crates (`verion-scene`, `verion-stylization`, `verion-denoise`, `verion-render-io`, `verion-gpu`, `aerion-core`) must not depend on a GPU API.
- **Backends**: Metal first, Vulkan second ([ADR-0001](docs/adr/0001-metal-first.md)). Shaders are written once in Slang ([ADR-0002](docs/adr/0002-slang-single-shader-source.md)) and compiled via `scripts/shaders.sh` and `scripts/aerion_shaders.sh`. Always run `mise run shaders:check` after shader edits.
- **Physical vs non-physical**: Reference mode must bypass Stylization and every AI approximation. Mark non-physical output in metadata.
- **Dependencies** must allow commercial redistribution. Check license terms before adding any dependency, and run `mise run deny`.
- **No new tools or packages** without the maintainer asking for them.
- **Plan status** lives only in the table of each milestone `README.md`. Do not move files to express status.
- **Language**: all documentation (reference manuals, specifications, requirements, plans, ADRs, README), code, comments, and commit messages are written in English.
- **Commits**: one logical unit per commit, single-line English message with a conventional prefix (`feat:` `fix:` `refactor:` `docs:` `test:` `chore:` `perf:` `ci:`), no task IDs.
- **Docs consistency**: when finishing a piece of work, check whether it affects `docs/reference/`, `docs/specifications/`, `docs/requirements/`, or `docs/implementation/`, and ask the user whether to update them.
