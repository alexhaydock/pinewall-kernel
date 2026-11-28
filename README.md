# pinewall-kernel

This repository houses the kernel builder for my [Pinewall](https://github.com/alexhaydock/pinewall/) project.

It targets reproducibly building a static x86_64 kernel to be twinned with my Pinewall userland as part of the [pinewall-image](https://github.com/alexhaydock/pinewall-image/) build process that builds a Unified Kernel Image.

The kernel config used here is based on Alpine's `linux-virt` kernel optimised for running as a VM guest, but with PPPoE support added.

## Build
Run:
```sh
./build.sh
```

## Validate build
```sh
sha256sum --check --status CHECKSUMS.sha256
```

## Update Flake lockfile
The `flake.lock` pins the nixpkgs build environment.

To update it:
```sh
podman run --rm -it -v "$(pwd):/opt:Z" --workdir /opt docker.io/nixos/nix:latest nix --extra-experimental-features nix-command --extra-experimental-features flakes flake update
```

## Update kernel version
The kernel version and upstream Alpine config file (along with their hashes) need to be rev'd in `flake.nix` to achieve this.
