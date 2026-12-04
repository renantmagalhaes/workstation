#!/bin/bash
# kitty terminal (only installed if missing) + config link.
set -e
source "$(dirname "${BASH_SOURCE[0]}")/../lib/common.sh"

if has_cmd kitty; then
	info "kitty already installed ($(command -v kitty)), skipping install"
else
	curl -L https://sw.kovidgoyal.net/kitty/installer.sh | sh /dev/stdin launch=n

	# /usr/local/bin is on the mango session PATH; never overwrite a packaged /usr/bin/kitty
	if [ "$DISTRO" != macos ] && [ -x "$HOME/.local/kitty.app/bin/kitty" ]; then
		sudo ln -sfn "$HOME/.local/kitty.app/bin/kitty" /usr/local/bin/kitty
		sudo ln -sfn "$HOME/.local/kitty.app/bin/kitten" /usr/local/bin/kitten
	fi
fi

link_config "$DOTFILES_DIR/kitty" "$HOME/.config/kitty"
