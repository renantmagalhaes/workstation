#!/bin/bash
# Install a nix package list:  nix-packages.sh [extra|base]
#   extra (default): packages/nix/extra.txt, part of the full setup
#   base:            packages/nix/base.txt, menu option only
set -e
source "$(dirname "${BASH_SOURCE[0]}")/../lib/common.sh"

list="${1:-extra}"

load_nix
require_cmd nix-env nix

export NIXPKGS_ALLOW_UNFREE=1
mapfile -t pkgs < <(pkg_list "$PACKAGES_DIR/nix/$list.txt" | sort -u | sed 's/^/nixpkgs./')
info "Installing nix/$list (${#pkgs[@]} packages)"
nix-env -iA "${pkgs[@]}"
