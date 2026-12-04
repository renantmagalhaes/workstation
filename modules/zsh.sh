#!/bin/bash
# Oh My Zsh + Oh My Posh + plugins, and links for zsh/omp/lsd configs.
set -e
source "$(dirname "${BASH_SOURCE[0]}")/../lib/common.sh"

require_cmd zsh base
require_cmd curl base

if [ ! -d "$HOME/.oh-my-zsh" ]; then
	wget https://raw.github.com/ohmyzsh/ohmyzsh/master/tools/install.sh -O /tmp/omz-install.sh
	sed -i 's/exec zsh -l//g' /tmp/omz-install.sh
	sh /tmp/omz-install.sh --unattended || true
	rm -f /tmp/omz-install.sh
fi

if [ "$DISTRO" != macos ]; then
	# On macOS oh-my-posh comes from brew (packages/brew/macos.txt)
	run_remote_installer bash https://ohmyposh.dev/install.sh
fi

ln -sfn "$DOTFILES_DIR/zsh/zshrc" "$HOME/.zshrc"
link_config "$DOTFILES_DIR/zsh/zsh-files" "$HOME/.zsh"
link_config "$DOTFILES_DIR/zsh/omp" "$HOME/.config/omp"
mkdir -p "$HOME/.config/lsd"
ln -sfn "$DOTFILES_DIR/zsh/lsd-config.yaml" "$HOME/.config/lsd/config.yaml"
ln -sfn "$DOTFILES_DIR/zsh/colors.yaml" "$HOME/.config/lsd/colors.yaml"

ZSH_CUSTOM="${ZSH_CUSTOM:-$HOME/.oh-my-zsh/custom}"
mkdir -p "$ZSH_CUSTOM/plugins"
clone_or_pull https://github.com/zsh-users/zsh-syntax-highlighting.git "$ZSH_CUSTOM/plugins/zsh-syntax-highlighting"
clone_or_pull https://github.com/zsh-users/zsh-autosuggestions "$ZSH_CUSTOM/plugins/zsh-autosuggestions"
clone_or_pull https://github.com/zsh-users/zsh-completions "$ZSH_CUSTOM/plugins/zsh-completions"
clone_or_pull https://github.com/hlissner/zsh-autopair "$ZSH_CUSTOM/plugins/zsh-autopair"
clone_or_pull https://github.com/Aloxaf/fzf-tab "$ZSH_CUSTOM/plugins/fzf-tab"
clone_or_pull https://github.com/romkatv/zsh-defer.git "$ZSH_CUSTOM/plugins/zsh-defer"

# fzf from brew (newer than the distros'), with its key bindings and completion
load_brew
if has_cmd brew; then
	brew install fzf
	if [ -x "$(brew --prefix)/opt/fzf/install" ]; then
		"$(brew --prefix)/opt/fzf/install" --key-bindings --completion --no-update-rc
	fi
fi

info "To make zsh the default shell: chsh -s $(command -v zsh)"
