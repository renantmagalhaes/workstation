#!/bin/bash
# WSL2 (Debian or openSUSE Tumbleweed): CLI workstation, no desktop.
set -e
source "$(dirname "${BASH_SOURCE[0]}")/../lib/common.sh"

require_not_root
is_wsl || die "wsl profile: not running under WSL"
sudo -v || die "$USER needs sudo rights"
ensure_dotfiles_link
ensure_core_dir

run_modules \
	wsl-prepare repos base go node selinux \
	nix nix-packages brew \
	fonts nvim tmux zsh git-config cli-configs python-tools \
	docker wsl

if [ "$DISTRO" = debian ]; then
	sudo apt-get -f install -y
fi

ok "WSL ready. Run 'wsl --shutdown' from Windows and reopen the distro."
