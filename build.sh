#!/usr/bin/env bash
set -euo pipefail

# Label group for CI
echo "::group::Building kernel"
trap 'echo "::endgroup::"' EXIT

# Build base container Nix
podman build -t kernelbuilder .

# Run build inside base container, including
# the --privileged flag so the Nix sandbox
# works properly
podman run --rm -it \
    --privileged \
    -v "$(pwd)/build:/opt/build:Z" \
    kernelbuilder

# Output SHA256 hash of built kernel
sha256sum build/vmlinux
