#!/bin/bash
# Visual Studio Code from Microsoft's repository.
set -e
source "$(dirname "${BASH_SOURCE[0]}")/../lib/common.sh"

case "$DISTRO" in
opensuse)
	sudo rpm --import https://packages.microsoft.com/keys/microsoft.asc
	sudo zypper ar -cf https://packages.microsoft.com/yumrepos/vscode vscode || true
	sudo zypper --non-interactive refresh
	pkg_install code
	;;
debian)
	# The .deb registers Microsoft's apt repo for later updates
	wget 'https://go.microsoft.com/fwlink/?LinkID=760868' -O /tmp/vscode.deb
	sudo dpkg -i /tmp/vscode.deb || sudo apt-get -f install -y
	rm -f /tmp/vscode.deb
	if [ -f /etc/apt/sources.list.d/vscode.list ]; then
		sudo sed -i 's/,arm64,armhf//g' /etc/apt/sources.list.d/vscode.list
	fi
	;;
*) die "vscode: unsupported distro '$DISTRO'" ;;
esac
