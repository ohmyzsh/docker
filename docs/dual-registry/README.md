# Publishing to GHCR and Docker Hub

**The [uncapped 38-version run](04-validation.md#uncapped-publication-on-2026-12-17)
passed on the first attempt.** Publication took 19m 05s.
All 79 temporary names matched the 76 builder digests
on both registries. All 304 signature and attestation checks passed. The Docker Hub
account showed no measured quota debit. [Recovery and cross-ref serialization](04-validation.md#recovery-and-concurrency-on-2026-12-16)
also passed. Production still publishes directly to Docker Hub.

| Phase | Deliverable |
| --- | --- |
| [1. Proof of concept](01-proof-of-concept.md) | Choose a replication method using measured Docker Hub usage and signature verification |
| [2. GHCR publishing](02-ghcr.md) | Build and sign both image families on GHCR |
| [3. Docker Hub replication](03-replication.md) | Copy each completed image immediately in the same workflow run |
| [4. Validation and documentation](04-validation.md) | Confirm full coverage, quota usage and verification on both registries |

## Agreed design

Build once with the pinned `docker/github-builder` reusable workflow. Publish to public GHCR
packages and use `regctl` to copy each finished index by digest to Docker Hub. Start each copy as
soon as its build finishes. OMZ builds use their matching GHCR Zsh image and can overlap with
Docker Hub copies. Keep Docker Hub publishing active during migration by rolling out phases 2
and 3 together.

| Docker Hub | GHCR | Current full rebuild |
| --- | --- | --- |
| `ohmyzsh/zsh` | `ghcr.io/ohmyzsh/zsh` | 38 versions plus the stable `latest` alias |
| `ohmyzsh/ohmyzsh` | `ghcr.io/ohmyzsh/ohmyzsh` | 38 `master-zsh<version>` tags plus `master` and `latest` |

- Keep the solution free and independent of Docker sponsorship.
- Publish in one run with no scheduled batches, deliberate delays, custom retries, persistent queue
  or production quota logic. Let failures surface in Actions for normal reruns.
- Preserve both Linux architectures, index digests, SBOMs, provenance, verifiable builder
  signatures, signed cache, event scopes and existing aliases. Pull requests publish nothing.
- Demonstrate consumption below 200 units of the observed hourly account quota. Measure this
  during validation only. The number of HTTP requests and the quota debit can differ.

## Where to resume

Follow the [phase 4 checklist](04-validation.md) for the remaining production checks.
[main.yml](../../.github/workflows/main.yml) owns the matrices and
[build-image.yml](../../.github/workflows/build-image.yml) pins the builder. The
[CI guide](../ci-workflow.md) covers verification, safe reruns and isolated testing.
The temporary workflows omit Docker Hub description updates. Verify those updates
after the first production run.
