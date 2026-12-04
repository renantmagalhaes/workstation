#!/bin/bash
# Put SELinux in permissive mode, now and after reboots (openSUSE; skipped where SELinux isn't installed).
set -e
source "$(dirname "${BASH_SOURCE[0]}")/../lib/common.sh"

if ! has_cmd getenforce; then
	info "SELinux tools not found, skipping"
	exit 0
fi

status=$(getenforce)
info "SELinux is $status"
if [ "$status" = "Disabled" ]; then
	warn "SELinux is disabled; nothing to switch to permissive until it is enabled and the machine rebooted"
	exit 0
fi

sudo setenforce 0
ok "SELinux is now $(getenforce)"

[ -f /etc/selinux/config ] || die "/etc/selinux/config not found"
sudo sed -i 's/^SELINUX=.*/SELINUX=permissive/' /etc/selinux/config
ok "SELINUX=permissive set for future boots"
