#!/bin/bash
# macOS: brew apps, shell/editor configs and system defaults.
set -e
source "$(dirname "${BASH_SOURCE[0]}")/../lib/common.sh"

require_not_root
[ "$DISTRO" = macos ] || die "macos profile: macOS only"
sudo_keepalive
ensure_dotfiles_link
ensure_core_dir

run_modules brew macos nvim tmux zsh kitty git-config cli-configs

ok "macOS ready. Log out and back in to apply the system defaults."
