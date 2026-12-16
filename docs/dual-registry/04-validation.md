# Phase 4 — Validate the full run and document publication

[Plan](README.md) · [Previous phase](03-replication.md)

## Before the full run

- [x] Run `docker buildx bake --print zsh` and `docker buildx bake --print ohmyzsh`.
      Also exercise the linked PR base and a GHCR publishing base.
- [x] Run `actionlint` on all changed workflows, including the local reusable workflow.
- [x] [PR #38](https://github.com/ohmyzsh/docker/actions/runs/49890212907) built all three
      representative pairs without publishing images or descriptions.
- [x] Simulate release-only and empty historical matrices locally to check skip behavior.
- [ ] Confirm a copy failure prevents the README update and a normal rerun can finish the copy.

## Isolated full-matrix attempt on 2026-12-16

[Run 49893218036](https://github.com/ohmyzsh/docker/actions/runs/49893218036) used
[34c84c5](https://github.com/ohmyzsh/docker/commit/34c84c5) on `cs-dual-registry-test`.
It selected all 38 Zsh versions from PR #38 with OMZ master, prefixed tags with
`test-49893218036-` and omitted Docker Hub description updates.

**Blocked during dependency resolution.** Three pairs and standalone Zsh 5.8.1
reached both registries. Of the 35 failed jobs, 34 failed in dependency signature
checks and one in Buildx setup. Docker Hub's token endpoint returned
[401](https://github.com/ohmyzsh/docker/actions/runs/49893218036/job/153765018608)
and [429](https://github.com/ohmyzsh/docker/actions/runs/49893218036/job/153768147340)
for BuildKit. The pinned builder checks dependencies before registry login.
A failed-job rerun and a [focused 5.8 retry](https://github.com/ohmyzsh/docker/actions/runs/49893218036/job/153773802010)
made no further progress. The first attempt logged 20 HTTP 401 responses to token GETs,
14 HTTP 429 responses to token POSTs and one Docker authentication error during Buildx setup.

The failures from 20:16 to 20:28 UTC match a [concurrent report from another repository](https://github.com/elitea-ng/elitea-platform/issues/4000)
and the [Docker download incident GitHub posted at 21:05 UTC](https://www.githubstatus.com/incidents/d3qyz0m9fr1n).
This points to Docker Hub authentication on hosted runners. The precise upstream trigger
has not been established. At 21:39 UTC a [credential-free diagnostic](https://github.com/ohmyzsh/docker/actions/runs/49911390891)
on the same Ubuntu 26.04 runner image revision received HTTP 200 and resolved the same
BuildKit index as a local anonymous check (`sha256:baf6138eb8c37644800c7c913fba051e840ebb9ba13eaf92d92ef9a1712d0b4c`).
One successful runner does not establish recovery across all regions.

The seven copies and three alias writes made 343 Docker Hub requests. The 14 quota
probes added 42 requests. All account readings stayed at 183 of 200 between 20:11:19
and 20:16:42 UTC. No copy returned a 429. This sample cannot establish the full cost.

| Version | Image | Build finished UTC | Copy started UTC | Copy command finished UTC | Hub requests | Index prefix |
| --- | --- | --- | --- | --- | ---: | --- |
| 5.9.1 | zsh | 20:11:09 | 20:11:12 | 20:11:26 | 34 | `a22245473c4f` |
| 5.9.2 | zsh | 20:11:21 | 20:11:24 | 20:11:41 | 37 | `7ec6553da738` |
| master | zsh | 20:11:23 | 20:11:27 | 20:11:42 | 34 | `46ef0b99d5ae` |
| master | omz | 20:13:50 | 20:13:59 | 20:14:20 | 62 | `9e9ad59d027c` |
| 5.9.1 | omz | 20:13:52 | 20:13:55 | 20:14:16 | 74 | `7ce5d2e03e0d` |
| 5.9.2 | omz | 20:16:08 | 20:16:11 | 20:16:36 | 68 | `5ea1f998b3ae` |
| 5.8.1 | zsh | 20:16:26 | 20:16:29 | 20:16:42 | 34 | `6895eda1c759` |

The workflow skipped verification because publication failed. A separate anonymous
check of the completed subset matched all ten tag names to the builder digests on
both registries. Both platforms had SPDX and SLSA statements, and all 28 Cosign
checks passed. Resume with failed jobs once BuildKit resolves on hosted runners.
Keep full-matrix sign-off pending until all 76 indexes and 79 names are verified.

## Follow-up checks

The concurrency and rerun safeguards were added after these test runs. Local OCI tests
with regctl v0.12.0 confirmed a matching digest allows a copy and stale or missing tags
stop the script before any Docker Hub writes. The stable Zsh test tag and its alias resolved to
the same digest on GHCR. The CI guide’s verification example passed with
`ohmyzsh/zsh:test-49893218036-5.9.2`, including four Cosign checks.

- [ ] Exercise the shared publishing concurrency group and copy-only rerun guard on the
      revised workflow with isolated tags. Re-running the older test SHA will use its
      original workflow and script.
- [ ] Before enabling historical releases, prevent upstream release aliases from replacing
      stable or combined tags and check for collisions after tag normalization.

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

- [x] Update [the CI guide](../ci-workflow.md), [agent guidance](../../AGENTS.md) and the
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
