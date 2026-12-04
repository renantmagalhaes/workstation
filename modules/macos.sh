#!/bin/bash
# macOS apps (packages/brew/macos.txt), colorls and Dock/system defaults.
set -e
source "$(dirname "${BASH_SOURCE[0]}")/../lib/common.sh"

[ "$DISTRO" = macos ] || die "macos: macOS only"

load_brew
brew_install_group macos

sudo gem install colorls

# Dim icons of hidden apps
defaults write com.apple.Dock showhidden -boolean yes
# Faster Dock hide/show animation and delay
defaults write com.apple.dock autohide-time-modifier -float 0.15
defaults write com.apple.Dock autohide-delay -float 0.05
killall Dock

# Natural scrolling off
defaults write -g com.apple.swipescrolldirection -bool false
# Don't offer new disks for Time Machine
defaults write com.apple.TimeMachine DoNotOfferNewDisksForBackup -bool true
