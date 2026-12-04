#!/bin/bash
set -e

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

# Install latest kitty only if it isn't already there (distro package or a previous run)
if command -v kitty >/dev/null 2>&1; then
	echo "kitty already installed ($(command -v kitty)), skipping install."
else
	curl -L https://sw.kovidgoyal.net/kitty/installer.sh | sh /dev/stdin launch=n

	# /usr/local/bin is on the mango session PATH; never overwrite a packaged /usr/bin/kitty
	if [ "$(uname -s)" = "Linux" ] && [ -x "$HOME/.local/kitty.app/bin/kitty" ]; then
		sudo ln -sfn "$HOME/.local/kitty.app/bin/kitty" /usr/local/bin/kitty
		sudo ln -sfn "$HOME/.local/kitty.app/bin/kitten" /usr/local/bin/kitten
	fi
fi

# Link config
mkdir -p "$HOME/.config"
rm -rf "$HOME/.config/kitty"
ln -sfn "$REPO_DIR/dotfiles/kitty" "$HOME/.config/kitty"
