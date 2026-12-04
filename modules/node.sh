#!/bin/bash
# Node.js + yarn: distro package on openSUSE, NodeSource "current" on Debian.
set -e
source "$(dirname "${BASH_SOURCE[0]}")/../lib/common.sh"

case "$DISTRO" in
opensuse) pkg_install_group node ;;
debian)
	curl -fsSL https://deb.nodesource.com/setup_current.x | sudo -E bash -
	pkg_install nodejs
	;;
*) die "node: unsupported distro '$DISTRO'" ;;
esac

sudo npm install --global yarn

echo "Node.js $(node --version), npm $(npm --version)"
