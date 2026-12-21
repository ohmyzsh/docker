# AGENTS.md

Guidance for AI coding agents working in this repository.

## What this repository is

This repository builds two public Linux amd64 and arm64 images on
[GHCR](https://github.com/ohmyzsh/docker/packages) and copies each signed index to
[Docker Hub](https://hub.docker.com/u/ohmyzsh). The deliverables are container images
and the CI that publishes them.

- **`ohmyzsh/zsh`** — Zsh compiled from source out of `zsh-users/zsh`, on `debian:trixie-slim`.
  Covers versions from `master` down to 4.3.10.
- **`ohmyzsh/ohmyzsh`** — Oh My Zsh installed on the corresponding Zsh image.

## Layout

| Path | Purpose |
| --- | --- |
| `zsh/Dockerfile` | Multi-stage source build; applies `zsh/patches/*.patch` |
| `ohmyzsh/Dockerfile` | `FROM ${ZSH_BASE_IMAGE}`, runs the OMZ installer |
| `docker-bake.hcl` | Bake targets `zsh` and `ohmyzsh` |
| `.github/workflows/main.yml` | Event selection, version matrices, caller permissions and README updates |
| `.github/workflows/build-image.yml` | One pair or historical release, including its registry copies |
| `.github/scripts/replicate-image.sh` | Copy the index by digest and write aliases from the same bytes |
| `.github/scripts/update-image-readme.js` | Pushes READMEs to Docker Hub |
| `docs/ci-workflow.md` | **Read this before touching CI** |
| `<image>/README.md` | Published verbatim as the Docker Hub description |

## Commands

```sh
docker buildx bake --print zsh                  # resolve a target
ZSH_VERSION=5.8 docker buildx bake zsh          # build one version
docker buildx bake --print ohmyzsh
actionlint .github/workflows/*.yml
bash -n .github/scripts/replicate-image.sh
```

PRs validate three pairs with linked bases. **Manual dispatch writes production tags.**
Use [isolated tags](docs/ci-workflow.md#test-publication-without-changing-production-tags)
to test publication.

## New Zsh releases

Follow the [Zsh release checklist](docs/ci-workflow.md#add-a-zsh-release). Confirm the
upstream announcement and the matching GitHub mirror tag. The first release after
`master` in `all_zsh` selects stable for CI. Update the standalone Dockerfile default
and the versioned examples in both image READMEs.

## Invariants

Breaking any of these breaks CI in ways local linting will not catch.

1. **Reusable-workflow `with:` inputs cannot read the `env` context.** Shared constants live as
   `prepare` job outputs. Never reintroduce a workflow-level `env:` block for values consumed by
   `with:`.
2. **`bake.yml` allows exactly one target per call**, plus targets reachable via a `target:`-valued
   named context. Do not add a `group` containing both targets.
3. **Tags come only from `meta-images` / `meta-tags`.** `bake.yml` clears `tags` in the bake file,
   so setting them there has no effect.
4. **Build jobs use a Git context.** Paths in `docker-bake.hcl` are relative to the repository
   root. Only the copy and README jobs need `actions/checkout` to run local scripts.
5. **Image folders are discovered by globbing `*/Dockerfile`.** A new image folder needs a
   `README.md` or `update-image-readme` emits a warning.
6. **Keep actions SHA-pinned** with a trailing version comment, including the reusable workflow.
7. **Keep the PR base in familiar form.** Use `ohmyzsh/zsh:<version>` with `LINK_ZSH=true`.
   A `docker.io/` prefix silently bypasses the named context. Publishing jobs use fully
   qualified `ghcr.io/ohmyzsh/...` names and disable linking.
8. **Pin both Debian stages by digest** in `zsh/Dockerfile`. Dependabot needs a digest
   to track `debian:trixie-slim`. A merged update rebuilds every version.
9. **Keep both copies inside the per-version workflow.** A matrix-wide output can lose
   individual digests. Both `copy-zsh` and `omz` depend on `zsh` and can overlap. Only
   `copy-omz` depends on the OMZ build. A failed copy must block the README update.
10. **Protect credentials.** PRs receive no registry login or package write permissions.
    Publishing builders use `GITHUB_TOKEN` for GHCR and OIDC for signing. Only trusted copy
    and README jobs use `DOCKERHUB_USER` and `DOCKERHUB_TOKEN`. Keep GHCR public for
    anonymous replication and grant this repository Actions Write access to both packages.
11. **Preserve digest and tag parity.** Use the builder's `digest` and `meta-json` outputs.
    Keep regctl checksum-pinned, copy recursively with `--referrers --digest-tags` and
    preserve the original index bytes for every alias. Update `EXPECTED_TAGS` when changing
    aliases. Add new repositories to the copy script's allowlist.

## Decisions and tradeoffs

- Docker's `bake.yml` v1.21.0 builds each target natively on both platforms. The two
  external calls in `build-image.yml` share the pin
  `484676bccc2a2e573625b1b506d935e1224ee334`. Update both and the verification identity
  in the [CI guide](docs/ci-workflow.md#verify-a-published-image) together. The builder
  supplies signed cache, SPDX SBOMs and SLSA provenance. The caller cannot inject
  `harden-runner` into upstream jobs.
- Paired OMZ publication consumes the Zsh index by GHCR digest. Release-only builds
  reuse the stable GHCR version tag. PRs reuse the linked target through the shared
  `zsh-<version>` cache scope. Historical builds use `omz-<version>`.
- Rebuilds are event-driven. Every push to `main` rebuilds all pairs, including
  documentation-only merges. APT updates between snapshots wait for another build.
  Keep 4.3.11 in the PR matrix for patch and static PCRE coverage.
- Let all matrices use available runner capacity. Keep `fail-fast: false` and run historical
  OMZ builds after the pairs. Queue publications across refs with `queue: max`. Keep PRs on
  `queue: single` with cancellation per ref. Retain the GHCR digest checks on reruns.
  Keep quota measurement on isolated test branches.
- Rolling OMZ builds use `zsh-<version>` and releases use `<release>-zsh-<version>`.
  Keep older `<omz-version>-zsh<version>` and `<zsh>-<omz>` tags frozen.

## Known quirks

- `omz-versions` skips an empty tag list. A release dispatch with a supplied tag can
  still run it with `publish` and the Zsh job skipped. Preserve the explicit status
  checks on jobs with skipped ancestors.
- `gh api` rejects `--slurp` with `--jq`. Filter the returned pages with a separate `jq`.
- Check which endpoint returned a 429. A BuildKit token failure in the builder's
  dependency checks occurs before login. For authenticated Docker Hub copies, check
  `docker-ratelimit-source` and the window before attributing failures to account quota.
  See [recovery guidance](docs/ci-workflow.md#recover-a-failed-run).
- `prepare` blocks workflows in forks. PRs from forks still validate in the upstream
  repository. Keep the guard on production workflows.

## Conventions

- Comments explain *why*, not *what*, and stay to one line where possible.
- Shell in workflows uses `set -euo pipefail` and passes untrusted values through `env:` rather
  than interpolating `${{ }}` directly into scripts.
- Dockerfiles use `SHELL ["/bin/sh", "-euxc"]` and `apt-get` cleanup in the same layer.
