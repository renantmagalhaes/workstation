#!/bin/bash
set -e

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

# Verify zsh
type zsh >/dev/null 2>&1 || {
	echo >&2 "Install zsh before running this script"
	exit 1
}

# Verify curl
type curl >/dev/null 2>&1 || {
	echo >&2 "Install curl before running this script"
	exit 1
}

# Install Oh My Zsh if not already present
if [ ! -d "$HOME/.oh-my-zsh" ]; then
	wget https://raw.github.com/ohmyzsh/ohmyzsh/master/tools/install.sh -O /tmp/zsh.sh
	sed -i 's/exec zsh -l//g' /tmp/zsh.sh
	chmod +x /tmp/zsh.sh
	sh -c '/tmp/zsh.sh' --unattended || true
	rm -f /tmp/zsh.sh
fi

# Install Oh My Posh
curl -s https://ohmyposh.dev/install.sh | bash -s

# Link zsh config
ln -sfn "$REPO_DIR/dotfiles/zsh/zshrc" "$HOME/.zshrc"
rm -rf "$HOME/.zsh"
ln -sfn "$REPO_DIR/dotfiles/zsh/zsh-files" "$HOME/.zsh"

# Link omp config
mkdir -p "$HOME/.config"
rm -rf "$HOME/.config/omp"
ln -sfn "$REPO_DIR/dotfiles/zsh/omp" "$HOME/.config/omp"

# Link lsd config
mkdir -p "$HOME/.config/lsd"
ln -sfn "$REPO_DIR/dotfiles/zsh/lsd-config.yaml" "$HOME/.config/lsd/config.yaml"
ln -sfn "$REPO_DIR/dotfiles/zsh/colors.yaml" "$HOME/.config/lsd/colors.yaml"

# Install Zsh plugins
ZSH_CUSTOM="${ZSH_CUSTOM:-$HOME/.oh-my-zsh/custom}"
mkdir -p "$ZSH_CUSTOM/plugins"

clone_or_update() {
	local url="$1" dest="$2"
	if [ -d "$dest/.git" ]; then
		git -C "$dest" pull --ff-only || true
	elif [ ! -e "$dest" ]; then
		git clone "$url" "$dest"
	fi
}

clone_or_update https://github.com/zsh-users/zsh-syntax-highlighting.git "$ZSH_CUSTOM/plugins/zsh-syntax-highlighting"
clone_or_update https://github.com/zsh-users/zsh-autosuggestions "$ZSH_CUSTOM/plugins/zsh-autosuggestions"
clone_or_update https://github.com/zsh-users/zsh-completions "$ZSH_CUSTOM/plugins/zsh-completions"
clone_or_update https://github.com/hlissner/zsh-autopair "$ZSH_CUSTOM/plugins/zsh-autopair"
clone_or_update https://github.com/Aloxaf/fzf-tab "$ZSH_CUSTOM/plugins/fzf-tab"
clone_or_update https://github.com/romkatv/zsh-defer.git "$ZSH_CUSTOM/plugins/zsh-defer"

# fzf via Homebrew
if [ -x /home/linuxbrew/.linuxbrew/bin/brew ]; then
	eval "$(/home/linuxbrew/.linuxbrew/bin/brew shellenv)"
elif [ -x /opt/homebrew/bin/brew ]; then
	eval "$(/opt/homebrew/bin/brew shellenv)"
fi

if command -v brew >/dev/null 2>&1; then
	brew install fzf
	if [ -x "$(brew --prefix)/opt/fzf/install" ]; then
		"$(brew --prefix)/opt/fzf/install" --key-bindings --completion --no-update-rc
	fi
fi

echo "To set zsh as default shell run: chsh -s $(command -v zsh)"
