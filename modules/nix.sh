#!/bin/bash
# Nix package manager (multi-user install).
set -e
source "$(dirname "${BASH_SOURCE[0]}")/../lib/common.sh"

load_nix
if has_cmd nix; then
	info "nix already installed ($(nix --version)), skipping"
	exit 0
fi

# --yes: accept every installer prompt (unattended installs)
run_remote_installer sh https://nixos.org/nix/install --daemon --yes

load_nix
has_cmd nix || die "nix installed but its profile script was not found; open a new shell and re-run"
