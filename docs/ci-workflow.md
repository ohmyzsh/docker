# Building and publishing the images

[main.yml](../.github/workflows/main.yml) chooses versions and starts one
[build-image.yml](../.github/workflows/build-image.yml) invocation per pair. Docker's
[pinned builder](https://github.com/docker/github-builder/blob/484676bccc2a2e573625b1b506d935e1224ee334/.github/workflows/bake.yml)
(v1.21.0) builds and signs each image on GitHub Container Registry (GHCR). A separate job
copies the finished index to Docker Hub. Both registries serve public Linux amd64 and arm64
images.

**Manual dispatch publishes production tags**, even when a maintainer selects a different
branch. Use a pull request for build validation. For an isolated publication test, follow the
[temporary tag procedure](#test-publication-without-changing-production-tags).

## Events and versions

| Event | Zsh and Oh My Zsh (OMZ) pairs | Additional OMZ builds | Publication |
| --- | --- | --- | --- |
| Pull request | `master`, stable, `4.3.11` | None | None |
| Push to `main` | All supported versions | None | Both registries |
| Manual dispatch | All supported versions | All upstream tags except `master` | Both registries |
| `repository_dispatch` with `omz-release` | None | Released tag on stable Zsh | Both registries |

`prepare` runs only in `ohmyzsh/docker`. A PR from a fork runs in the upstream repository.
The job exports JSON matrices (`zsh_versions`, `omz_versions`), release selections
(`latest_zsh`, `latest_omz`) and image names (`zsh_image`, `omz_image`). Reusable workflow
inputs can read these outputs through `needs`. They cannot read workflow-level `env`.

Every merge to `main`, including a documentation change, triggers a full rebuild.
[Dependabot](../.github/dependabot.yml) checks the two Debian digest pins in
[zsh/Dockerfile](../zsh/Dockerfile) weekly. A base change affects every Zsh version.
There is no scheduled build. APT updates between Debian snapshots wait for another build.
PRs include 4.3.11 to exercise the patch and static PCRE backport paths.

### Release dispatch

An upstream release workflow in `ohmyzsh/ohmyzsh` can send this step on `release: published`.
Its dispatch token needs `contents: write` on `ohmyzsh/docker`.

```yaml
- name: Publish the released OMZ tag
  env:
    GH_TOKEN: ${{ secrets.OHMYZSH_DOCKER_DISPATCH_TOKEN }}
    RELEASE_TAG: ${{ github.event.release.tag_name }}
  run: |
    set -euo pipefail
    gh api repos/ohmyzsh/docker/dispatches \
      --field event_type=omz-release \
      --field "client_payload[tag]=$RELEASE_TAG"
```

Omitting the tag requests all upstream tags except `master`. The current upstream tag list
is empty, so this normally skips `omz-versions`. A supplied tag selects that release directly.
Before enabling upstream releases, reserve `latest`, `master`, `zsh-*` and all combined tag names.
Check that different release names cannot normalize to the same Docker tag. The current
workflow checks tag uniqueness only within each copy job.

## Job dependencies

For each version in `publish` and `publish-stable`, the builder and copy jobs run in this order.

```text
zsh (GHCR) ──┬──> copy-zsh (Docker Hub)
             └──> omz (GHCR) ──> copy-omz (Docker Hub)
```

Each OMZ build uses `ghcr.io/ohmyzsh/zsh@<index-digest>` from its own Zsh job. Keeping the
digest inside the invocation prevents another matrix entry from overwriting it. The OMZ
build can start as soon as Zsh finishes, even if its Docker Hub copy is still running.

- `validate` uses the same pair workflow with pushes disabled. Both copy jobs skip. Bake
  links the OMZ base to the local Zsh target using `LINK_ZSH=true` and `ohmyzsh/zsh:<version>`.
  A `docker.io/` prefix breaks named context matching and silently causes a registry pull.
- All matrices use available runner capacity. PRs still select only three pairs.
  Failures leave other versions running. Each PR has its own concurrency group.
  A newer commit cancels the previous PR run. Publication events share a single group
  across refs so their writes cannot interleave. [GitHub’s `queue: max`](https://docs.github.com/en/actions/how-tos/write-workflows/choose-when-workflows-run/control-workflow-concurrency)
  keeps up to 100 publications pending so a release can wait behind a full rebuild.
  GitHub cancels additional runs when the queue is full.
- `publish` runs the non-stable pairs in parallel. Then `publish-stable` builds the
  stable pair, even if another pair failed. This adds one pair to the critical path
  so GitHub Packages can suggest the stable images in its pull commands after a full
  rebuild. Both jobs must succeed before historical builds or README updates can run
  on a full rebuild.
- `omz-versions` builds historical tags after successful publication
  of all pairs. Release events skip the pairs. Historical builds skip Zsh and use
  the versioned GHCR tag for the selected stable Zsh release.
- `update-image-readme` runs after the required publication matrices succeed. Empty matrices
  can skip. PRs and failed copies block this job. It discovers `*/Dockerfile` and uploads
  each sibling README to Docker Hub with [this script](../.github/scripts/update-image-readme.js).

### Bake and signing

[Docker Bake](../docker-bake.hcl) reads `ZSH_VERSION`, `OMZ_VERSION`, `ZSH_BASE_IMAGE`,
`LINK_ZSH` and `PLATFORMS`. Each builder call selects one target from the Git context at
the workflow revision. A target can reference another through a named `target:` context.
Builds run on native runners for each platform. The builder assembles the multi-platform
index and signs the platform attestation manifests with Cosign and GitHub OIDC.

The Zsh and paired OMZ calls share the signed cache scope `zsh-<version>` so a PR can reuse
the linked Zsh build. Historical OMZ uses `omz-<version>`. On PRs the builder skips image
signing and publication.

## Tags and replication

| Docker Hub | GHCR | Tag per build | Additional tags |
| --- | --- | --- | --- |
| `ohmyzsh/zsh` | `ghcr.io/ohmyzsh/zsh` | `<zsh-version>` | `latest` for stable Zsh |
| `ohmyzsh/ohmyzsh` | `ghcr.io/ohmyzsh/ohmyzsh` | `zsh-<version>` | `master` and `latest` for stable Zsh |
| `ohmyzsh/ohmyzsh` | `ghcr.io/ohmyzsh/ohmyzsh` | `<release>-zsh-<stable-version>` | `<release>` |

With no historical releases, each registry gets two indexes and two versioned tags
per Zsh version, plus three stable aliases. On OMZ, `master` uses stable Zsh.
Use `zsh-master` for both development branches.
GitHub Packages currently suggests the most recently published tagged version.
A later historical OMZ publication or a partial rerun can change that suggestion.
The explicit `latest` tags still select the stable pair.
Former `<omz-version>-zsh<version>` tags no longer receive updates.
Legacy Docker Hub tags in `<zsh>-<omz>` order are frozen.

Only `meta-images` and `meta-tags` control tags. The builder clears Bake tags and we
disable automatic aliases with `meta-flavor: latest=false`. Each copy job installs
checksum-verified regctl v0.12.0 and passes the builder's `digest` and `meta-json` outputs
to [replicate-image.sh](../.github/scripts/replicate-image.sh). The script checks the
repository, digest and expected number of distinct tags. It copies the first tag by
digest with `regctl image copy --referrers --digest-tags`. This includes the platform
manifests, SBOMs, provenance and signature referrers. It writes any aliases with
`regctl manifest put` using the original GHCR index bytes after checking their SHA-256.

Publication is not atomic. A tag can appear on GHCR before Docker Hub, and a failed
alias write can leave some tags updated. Check both registries after recovery.

## Permissions and credentials

| Job | Access |
| --- | --- |
| `prepare` | Repository read access and the built-in token for public tag discovery |
| `validate` | `contents: read`, `id-token: write` for signed cache, no registry credentials |
| Publishing builders | Same permissions plus `packages: write`. GHCR login uses `github.actor` and `GITHUB_TOKEN` |
| Copy jobs | `contents: read`, public GHCR reads, Docker Hub login with `DOCKERHUB_USER` and `DOCKERHUB_TOKEN` |
| README job | Repository read access and the same Docker Hub secrets for the description API |

Keep both GHCR packages public and linked to `ohmyzsh/docker`. Give this repository
**Write** under Manage Actions access for each package. The caller passes the two Docker
Hub secrets explicitly to the publishing wrapper. Only copy steps use them there.
`harden-runner` audits preparation, copy and README jobs. The caller cannot inject
steps into Docker's builder.

## Verify a published image

Use Bash, jq, regctl v0.12.0 and Cosign v3.1.6. This example compares index bytes and
checks the builder identity for the two attestation manifests on each registry.
Change `image` to `ohmyzsh/ohmyzsh:zsh-5.8` to check the paired OMZ image.
Use the builder SHA from the run that produced the image.

```bash
set -euo pipefail
image=ohmyzsh/zsh:5.8
builder=https://github.com/docker/github-builder/.github/workflows/bake.yml@484676bccc2a2e573625b1b506d935e1224ee334
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
regctl manifest get "ghcr.io/$image" --format raw-body > "$tmp/ghcr"
regctl manifest get "$image" --format raw-body > "$tmp/hub"
cmp "$tmp/ghcr" "$tmp/hub"
sha256sum "$tmp/ghcr"
jq -e '
  [.manifests[].platform | select(.os == "linux") | .architecture] |
  sort == ["amd64","arm64"]
' "$tmp/ghcr"
jq -er '
  [.manifests[] | select(.annotations["vnd.docker.reference.type"] == "attestation-manifest")] |
  if length == 2 then .[].digest else error("Expected two attestations") end
' "$tmp/ghcr" > "$tmp/attestations"
for repo in "${image%:*}" "ghcr.io/${image%:*}"; do
  while read -r digest; do
    cosign verify --experimental-oci11 --certificate-identity "$builder" \
      --certificate-oidc-issuer https://token.actions.githubusercontent.com \
      "$repo@$digest"
  done < "$tmp/attestations"
done
```

Compare the printed hash to the builder's index digest. To inspect the statements, read
each attestation manifest with `regctl manifest get "$repo@$digest" --format raw-body`.
Fetch each layer with `regctl blob get "$repo" "$layer_digest"`. Check that the SPDX
and SLSA statements name the platform digest in `vnd.docker.reference.digest`.
Use anonymous reads for bulk verification to keep audit traffic off the publishing account.

## Recover a failed run

1. Open the first failed job. A 401 or 429 from `auth.docker.io/token` during **Check
   dependencies signatures** can occur before any registry login. Check [GitHub
   Status](https://www.githubstatus.com/) and [Docker Status](https://www.dockerstatus.com/).
   A failure here can affect public BuildKit resolution even when the copy account has
   quota remaining.
2. For a failed copy, check the GHCR digest and tag list against the builder outputs.
   For a Docker Hub 429, inspect `docker-ratelimit-source`, the limit window and remaining
   units. The bot's observed hourly allowance is distinct from IP-based throttling.
   HTTP request counts alone do not measure quota usage.
3. Check that no later publication has superseded these tags. A rerun of an old workflow
   can rebuild older source. On reruns the copy script checks every GHCR tag against
   the recorded index digest before writing to Docker Hub. A missing or changed tag
   stops the copy. Use the latest run for those tags if a newer publication exists.
   For the current publication use **Re-run failed jobs** in Actions or
   `gh run rerun RUN_ID --failed -R ohmyzsh/docker`. A fresh manual dispatch starts the
   full production matrix.
4. Verify the affected indexes, aliases and Docker Hub descriptions after the run finishes.
   Only the regctl download retries transient failures, up to twice with a 60-second
   limit per attempt. A failed checksum stops the job before login. Keep automatic
   retries, polling and quota probes out of registry publication.

## Local checks and maintenance

```sh
actionlint .github/workflows/*.yml
bash -n .github/scripts/replicate-image.sh
docker buildx bake --print zsh
docker buildx bake --print ohmyzsh
```

- **New Debian base** — Update both pinned `FROM` lines together. Dependabot needs a
  digest to detect changes to the rolling `trixie-slim` tag.
- **New image** — Add its Dockerfile, README, Bake target, build and copy jobs. Update
  the replication allowlist and grant Actions access to the public GHCR package.
- **Builder upgrade** — Update both SHA pins and version comments in `build-image.yml`.
  Update the verification identity and confirm the new builder's outputs and signatures.

### Add a Zsh release

1. Check the [upstream release announcement](https://www.zsh.org/mla/announce/) and
   confirm that the tag is available in the GitHub mirror used by the Dockerfile.
   Set `version` to the announced version before running the commands.

   ```sh
   git ls-remote --exit-code --tags https://github.com/zsh-users/zsh.git "refs/tags/zsh-$version"
   ```

2. Add the new stable version immediately after `master` in `all_zsh` in
   [main.yml](../.github/workflows/main.yml). That position selects the stable PR
   pair, the `latest` aliases, the OMZ `master` alias and the base for future OMZ
   release builds. Keep older versions in the matrix.
3. Set the standalone `ZSH_VERSION` default in [zsh/Dockerfile](../zsh/Dockerfile)
   and refresh the versioned examples in [zsh/README.md](../zsh/README.md) and
   [ohmyzsh/README.md](../ohmyzsh/README.md). Keep the legacy OMZ tag migration example.
4. Run the local checks above. Resolve the linked pair and confirm that the
   OMZ base maps to `target:zsh` and that the Zsh target receives the new version.
   Build the linked pair locally with `--load` for one platform, then use a PR to
   validate both images on Linux amd64 and arm64.

   ```sh
   LINK_ZSH=true ZSH_VERSION="$version" ZSH_BASE_IMAGE="ohmyzsh/zsh:$version" \
     docker buildx bake --print ohmyzsh
   platform="linux/$(docker version --format '{{.Server.Arch}}')"
   LINK_ZSH=true ZSH_VERSION="$version" ZSH_BASE_IMAGE="ohmyzsh/zsh:$version" PLATFORMS="$platform" \
     docker buildx bake --load --set "ohmyzsh.tags=omz-release-check:$version" ohmyzsh
   docker run --rm "omz-release-check:$version" zsh --version
   ```

5. After the PR merges, check the publish workflow and verify that the versioned
   tags and stable aliases resolve to the matching indexes in both registries.
   [Verify a published image](#verify-a-published-image) covers digest and signature checks.

### Test publication without changing production tags

Use a separate branch with a manual-only trigger and a repository and branch guard.
Prefix **every** tag and alias with a run-specific value, reject destinations outside
that prefix before copying, and omit the README job. Check the remote commit before
dispatch. Keep measurement code on the test branch. A normal PR validates both builds
without exercising replication.
