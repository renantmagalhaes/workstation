#!/bin/bash
# OpenSSH server, opened in firewalld (openSUSE; Debian desktops don't get an SSH server).
set -e
source "$(dirname "${BASH_SOURCE[0]}")/../lib/common.sh"

if [ "$DISTRO" != opensuse ]; then
	info "sshd: openSUSE only, skipping"
	exit 0
fi

sudo systemctl enable --now sshd
sudo firewall-cmd --permanent --add-service=ssh || true
sudo firewall-cmd --reload || true
