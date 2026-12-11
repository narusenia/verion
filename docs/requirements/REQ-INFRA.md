# INFRA Requirements (Infrastructure)

## REQ-INFRA-001: Cargo Workspace and Crate Layout

| Field | Value |
|-------|-------|
| ID | REQ-INFRA-001 |
| Priority | Must |
| Status | Draft |

### Description

Organize the repository as a Cargo workspace monorepo of `verion-`-prefixed crates following [architecture.md](../specifications/architecture.md), keeping GPU API abstractions minimal.

### Acceptance Criteria

- [ ] Define crate dependency directions in `docs/specifications/architecture.md`
- [ ] GPU-independent crates (`scene`, `material`, etc.) have no GPU API dependencies

### Dependencies

None

## REQ-INFRA-002: CI

| Field | Value |
|-------|-------|
| ID | REQ-INFRA-002 |
| Priority | Should |
| Status | Draft |

### Description

Run builds, lints, and GPU-independent tests in CI. Decide the execution environment for GPU tests and benchmarks (e.g., self-hosted runners) during M1.

### Acceptance Criteria

- [ ] Builds pass on macOS and Windows

### Dependencies

None

## REQ-INFRA-003: Licensing Policy and Dependency Auditing

| Field | Value |
|-------|-------|
| ID | REQ-INFRA-003 |
| Priority | Must |
| Status | Draft |

### Description

Verion's own license is deferred until around M4 (leaning open-core; ADR-0004). Until then, restrict dependencies to licenses allowing commercial redistribution and verify them with `cargo-deny`. Review redistribution terms individually when introducing NVIDIA SDKs, Slang, denoisers, USD, or DCC SDKs.

### Acceptance Criteria

- [ ] Define allowed licenses in `deny.toml` and enforce them in CI
- [ ] Record redistribution term reviews whenever adding a new dependency

### Dependencies

None

## REQ-INFRA-004: Documentation Layout and Status Tracking

| Field | Value |
|-------|-------|
| ID | REQ-INFRA-004 |
| Priority | Must |
| Status | Draft |

### Description

Organize documentation under `docs/requirements/`, `docs/specifications/`, `docs/implementation/`, and `docs/adr/`. Track task status solely in each milestone's `README.md` table rather than by moving files.

### Acceptance Criteria

- [ ] Document the structure in `AGENTS.md`

### Dependencies

None

## REQ-INFRA-005: Agent Conventions and Language Policy

| Field | Value |
|-------|-------|
| ID | REQ-INFRA-005 |
| Priority | Must |
| Status | Draft |

### Description

Requirements, plans, and ADRs follow the project documentation language policy; code, comments, commit messages, and README are in English. `AGENTS.md` is the canonical guide, and `CLAUDE.md` contains only `@AGENTS.md`.

### Acceptance Criteria

- [ ] Document in `AGENTS.md` the rule to check for documentation impact when finishing a piece of work

### Dependencies

- REQ-INFRA-004

## REQ-INFRA-007: Development Toolchain

| Field | Value |
|-------|-------|
| ID | REQ-INFRA-007 |
| Priority | Should |
| Status | Draft |

### Description

Manage tools and tasks with mise (following the same setup as seimei). `mise run check` is the canonical verification command, invoked identically by CI and the lefthook pre-commit hook.

### Acceptance Criteria

- [ ] Pin Rust, lefthook, jq, and cargo-deny in `mise.toml`
- [ ] Provide `fmt`, `clippy`, `deny`, `test`, `check`, and `hooks:install` tasks
- [ ] Add `deps` (crate dependency rules), `bench`, and `qa` tasks when their corresponding code lands

### Dependencies

- REQ-INFRA-001

## REQ-INFRA-006: Supported Platforms

| Field | Value |
|-------|-------|
| ID | REQ-INFRA-006 |
| Priority | Must |
| Status | Draft |

### Description

Primary targets are macOS (Apple Silicon M3 or later) and Windows (RTX). M1/M2 chips and Linux are initially out of scope.

### Acceptance Criteria

- [ ] Unsupported environments fail with an explicit error via capability detection

### Dependencies

- REQ-GPU-003
