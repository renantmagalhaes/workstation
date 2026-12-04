#!/bin/bash
# Link the small CLI tool configs: btop, fd ignore patterns, fastfetch.
set -e
source "$(dirname "${BASH_SOURCE[0]}")/../lib/common.sh"

mkdir -p "$HOME/.config/btop"
ln -sfn "$DOTFILES_DIR/btop/btop.conf" "$HOME/.config/btop/btop.conf"
link_config "$DOTFILES_DIR/fd" "$HOME/.config/fd"
link_config "$DOTFILES_DIR/fastfetch" "$HOME/.config/fastfetch"
