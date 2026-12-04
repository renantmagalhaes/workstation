#!/bin/bash
# OpenSSH server, enabled at boot and allowed through the firewall (firewalld or ufw, if present).
set -e
source "$(dirname "${BASH_SOURCE[0]}")/../lib/common.sh"

pkg_install_group sshd

# Debian's unit is ssh.service (sshd.service is only an alias, which can't be enabled)
case "$DISTRO" in
opensuse) service=sshd ;;
debian) service=ssh ;;
*) die "sshd: unsupported distro '$DISTRO'" ;;
esac
sudo systemctl enable --now "$service"

if has_cmd firewall-cmd; then
	sudo firewall-cmd --permanent --add-service=ssh || true
	sudo firewall-cmd --reload || true
elif has_cmd ufw; then
	sudo ufw allow ssh || true
fi
