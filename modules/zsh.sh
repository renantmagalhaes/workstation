#!/bin/bash
# Oh My Zsh, Oh My Posh, plugins and theme links.
set -e
source "$(dirname "${BASH_SOURCE[0]}")/../lib/common.sh"

require_cmd zsh base
require_cmd curl base

if [ ! -d "$HOME/.oh-my-zsh" ]; then
	run_remote_installer sh https://raw.githubusercontent.com/ohmyzsh/ohmyzsh/master/tools/install.sh --unattended
fi
[ -r "$HOME/.oh-my-zsh/oh-my-zsh.sh" ] || die "Incomplete Oh My Zsh installation in ~/.oh-my-zsh"

if [ "$DISTRO" != macos ]; then
	# On macOS oh-my-posh comes from brew (packages/brew/macos.txt)
	run_remote_installer bash https://ohmyposh.dev/install.sh
fi

ln -sfn "$DOTFILES_DIR/zsh/zshrc" "$HOME/.zshrc"
# A personal .zshenv may also be used by scripts. Leave it intact.
if [ ! -e "$HOME/.zshenv" ] && [ ! -L "$HOME/.zshenv" ]; then
	ln -s "$DOTFILES_DIR/zsh/zshenv" "$HOME/.zshenv"
fi
link_config "$DOTFILES_DIR/zsh/zsh-files" "$HOME/.zsh"
link_config "$DOTFILES_DIR/zsh/themes/zzz-extras" "$HOME/.config/omp"
mkdir -p "$HOME/.config/lsd"
ln -sfn "$DOTFILES_DIR/zsh/themes/layouts/full.yaml" "$HOME/.config/lsd/config.yaml"
ln -sfn "$DOTFILES_DIR/zsh/colors.yaml" "$HOME/.config/lsd/colors.yaml"

ZSH_CUSTOM="${ZSH_CUSTOM:-$HOME/.oh-my-zsh/custom}"
mkdir -p "$ZSH_CUSTOM/plugins"
clone_or_pull https://github.com/zsh-users/zsh-syntax-highlighting.git "$ZSH_CUSTOM/plugins/zsh-syntax-highlighting"
clone_or_pull https://github.com/zsh-users/zsh-autosuggestions "$ZSH_CUSTOM/plugins/zsh-autosuggestions"
clone_or_pull https://github.com/zsh-users/zsh-completions "$ZSH_CUSTOM/plugins/zsh-completions"
clone_or_pull https://github.com/hlissner/zsh-autopair "$ZSH_CUSTOM/plugins/zsh-autopair"
clone_or_pull https://github.com/Aloxaf/fzf-tab "$ZSH_CUSTOM/plugins/fzf-tab"
clone_or_pull https://github.com/romkatv/zsh-defer.git "$ZSH_CUSTOM/plugins/zsh-defer"

# Oh My Zsh loads the installed fzf's bindings and completion.
load_brew
if has_cmd brew; then
	brew install fzf
fi

info "To make zsh the default shell: chsh -s $(command -v zsh)"
