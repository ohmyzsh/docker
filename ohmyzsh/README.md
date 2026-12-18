# `ohmyzsh/ohmyzsh`

![Docker Image Size (latest semver)](https://img.shields.io/docker/image-size/ohmyzsh/ohmyzsh?sort=semver) ![Docker Pulls](https://img.shields.io/docker/pulls/ohmyzsh/ohmyzsh)

This image installs [Oh My Zsh](https://github.com/ohmyzsh/ohmyzsh) on the
[Zsh image](https://hub.docker.com/r/ohmyzsh/zsh). Start an interactive shell with the
stable Zsh release or choose a specific shell version.

```sh
docker run --rm -it ohmyzsh/ohmyzsh:latest
docker run --rm -it ohmyzsh/ohmyzsh:zsh-5.9.2
```

| Tag | Oh My Zsh | Zsh |
| --- | --- | --- |
| `latest`, `master` | `master` at build time | Stable release selected by the maintainers |
| `zsh-5.9.2` | `master` at build time | 5.9.2 |
| `zsh-master` | `master` at build time | Development branch at build time |

Use `zsh-<version>` to choose a shell while following Oh My Zsh `master`.

**To keep receiving updates**, replace `master-zsh5.9.2` with `zsh-5.9.2` or
`master-zshmaster` with `zsh-master`. Existing `master-zsh<version>` tags stay
available at their last published digest.
Legacy Docker Hub tags in `<zsh>-<omz>` order are frozen.

## Pull from either registry

Browse tags on [Docker Hub](https://hub.docker.com/r/ohmyzsh/ohmyzsh/tags) or
[GitHub Container Registry](https://github.com/ohmyzsh/docker/pkgs/container/ohmyzsh).
Both support anonymous pulls for Linux amd64 and arm64.

```sh
docker pull ohmyzsh/ohmyzsh:zsh-5.9.2
docker pull ghcr.io/ohmyzsh/ohmyzsh:zsh-5.9.2
```

After publication completes, the same tag on both registries has the same multi-platform
index digest. Version tags can be rebuilt with a newer Debian base. Pin the digest for
a reproducible image. See [how to verify signatures and attestations](https://github.com/ohmyzsh/docker/blob/main/docs/ci-workflow.md#verify-a-published-image).
