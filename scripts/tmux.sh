#!/bin/bash
# Based in Gregory's config <https://github.com/gpakosz>
set -e

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

# Verify tmux
type tmux >/dev/null 2>&1 || {
	echo >&2 "Install tmux before running this script"
	exit 1
}

# Create symlinks first (TPM needs ~/.tmux.conf to exist)
echo "Creating symlinks for tmux configuration..."
ln -sfn "$REPO_DIR/dotfiles/tmux/tmux.conf" "$HOME/.tmux.conf"
ln -sfn "$REPO_DIR/dotfiles/tmux/tmux.conf.local" "$HOME/.tmux.conf.local"

# Install TPM (Tmux Plugin Manager)
if [ ! -d "$HOME/.tmux/plugins/tpm" ]; then
	echo "Installing Tmux Plugin Manager (TPM)..."
	mkdir -p "$HOME/.tmux/plugins"
	git clone https://github.com/tmux-plugins/tpm "$HOME/.tmux/plugins/tpm"
else
	echo "TPM already installed. Skipping clone."
fi

# Install plugins
echo "Installing tmux plugins... (this may take a few seconds)"
if tmux start-server && tmux source-file "$HOME/.tmux.conf"; then
	bash "$HOME/.tmux/plugins/tpm/scripts/install_plugins.sh"
else
	echo "Failed to start tmux server or source config. Skipping plugin installation."
fi

echo "Tmux configuration completed successfully."
