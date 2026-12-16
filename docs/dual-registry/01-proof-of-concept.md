# Phase 1 — Measure replication and verify signatures

[Plan](README.md) · [Next phase](02-ghcr.md)

**Selected method** — Use `regctl image copy --referrers --digest-tags` by index digest, then
`regctl manifest put` with the original index bytes and media type for aliases. Keep the
verification reads in validation. Confirm the full matrix in [phase 4](04-validation.md).

## Evidence

In the [December 9 run](https://github.com/ohmyzsh/docker/actions/runs/48258648199), a
[Zsh build](https://github.com/ohmyzsh/docker/actions/runs/48258648199/job/148156258370)
received HTTP 429 on a destination manifest HEAD during push. The response identified
`ohmyzshbot` and reported `ratelimit-limit: 200;w=3600` and `ratelimit-remaining: 0;w=3600`.
A [finalize job](https://github.com/ohmyzsh/docker/actions/runs/48258648199/job/148156671213)
also failed on a manifest HEAD. Docker's [published pull limits](https://docs.docker.com/docker-hub/usage/)
use a different window. The failed HEAD alone does not establish which operations debit the quota.

## Experiment

- [x] Use a trusted manual test run with isolated test tags. Leave production tags and README
      descriptions untouched. Record the commit, tool versions, run URL and starting quota.
- [x] Build Zsh `master`, `5.9.2` and `4.3.11` and their matching OMZ `master` images on GHCR
      with the pinned builder. Include both platforms, SBOMs, provenance and signing. Exercise
      the three stable aliases using temporary names.
- [x] Try [regctl image copy](https://regclient.org/cli/regctl/image/copy/) first. Use the
      completed GHCR index digest and inspect the actual signature and referrer layout.

```sh
regctl image copy --referrers --digest-tags \
  "${GHCR_IMAGE}@${INDEX_DIGEST}" "${HUB_IMAGE}:${TEST_TAG}"
```

- [x] Capture sanitized per-operation request counts and quota headers before and after each
      copy, including aliases. Separate manifest reads, writes, blob operations, signatures and
      verification. Distinguish the username's hourly counter from short IP-based windows.
      Avoid concurrent bot activity and window boundaries when estimating cost.
- [x] Compare both index digests and child descriptors, including Linux amd64 and arm64. Verify
      the actual signed attestation manifests on both registries using the pinned builder's
      Cosign identity and issuer. Confirm SBOM and provenance contents are accessible.

Direct blob and manifest writes were unnecessary because recursive copy met the exit criterion.

## Decision record

| Method and run | Six image copies | Aliases and overhead | Projected full quota debit | Digests and signatures |
| --- | --- | --- | --- | --- |
| [Recursive copy](https://github.com/ohmyzsh/docker/actions/runs/49885140641/job/153730992101) | 412 requests, 0 units | 9 alias requests, 0 units | 0 of 200 for publication | All six indexes and 12 signed attestations matched |

The hourly account counter stayed at **200 of 200** through every copy and alias. The
projection is 38 pairs × 0 units + 0 for the three aliases. GHCR builds use no bot credentials.
The existing README updates use the separate Hub web API and were excluded. The estimate
assumes no other bot use and applies to fresh index digests. Phase 4 must check overwrites of
existing tags, concurrent copies and short rate limits at full scale.

**Verification consumed 17 units** across three pairs, leaving 183. Scaling that whole check
linearly would cost about 215 units including repeated alias checks. Avoid running it under
the publishing account for every version in normal CI.

## Experiment log

The manual workflow lives only on `cs-dual-registry-poc`. The [first run](https://github.com/ohmyzsh/docker/actions/runs/49882842297)
was cancelled to pick up [main at dfb8825](https://github.com/ohmyzsh/docker/commit/dfb88251d83cac041fb98a5bf25b693a6af85341).
The [GHCR build](https://github.com/ohmyzsh/docker/actions/runs/49882974563) uses
[cbcbcea](https://github.com/ohmyzsh/docker/blob/cbcbcea09210ceac9d08071a4909f47681f43bf9/.github/workflows/main.yml)
with `docker/github-builder` v1.21.0. Both repositories use `poc-49882974563-<zsh-version>`
on GHCR. Each OMZ build uses the matching run-specific Zsh tag.

The measurement job resolves each source tag once, hashes the original index bytes and copies
by digest. It writes aliases from those same bytes. Each quota probe is an authenticated
manifest HEAD on Docker Hub's existing `ohmyzsh/zsh:5.9.2`. Only responses identifying the
bot and the hourly window count toward the estimate. The job reports separate request counts
for probes, copies, aliases and subsequent verification. It discards raw traces.

On 2026-12-16 the [OMZ 5.9.2 amd64 push](https://github.com/ohmyzsh/docker/actions/runs/49882974563/job/153726413747)
received HTTP 403 on a GHCR manifest PUT. Rerunning the failed job on the same commit succeeded.
The cause remains unknown. No other repository publishing run was active during measurement.

The [measurement workflow](https://github.com/ohmyzsh/docker/blob/2f073b9e4f3a7b93bdb86678962a57b1897696f4/.github/workflows/main.yml)
and [script](https://github.com/ohmyzsh/docker/blob/2f073b9e4f3a7b93bdb86678962a57b1897696f4/.github/scripts/measure.py)
at `2f073b9` used checksum-verified regctl v0.12.0 and Cosign v3.1.6. Docker Hub tags used
`poc-49885140641-<zsh-version>` and `poc-49885140641-<alias>-alias`. No production tags or
descriptions changed.

### Request counts

Counts cover Docker Hub registry and token endpoints during each command, including authentication
challenges. They exclude Docker login, CDN redirects and GHCR traffic. Digest prefixes below
identify the byte-identical indexes on both registries.

| Zsh version | Zsh digest prefix | Zsh requests | OMZ digest prefix | OMZ requests | Hourly units |
| --- | --- | ---: | --- | ---: | ---: |
| master | `479776b315ef` | 62 | `6a0571853c43` | 78 | 0 |
| 5.9.2 | `cbea29b80160` | 62 | `b53eb4e8c975` | 74 | 0 |
| 4.3.11 | `f6398d7a4063` | 62 | `e280f8f7ed82` | 74 | 0 |

- The six copies made 42 manifest HEADs and 42 PUTs, including 12 of each for signatures.
  All 42 HEADs returned 404 with 200 hourly units remaining. There were 114 blob HEADs
  (16 hits, 98 misses), 98 upload POSTs, 98 blob PUTs, 6 initial challenges and 12 token GETs.
  Each alias needed one challenged PUT, one token GET and one successful PUT.
- The first pair needed 140 requests. Subsequent pairs reused two more blobs and needed 136.
  That gives 5,181 requests for one first pair, 37 subsequent pairs and three aliases.
  Even the first pair reused four blobs. With every blob missing, two additional upload
  requests per hit give an estimated 148 requests per pair, or 5,633 including aliases.
  Uploads showed a separate 60-second window. Neither these counters nor IP-based limits
  were counted against the bot's `200;w=3600` window.
- The 18 probes added 54 requests. Verification added 303 requests across index reads (27),
  signature discovery (72), attestation contents (108) and Cosign (96). The hourly counter
  decreased only during verification.

### Integrity checks

Each index included Linux amd64 and arm64 manifests and one attestation manifest per platform.
Each attestation had one `application/vnd.dev.sigstore.bundle.v0.3+json` referrer.
The script compared index bytes, checked the referrer and signature blob digests, and retrieved
both SPDX and SLSA provenance statements on each registry. Each statement named the matching
platform manifest digest. All 24 Cosign checks passed with `--experimental-oci11`, issuer
`https://token.actions.githubusercontent.com` and the exact workflow identity
`https://github.com/docker/github-builder/.github/workflows/bake.yml@484676bccc2a2e573625b1b506d935e1224ee334`.
