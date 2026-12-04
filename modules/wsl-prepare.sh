#!/bin/bash
# First WSL step: enable systemd (restarts WSL the first time) and sync the clock.
set -e
source "$(dirname "${BASH_SOURCE[0]}")/../lib/common.sh"

is_wsl || die "wsl-prepare: not running under WSL"

had_wsl_conf=0
[ -f /etc/wsl.conf ] && had_wsl_conf=1

pkg_install_group wsl-prepare

if [ "$DISTRO" = debian ] && [ $had_wsl_conf = 0 ]; then
	sudo tee /etc/wsl.conf >/dev/null <<'EOF'
[boot]
systemd=true

# Allow launching Windows apps and add them to PATH
[interop]
appendWindowsPath=true

[automount]
enabled = true
EOF
fi

if [ $had_wsl_conf = 0 ]; then
	warn "systemd enabled in /etc/wsl.conf. WSL will shut down now; open it again and re-run ./install.sh"
	wsl.exe --shutdown
	exit 1
fi

case "$DISTRO" in
opensuse) sudo ntpdate pool.ntp.org || true ;;
debian) sudo ntpsec-ntpdate pool.ntp.org || true ;;
esac
