# Phase 3 — Copy each completed image to Docker Hub

[Plan](README.md) · [Previous phase](02-ghcr.md) · [Next phase](04-validation.md)

Use the method selected in phase 1. The copy must start as soon as its GHCR index is ready,
without waiting for unrelated versions.

- [x] Add a local reusable workflow such as `.github/workflows/build-image.yml` to pair
      each build with its copy. Keep the matrix in the caller. Consume each build's digest
      inside its own invocation so a matrix-wide output cannot overwrite individual digests.
- [x] For each Zsh version, make both its Docker Hub copy and corresponding OMZ build depend
      on the successful GHCR Zsh build. Make the OMZ copy depend on the GHCR OMZ build.
      A caller waiting for the entire Zsh wrapper would also wait for replication. Keep these
      dependencies inside the per-version workflow to allow overlap.
- [x] Keep release-only OMZ publication independent of rebuilding Zsh. Preserve historical
      OMZ tag ordering. Skip all copy jobs on PRs.
- [x] Pin the tested `regctl` version and verify its installation. Pass only required credentials
      to each job. Limit Docker Hub credentials to trusted copy and README jobs. Pass inputs
      through environment variables and use `set -euo pipefail` in shell steps.
- [x] Copy by source index digest and publish aliases from the same index bytes. Preserve
      all child manifests, attestations and signatures. Add `.github/scripts/replicate-image.sh`
      only if the chosen method warrants a separate script.
- [x] Keep existing concurrency safeguards. Fail visibly on any missing copy or alias. Use
      normal Actions reruns. Update Docker Hub descriptions only after every required copy succeeds.

## Dependencies within one version

```text
Zsh on GHCR ──┬──> Zsh on Docker Hub
              └──> OMZ on GHCR ──> OMZ on Docker Hub
```

**Exit criterion** — A representative run shows copies starting immediately after their own
builds, independent of other versions. Both registries have identical digests and signatures
verify. No custom waiting, retries, quota checks or separate publication run are introduced.

## Local evidence on 2026-12-16

[The per-version workflow](../../.github/workflows/build-image.yml) passes the builder's
`digest` and `meta-json` outputs to [the copy script](../../.github/scripts/replicate-image.sh).
The script checks the number of distinct tags before pushing. It copies the first tag
recursively and writes any aliases from the digest-checked GHCR index bytes.

- Both workflows passed `actionlint`. Local condition simulations covered PRs, pushes,
  manual runs, release-only runs, skipped jobs, cancellation and publication failures.
- With checksum-verified regctl v0.12.0, the script copied the public phase 1 Zsh 5.9.2
  and matching OMZ indexes into local OCI directories. The test supplied the expected
  stable tag metadata and redirected destination writes to disk. All five tag names
  resolved to their respective source digest.
- Cosign v3.1.6 verified all four copied signature bundles against the pinned builder
  identity and GitHub OIDC issuer. Both platforms in each image had SPDX and SLSA
  statements naming their platform digest.
- Simulated missing or invalid tags, missing and mismatched digests, failed recursive
  copies and failed alias writes all produced a nonzero exit status.

**Live evidence pending.** Record the representative Actions run, per-version timing,
Docker Hub digests and signature checks here. The local test made no registry writes.
