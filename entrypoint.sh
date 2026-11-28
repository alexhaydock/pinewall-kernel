#!/usr/bin/env bash
set -euo pipefail

# Build with Nix using deterministic options
nix build --option sandbox true

# Copy output to mapped volume
cp -fv /opt/nixbuild/result/config /opt/build/config
cp -fv /opt/nixbuild/result/vmlinux /opt/build/vmlinux
