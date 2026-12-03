#!/usr/bin/env bash
#
#?Site        :https://rtm.cc
#?Author      :Renan Toesqui Magalhães <renantmagalhaes@gmail.com>
#?                                     <https://github.com/renantmagalhaes>
#
# macOS Workstation Setup

# Root check
if [ "$(id -u)" = "0" ]; then
	echo "Don't run this script as root" >&2
	exit 1
fi

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$REPO_DIR"

# Dotfiles symlink
DOTFILES_DIR="$REPO_DIR/dotfiles"
if [[ ! -L "$HOME/.dotfiles" ]] || [[ "$(readlink "$HOME/.dotfiles")" != "$DOTFILES_DIR" ]]; then
	echo "🔗 Creating ~/.dotfiles symlink..."
	ln -sfn "$DOTFILES_DIR" "$HOME/.dotfiles"
fi

# Brew
bash "$REPO_DIR/scripts/brew.sh"

# Default packages
brew install wget tree htop iterm2 tmux go fastfetch rectangle coreutils warp stats lsd telnet ncdu jq node sqlite kitty

# Oh My Posh setup
brew install jandedobbeleer/oh-my-posh/oh-my-posh

# Create git-folder
mkdir -p "$HOME/GIT-REPOS/CORE"

# Fonts, Vim, Tmux, Zsh, Git
bash "$REPO_DIR/scripts/fonts-macos.sh"
bash "$REPO_DIR/scripts/vim.sh"
bash "$REPO_DIR/scripts/tmux.sh"
bash "$REPO_DIR/scripts/zsh.sh"
bash "$REPO_DIR/utils/git-config/git-config.sh"

# Fastfetch
rm -rf "$HOME/.config/fastfetch"
ln -sfn "$REPO_DIR/dotfiles/fastfetch" "$HOME/.config/fastfetch"

# ColorLS
brew install ruby
sudo gem install colorls

# Maccy
brew install --cask maccy

# Tiling Window
brew install --cask amethyst

# OBS
brew install --cask obs

# AltTab
brew install --cask alt-tab

# Itsycal
brew install itsycal

# Flameshot
brew install --cask flameshot

# Kitty
curl -L https://sw.kovidgoyal.net/kitty/installer.sh | sh /dev/stdin

# System settings
## macOS use dimmed icons for hidden applications
defaults write com.apple.Dock showhidden -boolean yes

## Make animation when hiding or showing dock much faster
defaults write com.apple.dock autohide-time-modifier -float 0.15

## Reduce delay to activate dock
defaults write com.apple.Dock autohide-delay -float 0.05

## Restart dock
killall Dock

## Fix scroll direction
defaults write -g com.apple.swipescrolldirection -bool false

## Disabling Time Machine Use New Drive Setup Requests
defaults write com.apple.TimeMachine DoNotOfferNewDisksForBackup -bool true

echo "#################################"
echo "#                               #"
echo "#            rtm.cc             #"
echo "#     Please reboot your pc     #"
echo "#                               #"
echo "#################################"
