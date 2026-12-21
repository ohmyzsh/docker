# `ohmyzsh/zsh`

![Docker Image Size (latest semver)](https://img.shields.io/docker/image-size/ohmyzsh/zsh?sort=semver) ![Docker Pulls](https://img.shields.io/docker/pulls/ohmyzsh/zsh)

This Debian image contains [Zsh](https://github.com/zsh-users/zsh) compiled from source.
It includes the manual pages and tools to read them. For a shell with Oh My Zsh installed,
use [ohmyzsh/ohmyzsh](https://hub.docker.com/r/ohmyzsh/ohmyzsh).

## Run Zsh

```sh
docker run --rm ohmyzsh/zsh:latest zsh --version
docker run --rm -it ohmyzsh/zsh:latest
```

Inside the shell, run `man zshall` to read the Zsh manual.

| Tag | Zsh version |
| --- | --- |
| `latest` | Stable release selected by the maintainers |
| `master` | Upstream development branch at build time |
| `5.9.3`, `5.8`, `4.3.10` | Specific releases, back to 4.3.10 |

## Pull from either registry

Browse tags on [Docker Hub](https://hub.docker.com/r/ohmyzsh/zsh/tags) or
[GitHub Container Registry](https://github.com/ohmyzsh/docker/pkgs/container/zsh).
Both support anonymous pulls for Linux amd64 and arm64.

```sh
docker pull ohmyzsh/zsh:latest
docker pull ghcr.io/ohmyzsh/zsh:latest
```

After publication completes, the same tag on both registries has the same multi-platform
index digest. Version tags can be rebuilt with a newer Debian base. Pin the digest for
a reproducible image. See [how to verify signatures and attestations](https://github.com/ohmyzsh/docker/blob/main/docs/ci-workflow.md#verify-a-published-image).
