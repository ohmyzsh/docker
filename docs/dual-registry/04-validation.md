# Phase 4 — Validate the full run and document publication

[Plan](README.md) · [Previous phase](03-replication.md)

## Before the full run

- [x] Run `docker buildx bake --print zsh` and `docker buildx bake --print ohmyzsh`.
      Also exercise the linked PR base and a GHCR publishing base.
- [x] Run `actionlint` on all changed workflows, including the local reusable workflow.
- [ ] Confirm a PR builds the three representative versions without publishing images or
      descriptions. Check release-only and empty historical matrices for correct skip behavior.
- [ ] Confirm a copy failure prevents the README update and a normal rerun can finish the copy.

## Full publication

- [ ] Run one trusted `workflow_dispatch` at the intended revision. Record the run link, commit,
      source matrices, time from each build to its copy, and time of the last Docker Hub push.
- [ ] Measure the bot's hourly quota debit and raw request count during validation. Include
      alias operations and any normal publishing checks. Track audit traffic separately.
      Confirm the run stays below 200 quota units without throttling or 429s. Account for any
      window rollover. Remove temporary instrumentation from production.
- [ ] Derive expected tags from the run's matrices. With 38 versions and no historical OMZ
      releases, expect 76 indexes and 79 tag names across the two repositories per registry.
      Confirm Zsh `latest` and OMZ `master` and `latest` resolve to the stable pair.
- [ ] Verify anonymous pulls of the production tags on both registries.
- [ ] Compare each tag with its expected build digest on both registries. Verify both Linux
      platforms, SBOMs, provenance and signed attestation manifests.
- [ ] Confirm Docker Hub descriptions update after successful publication.

## Documentation and sign-off

- [ ] Update [the CI guide](../ci-workflow.md), [agent guidance](../../AGENTS.md) and the
      [Zsh](../../zsh/README.md) and [OMZ](../../ohmyzsh/README.md) descriptions. Cover public
      pull examples, tag parity, the actual builder pin, permissions, verification and reruns.
- [ ] Record the results below. If the quota or integrity checks fail, return to phase 1
      with the measured breakdown. Keep the existing production path available until validated.

| Evidence | Result |
| --- | --- |
| Full run and revision | Pending |
| Quota debit, request count and window | Pending |
| Build-to-copy timing | Pending |
| Tag, digest and platform coverage | Pending |
| Signature, SBOM and provenance verification | Pending |
