# Phase 1 — Measure replication and verify signatures

[Plan](README.md) · [Next phase](02-ghcr.md)

Determine whether a complete rebuild can publish to both registries immediately within the free
Docker Hub quota. The replication method is still open.

## Evidence

In the [December 9 run](https://github.com/ohmyzsh/docker/actions/runs/48258648199), a
[Zsh build](https://github.com/ohmyzsh/docker/actions/runs/48258648199/job/148156258370)
received HTTP 429 on a destination manifest HEAD during push. The response identified
`ohmyzshbot` and reported `ratelimit-limit: 200;w=3600` and `ratelimit-remaining: 0;w=3600`.
A [finalize job](https://github.com/ohmyzsh/docker/actions/runs/48258648199/job/148156671213)
also failed on a manifest HEAD. Docker's [published pull limits](https://docs.docker.com/docker-hub/usage/)
use a different window. The failed HEAD alone does not establish which operations debit the quota.

## Experiment

- [ ] Use a trusted manual test run with isolated test tags. Leave production tags and README
      descriptions untouched. Record the commit, tool versions, run URL and starting quota.
- [ ] Build Zsh `master`, `5.9.2` and `4.3.11` and their matching OMZ `master` images on GHCR
      with the pinned builder. Include both platforms, SBOMs, provenance and signing. Exercise
      the three stable aliases using temporary names.
- [ ] Try [regctl image copy](https://regclient.org/cli/regctl/image/copy/) first. Use the
      completed GHCR index digest and inspect the actual signature and referrer layout.

```sh
regctl image copy --referrers --digest-tags \
  "${GHCR_IMAGE}@${INDEX_DIGEST}" "${HUB_IMAGE}:${TEST_TAG}"
```

- [ ] Capture sanitized per-operation request counts and quota headers before and after each
      copy, including aliases. Separate manifest reads, writes, blob operations, signatures and
      verification. Distinguish the username's hourly counter from short IP-based windows.
      Avoid concurrent bot activity and window boundaries when estimating cost.
- [ ] Compare both index digests and child descriptors, including Linux amd64 and arm64. Verify
      the actual signed attestation manifests on both registries using the pinned builder's
      Cosign identity and issuer. Confirm SBOM and provenance contents are accessible.
- [ ] If the first approach is too expensive, test [blob copy](https://regclient.org/cli/regctl/blob/copy/)
      and [manifest put](https://regclient.org/cli/regctl/manifest/put/). Copy blobs first, then
      original child manifest bytes, then the index. Preserve media types and copy all signature
      artifacts and referrers. Measure again with fresh test references.

## Decision record

| Method and run | Six image copies | Aliases and overhead | Projected full quota debit | Digests and signatures |
| --- | --- | --- | --- | --- |
| Recursive copy | Pending | Pending | Pending | Pending |
| Direct writes if needed | — | — | — | — |

Estimate 38 times the measured cost of a Zsh and OMZ pair plus aliases and any other account
usage in the publishing run. Include a cold-cache case and account for shared layers. At 76
indexes even five destination checks apiece would be 380 checks, but the quota impact must be
measured. Record raw requests separately. Missing counters mean the estimate is inconclusive.

**Exit criterion** — Select the simplest verified method projected below 200 with headroom.
Record the method and evidence here. If neither qualifies, revisit the copy operations before
switching production. Phase 4 confirms the estimate at full scale.
