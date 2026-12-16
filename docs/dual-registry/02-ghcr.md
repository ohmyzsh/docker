# Phase 2 — Build and sign on GHCR

[Plan](README.md) · [Previous phase](01-proof-of-concept.md) · [Next phase](03-replication.md)

**Implemented alongside [phase 3](03-replication.md).** Validate GHCR publication and
Docker Hub replication together before rollout.

- [x] Confirm the organization allows package creation and the workflow repository has write
      access to any existing packages. Use the built-in `GITHUB_TOKEN` with `packages: write`
      for publishing only. Preserve `contents: read` and signing permissions where needed.
- [x] Link both GHCR packages to `ohmyzsh/docker`, make them public and confirm anonymous access.
- [x] Keep shared image names in `prepare` outputs. Supply GHCR credentials to the pinned
      builder on publishing events. Reserve Docker Hub credentials for copying and README
      updates. Check that public build dependencies still resolve on clean runners.
- [x] Preserve the builder's Git context, one Bake target per call, native platform distribution,
      signing, SBOMs, provenance and existing cache scopes. Keep tags in `meta-images` and
      `meta-tags`. Expose the resulting index digest to the corresponding copy job.
- [x] Resolve OMZ publishing builds from the matching GHCR Zsh digest when available.
      Release-only events use the existing stable GHCR Zsh image. Keep PRs on `LINK_ZSH=true`
      with a matching familiar base name, no publication credentials and no pushes.
- [x] Retain the current event matrices, fork guard, concurrency controls and ordering of
      historical OMZ builds. SHA-pin any new external actions with version comments.

**Exit criterion met for the representative run.** All three pairs used matching bases.
The stable aliases matched their indexes under temporary names. PR validation passed
without registry write access.

## Evidence on 2026-12-16

- The [phase 1 run](https://github.com/ohmyzsh/docker/actions/runs/49882974563) successfully
  wrote both packages using this repository's `GITHUB_TOKEN`. Both Dockerfiles already set
  `org.opencontainers.image.source` to `https://github.com/ohmyzsh/docker`.
- Both public packages, [Zsh](https://github.com/ohmyzsh/docker/pkgs/container/zsh) and
  [Oh My Zsh](https://github.com/ohmyzsh/docker/pkgs/container/ohmyzsh), link to `ohmyzsh/docker`.
  The maintainer confirmed Actions Write access for this repository on both packages.
- Using an empty Docker configuration, Buildx retrieved all six phase 1 indexes anonymously
  for `poc-49882974563-{master,5.9.2,4.3.11}`. Each listed Linux amd64 and arm64 and matched
  the digest prefix recorded in [phase 1](01-proof-of-concept.md).
- With an empty Docker configuration, Buildx resolved the pinned Debian base,
  `moby/buildkit:v0.35.1` and `docker/buildkit-syft-scanner:1.13.0`.
- Both workflows passed `actionlint`. Local matrix checks covered all four triggers with a
  simulated upstream tag list. Bake resolved linked PR bases and GHCR digest references for
  `master`, `5.9.2` and `4.3.11`, plus the stable GHCR tag for historical builds.
- [PR #38 validation](https://github.com/ohmyzsh/docker/actions/runs/49890212907) passed at
  `6dc8d22`. All three pairs built, with 31 successful jobs and nine skipped jobs covering
  publication, copies and README updates.
- The [isolated publishing run](https://github.com/ohmyzsh/docker/actions/runs/49890944177)
  built both architectures for each pair. The six OMZ platform logs referenced their matching
  GHCR Zsh index by digest. See [replication evidence](03-replication.md) for timings.
