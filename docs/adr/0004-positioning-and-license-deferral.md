# ADR-0004: Start as a Personal Research Project and Defer Licensing

- Status: Accepted
- Date: 2026-11-04

## Context

The early architecture draft proposed benchmarking against Octane, but both the target audience and license were undecided.

## Decision

- Start as a personal research and development project, keeping external distribution as a product (leaning toward open-core) in view. Unrelated to employer work.
- Defer choosing a license for Verion itself until around M4, once redistribution terms for dependencies such as the NVIDIA SDK are clear.
- Until then, restrict dependencies to licenses permitting commercial redistribution and verify them with `cargo-deny`.
- Do not add license headers to source files.

## Consequences

- The open-core boundary (which parts are open vs. proprietary) remains undecided and is tracked as an open question in `overview.md`.
- The decision deadline is moved to "before the first external release" (2026-11-06, ADR-0018). Because no NVIDIA SDK is used, there is no longer a reason to wait until around M4.
