#!/bin/bash
# Distro repositories, package manager tuning and a full system upgrade.
set -e
source "$(dirname "${BASH_SOURCE[0]}")/../lib/common.sh"

case "$DISTRO" in
opensuse)
	info "Disabling PackageKit (it holds the zypper lock)"
	sudo systemctl stop packagekit 2>/dev/null || true
	sudo systemctl mask packagekit 2>/dev/null || true

	info "Parallel downloads (20 connections)"
	sudo mkdir -p /etc/zypp/zypp.conf.d
	sudo tee /etc/zypp/zypp.conf.d/downloads.conf >/dev/null <<'EOF'
[main]
download.max_concurrent_connections = 20
EOF

	info "Switching to the official CDN repositories, disabling source repos"
	pkg_install openSUSE-repos-Tumbleweed
	sudo zypper mr -d download.opensuse.org-oss 2>/dev/null || true
	sudo zypper mr -d 'Main Repository (Sources)' 2>/dev/null || true

	info "Upgrading (zypper dup)"
	sudo zypper --non-interactive refresh
	sudo zypper --non-interactive dup -y --auto-agree-with-licenses
	;;
debian)
	info "Enabling contrib / non-free components"
	if [ -f /etc/apt/sources.list ]; then
		sudo sed -i 's/^deb cdrom/#deb cdrom/' /etc/apt/sources.list
		sudo sed -i 's/\bmain\b/main contrib non-free non-free-firmware/g' /etc/apt/sources.list
		sudo sed -i 's/contrib non-free non-free-firmware contrib non-free non-free-firmware/contrib non-free non-free-firmware/g' /etc/apt/sources.list
	fi
	if [ -f /etc/apt/sources.list.d/debian.sources ]; then
		sudo sed -i 's/^Components: main$/Components: main contrib non-free non-free-firmware/' /etc/apt/sources.list.d/debian.sources
	fi

	info "Parallel downloads"
	sudo tee /etc/apt/apt.conf.d/99parallel >/dev/null <<'EOF'
Acquire::Queue-Mode "host";
Acquire::http::Pipeline-Depth "5";
EOF

	info "Upgrading"
	sudo apt-get update
	sudo DEBIAN_FRONTEND=noninteractive apt-get -y upgrade
	;;
*) die "repos: unsupported distro '$DISTRO'" ;;
esac
