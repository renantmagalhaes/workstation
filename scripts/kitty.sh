#!/bin/bash
set -e

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

# Install latest kitty
curl -L https://sw.kovidgoyal.net/kitty/installer.sh | sh /dev/stdin launch=n

# Symlink binary on Linux
if [ "$(uname -s)" = "Linux" ] && [ -x "$HOME/.local/kitty.app/bin/kitty" ]; then
	sudo ln -sfn "$HOME/.local/kitty.app/bin/kitty" /usr/bin/kitty
fi

# Link config
mkdir -p "$HOME/.config"
rm -rf "$HOME/.config/kitty"
ln -sfn "$REPO_DIR/dotfiles/kitty" "$HOME/.config/kitty"
