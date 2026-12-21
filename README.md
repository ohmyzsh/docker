# Oh My Zsh Docker images

[![Publish workflow](https://github.com/ohmyzsh/docker/actions/workflows/main.yml/badge.svg)](https://github.com/ohmyzsh/docker/actions/workflows/main.yml)

Use the Zsh image to test a specific shell version or the Oh My Zsh image to start a
configured shell. Both images support Linux on amd64 and arm64.

| Image | Docker Hub | GitHub Container Registry (GHCR) |
| --- | --- | --- |
| [Zsh](zsh/README.md) | [ohmyzsh/zsh](https://hub.docker.com/r/ohmyzsh/zsh) | [ghcr.io/ohmyzsh/zsh](https://github.com/ohmyzsh/docker/pkgs/container/zsh) |
| [Oh My Zsh](ohmyzsh/README.md) | [ohmyzsh/ohmyzsh](https://hub.docker.com/r/ohmyzsh/ohmyzsh) | [ghcr.io/ohmyzsh/ohmyzsh](https://github.com/ohmyzsh/docker/pkgs/container/ohmyzsh) |

```sh
docker run --rm ohmyzsh/zsh:latest zsh --version
docker run --rm -it ohmyzsh/ohmyzsh:latest
```

Each image directory contains its Dockerfile and the README published to Docker Hub.
[Docker Bake](docker-bake.hcl) defines the build targets. The [CI guide](docs/ci-workflow.md)
covers version selection, publication to both registries, signature verification and reruns.

Maintainers can follow the [Zsh release checklist](docs/ci-workflow.md#add-a-zsh-release)
to verify the upstream tag, update the build matrix and validate the images.
