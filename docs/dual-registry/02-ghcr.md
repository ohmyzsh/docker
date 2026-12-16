# Phase 2 — Build and sign on GHCR

[Plan](README.md) · [Previous phase](01-proof-of-concept.md) · [Next phase](03-replication.md)

Prepare these changes alongside phase 3 so Docker Hub continues receiving releases.

- [ ] Confirm the organization allows package creation and the workflow repository has write
      access to any existing packages. Use the built-in `GITHUB_TOKEN` with `packages: write`
      for publishing only. Preserve `contents: read` and signing permissions where needed.
- [ ] Publish `ghcr.io/ohmyzsh/zsh` and `ghcr.io/ohmyzsh/ohmyzsh`. Link both packages to
      `ohmyzsh/docker`. New packages [default to private](https://docs.github.com/en/packages/working-with-a-github-packages-registry/working-with-the-container-registry/).
      Set both public and confirm anonymous access.
- [ ] Keep shared image names in `prepare` outputs. Supply GHCR credentials to the pinned
      builder on publishing events. Reserve Docker Hub credentials for copying and README
      updates. Check that public build dependencies still resolve on clean runners.
- [ ] Preserve the builder's Git context, one Bake target per call, native platform distribution,
      signing, SBOMs, provenance and existing cache scopes. Keep tags in `meta-images` and
      `meta-tags`. Expose the resulting index digest to the corresponding copy job.
- [ ] Resolve OMZ publishing builds from the matching GHCR Zsh digest when available.
      Release-only events use the existing stable GHCR Zsh image. Keep PRs on `LINK_ZSH=true`
      with a matching familiar base name, no publication credentials and no pushes.
- [ ] Retain the current event matrices, fork guard, concurrency controls and ordering of
      historical OMZ builds. SHA-pin any new external actions with version comments.

**Exit criterion** — Both public packages resolve anonymously. The three representative
version pairs build with matching base images and current aliases. PR validation still works
without registry write access. Record the test run and package links below.

**Evidence** — Pending.
