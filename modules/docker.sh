#!/bin/bash
# Docker engine + compose: distro packages on openSUSE, Docker's own repo on Debian.
set -e
source "$(dirname "${BASH_SOURCE[0]}")/../lib/common.sh"

case "$DISTRO" in
opensuse) pkg_install_group docker ;;
debian)
	sudo install -m 0755 -d /etc/apt/keyrings
	retry 3 sudo curl -fsSL https://download.docker.com/linux/debian/gpg -o /etc/apt/keyrings/docker.asc
	sudo chmod a+r /etc/apt/keyrings/docker.asc
	echo "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.asc] https://download.docker.com/linux/debian $(. /etc/os-release && echo "$VERSION_CODENAME") stable" |
		sudo tee /etc/apt/sources.list.d/docker.list >/dev/null
	apt_get update
	pkg_install docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin
	;;
*) die "docker: unsupported distro '$DISTRO'" ;;
esac

sudo systemctl enable docker
sudo systemctl restart docker
sudo usermod -aG docker "$USER"
