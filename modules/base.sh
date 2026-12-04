#!/bin/bash
# Base packages: packages/<distro>/base.txt on a desktop, wsl-base.txt on WSL.
set -e
source "$(dirname "${BASH_SOURCE[0]}")/../lib/common.sh"

if is_wsl; then
	pkg_install_group wsl-base
	exit 0
fi

pkg_install_group base

case "$DISTRO" in
opensuse)
	# piper / ratbagd need the games group
	sudo usermod -aG games "$USER" || true
	;;
debian)
	if [ -f /etc/bluetooth/main.conf ]; then
		sudo sed -i 's/#FastConnectable = false/FastConnectable = true/' /etc/bluetooth/main.conf
	fi
	;;
esac
