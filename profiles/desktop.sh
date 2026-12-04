#!/bin/bash
# Full workstation: openSUSE Tumbleweed or Debian + MangoWM.
set -e
source "$(dirname "${BASH_SOURCE[0]}")/../lib/common.sh"

require_not_root
[ "$DISTRO" = opensuse ] || [ "$DISTRO" = debian ] || die "desktop profile: openSUSE and Debian only"
sudo -v || die "$USER needs sudo rights"
ensure_dotfiles_link
ensure_core_dir

run_modules \
	repos base go node \
	virtualization docker sshd selinux \
	nix nix-packages brew flatpak \
	browsers vscode antigravity \
	mangowm keyd \
	nvim fonts tmux zsh kitty git-config cli-configs python-tools

if [ "$DISTRO" = debian ]; then
	sudo apt-get -f install -y
	sudo apt-get autoremove -y
fi

ok "Workstation ready. Reboot to start MangoWM."
