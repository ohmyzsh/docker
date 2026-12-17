# Phase 4 — Validate the full run and document publication

[Plan](README.md) · [Previous phase](03-replication.md)

## Before the full run

- [x] Run `docker buildx bake --print zsh` and `docker buildx bake --print ohmyzsh`.
      Also exercise the linked PR base and a GHCR publishing base.
- [x] Run `actionlint` on all changed workflows, including the local reusable workflow.
- [x] [PR #38](https://github.com/ohmyzsh/docker/actions/runs/49890212907) built all three
      representative pairs without publishing images or descriptions.
- [x] Simulate release-only and empty historical matrices locally to check skip behavior.
- [x] Confirm a copy failure prevents the README update and a normal rerun can finish the copy.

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
checks passed. A fresh run was required to exercise the subsequent review fixes.

## Follow-up checks

The concurrency and rerun safeguards were added after these test runs. Local OCI tests
with regctl v0.12.0 confirmed a matching digest allows a copy and stale or missing tags
stop the script before any Docker Hub writes. The stable Zsh test tag and its alias resolved to
the same digest on GHCR. The CI guide’s verification example passed with
`ohmyzsh/zsh:test-49893218036-5.9.2`, including four Cosign checks.

- [x] Exercise the shared publishing concurrency group and copy-only rerun guard on the
      revised workflow with isolated tags. Re-running the older test SHA will use its
      original workflow and script.
- [ ] Before enabling historical releases, prevent upstream release aliases from replacing
      stable or combined tags and check for collisions after tag normalization.

## Recovery and concurrency on 2026-12-16

[PR validation](https://github.com/ohmyzsh/docker/actions/runs/49913758622) passed at
`90eb0f5`. The [isolated workflow](https://github.com/ohmyzsh/docker/commit/7dc0171e88b46b42a49519f5ac1804b762ec154c)
used the same concurrency expression, copy script and README condition. It used a separate
workflow name, run-specific tags and a marker in place of the Docker Hub description upload.

- [Attempt 1](https://github.com/ohmyzsh/docker/actions/runs/49913906926/attempts/1)
  published the 5.9.2 pair under `test-49913906926-`. After copying the OMZ index,
  [the wrapper](https://github.com/ohmyzsh/docker/actions/runs/49913906926/job/153837955961)
  returned 42 on the first alias write. The README marker and verification both skipped.
- The [read-only queue job](https://github.com/ohmyzsh/docker/actions/runs/49913914554/job/153838222786)
  on `cs-dual-registry-queue` remained pending during publication on `cs-dual-registry-test`.
  The failed copy ended at 21:57:34 UTC. The queue job ran from 21:57:37 to 21:57:41.
- A [failed-job rerun](https://github.com/ohmyzsh/docker/actions/runs/49913906926/job/153838835318)
  reused the original builds. The script rejected a synthetic all-zero digest against the
  live GHCR tag. With the original digest it checked all three OMZ tags, found the existing
  index on Docker Hub and wrote both aliases. The README marker passed.
  [Anonymous verification](https://github.com/ohmyzsh/docker/actions/runs/49913906926/job/153839068130)
  matched all five names and verified eight signatures and their SPDX and SLSA statements.

## Fresh isolated full matrix on 2026-12-16

[Run 49915306687](https://github.com/ohmyzsh/docker/actions/runs/49915306687) used
[7dc0171](https://github.com/ohmyzsh/docker/blob/7dc0171e88b46b42a49519f5ac1804b762ec154c/.github/workflows/main.yml)
on `cs-dual-registry-test`. It paired the 38 Zsh versions from `90eb0f5` with OMZ master,
selected stable Zsh 5.9.2 and omitted historical releases. All names, including aliases,
used the prefix `test-49915306687-`. The [per-image record](49915306687.csv) lists each
builder digest, first copy delay, job IDs, successful command completion and request count.

All 76 builds and 74 copies succeeded on the first attempt. Two OMZ jobs needed recovery.

- [5.9.2](https://github.com/ohmyzsh/docker/actions/runs/49915306687/job/153843109907)
  received HTTP 504 downloading regctl before login. The [rerun](https://github.com/ohmyzsh/docker/actions/runs/49915306687/job/153893025976)
  checked all three GHCR names, copied the index and finished the last alias PUT at 23:22:00 UTC.
- [5.6.1](https://github.com/ohmyzsh/docker/actions/runs/49915306687/job/153854129493)
  failed in the test counter when a trace entry lacked `resp-status`. The
  [rerun](https://github.com/ohmyzsh/docker/actions/runs/49915306687/job/153893104902)
  checked the GHCR tag and found all seven manifests on Docker Hub. It made no PUTs.

### Docker Hub measurements

The 76 successful copy jobs logged 4,635 registry and token requests including nine for
aliases. The 153 quota probes added 459 requests, including the opening probe on the failed
5.6.1 attempt. The failed trace did not yield a complete request count, so these numbers
exclude that interrupted copy's traffic. Docker login, CDN redirects and GHCR are excluded.

Every observed account sample showed 200 remaining of 200 (`w=3600`) from 22:01:59 to
23:22:00 UTC. The samples span more than one hourly window. No decrease or HTTP 429 was
observed in the recorded copy traffic. The exact window reset time was unavailable.
Verification ran anonymously after publication and used a separate request count.

### Integrity results

The anonymous audit logged 3,733 Docker Hub registry and token requests.
[5.7](https://github.com/ohmyzsh/docker/actions/runs/49915306687/job/153893396274) and
[5.0.0](https://github.com/ohmyzsh/docker/actions/runs/49915306687/job/153893403439)
received HTTP 504 during tool installation. Both passed on
[attempt 3](https://github.com/ohmyzsh/docker/actions/runs/49915306687/attempts/3)
without rebuilding or copying images. The run succeeded at 23:34:41 UTC.

All 79 names resolved to the expected builder digests on both registries.
Zsh `latest` and OMZ `master` and `latest` matched the respective 5.9.2 indexes under
temporary names. The [verifier](https://github.com/ohmyzsh/docker/blob/7dc0171e88b46b42a49519f5ac1804b762ec154c/.github/scripts/measure.py)
compared index bytes and signature referrer and blob descriptors. For each of 76 indexes,
two platforms and two registries, Cosign verified the attestation against the pinned
builder and GitHub OIDC issuer. All 304 checks found both SPDX and SLSA statements
naming the matching platform digest.

## Uncapped publication on 2026-12-17

[Run 50006117423](https://github.com/ohmyzsh/docker/actions/runs/50006117423) used
[0a84993](https://github.com/ohmyzsh/docker/commit/0a849931122df0ce21393b520e52bc5f6ad25df7)
on `cs-dual-registry-test`. It published the same 38 pairs under `test-50006117423-`
without a matrix cap. Anonymous verification still ran three pairs at a time.
The [per-image record](50006117423.csv) includes timings, job IDs and builder digests.

| First attempt | Three pairs at a time | Uncapped |
| --- | ---: | ---: |
| Publication duration | 81m 13s | 19m 05s |
| Peak distinct versions with running jobs | 3 | 20 |
| Peak concurrent copy jobs | 3 | 14 |
| Median build-to-copy delay | 3 s | 9.5 s |
| Longest build-to-copy delay | 23 s | 28 s |
| Successful copies | 74/76 | 76/76 |

Duration spans the first publishing job start through the last publishing job finish,
excluding preparation of the matrix, verification and reruns. Peaks use overlapping
job intervals from GitHub Actions. Publication ran from 08:02:34 to 08:21:39 UTC.
The last copy command finished at 08:21:36 UTC. Runner availability and cache state
can vary. This run also included bounded curl retries for tool downloads and handled
missing HTTP status fields in the test counter.

The 76 copies logged 4,554 Docker Hub requests including nine for aliases. The 152
probes added 456 requests. All 684 hourly account readings from 08:11:18 to 08:21:36
UTC showed 200 of 200 remaining. No copy logged HTTP 429 or a missing response status.

Anonymous verification logged 3,733 Docker Hub requests. All 79 names matched the
76 builder digests on both registries. All 304 signature checks passed, and both
SPDX and SLSA statements named the expected platform in every case. The workflow
finished at 08:30:59 UTC on its first attempt. No historical tags were selected.

## Publication checklist

- [x] Run one trusted `workflow_dispatch` at the intended revision. Record the run link, commit,
      source matrices, time from each build to its copy, and time of the last Docker Hub push.
- [x] Measure the bot's hourly quota debit and raw request count during validation. Include
      alias operations and any normal publishing checks. Track audit traffic separately.
      Confirm the run stays below 200 quota units without throttling or 429s. Account for any
      window rollover. Remove temporary instrumentation from production.
- [x] Derive expected tags from the run's matrices. With 38 versions and no historical OMZ
      releases, expect 76 indexes and 79 tag names across the two repositories per registry.
      Confirm Zsh `latest` and OMZ `master` and `latest` resolve to the stable pair.
- [ ] Verify anonymous pulls of the production tags on both registries.
- [x] Compare each tag with its expected build digest on both registries. Verify both Linux
      platforms, SBOMs, provenance and signed attestation manifests.
- [ ] Confirm Docker Hub descriptions update after successful publication.

## Documentation and sign-off

- [x] Update [the CI guide](../ci-workflow.md), [agent guidance](../../AGENTS.md) and the
      [Zsh](../../zsh/README.md) and [OMZ](../../ohmyzsh/README.md) descriptions. Cover public
      pull examples, tag parity, the actual builder pin, permissions, verification and reruns.
- [x] Record the results below. If the quota or integrity checks fail, return to phase 1
      with the measured breakdown. Keep the existing production path available until validated.

| Evidence | Result |
| --- | --- |
| Full run and revision | [50006117423](https://github.com/ohmyzsh/docker/actions/runs/50006117423) at `0a84993`, isolated tags only |
| Quota debit, request count and window | 0 observed debit, 4,554 copy requests plus 456 probe requests, 200 units per hour |
| Build-to-copy timing | 3–28 s, median 9.5 s. All 76 copies passed on the first attempt |
| Tag, digest and platform coverage | 79 names, 76 distinct indexes, Linux amd64 and arm64 on both registries |
| Signature, SBOM and provenance verification | 304 signatures, 304 SPDX statements and 304 SLSA statements passed |
