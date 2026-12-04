#!/bin/bash
# tmux config (based on gpakosz/.tmux) + TPM plugins.
set -e
source "$(dirname "${BASH_SOURCE[0]}")/../lib/common.sh"

# openSUSE on WSL uses brew's tmux (newer than the distro's at the time this was set up)
if is_wsl && [ "$DISTRO" = opensuse ]; then
	load_brew
	require_cmd brew brew
	brew install tmux
	sudo ln -sf /home/linuxbrew/.linuxbrew/bin/tmux /usr/bin/tmux
fi

require_cmd tmux base

# Links first: TPM needs ~/.tmux.conf to exist
ln -sfn "$DOTFILES_DIR/tmux/tmux.conf" "$HOME/.tmux.conf"
ln -sfn "$DOTFILES_DIR/tmux/tmux.conf.local" "$HOME/.tmux.conf.local"

if [ ! -d "$HOME/.tmux/plugins/tpm" ]; then
	mkdir -p "$HOME/.tmux/plugins"
	git clone https://github.com/tmux-plugins/tpm "$HOME/.tmux/plugins/tpm"
fi

if tmux start-server && tmux source-file "$HOME/.tmux.conf"; then
	bash "$HOME/.tmux/plugins/tpm/scripts/install_plugins.sh"
else
	warn "Could not start tmux to install plugins; press prefix + I inside tmux instead"
fi
