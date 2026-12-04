#!/bin/bash
# Interactive: install NordVPN, Windscribe or ProtonVPN.
set -e
source "$(dirname "${BASH_SOURCE[0]}")/../lib/common.sh"

[ "$DISTRO" = opensuse ] || [ "$DISTRO" = debian ] || die "vpn: openSUSE and Debian only"

echo "Which VPN do you want to install?"
echo "  1) NordVPN"
echo "  2) Windscribe"
echo "  3) ProtonVPN"
read -rp "Choice [1-3]: " choice

case "$choice" in
1)
	run_remote_installer sh https://downloads.nordcdn.com/apps/linux/install.sh
	pkg_install nordvpn-gui
	sudo usermod -aG nordvpn "$USER"
	sudo systemctl enable --now nordvpnd.service
	sudo nordvpn set lan-discovery enabled
	sudo nordvpn whitelist add port 53
	;;
2)
	if [ "$DISTRO" = debian ]; then
		curl -L -o /tmp/windscribe.deb https://windscribe.com/install/desktop/linux_deb_x64
		apt_get install /tmp/windscribe.deb
	else
		pkg_install libcap-progs
		curl -L -o /tmp/windscribe.rpm https://windscribe.com/install/desktop/linux_rpm_opensuse_x64
		sudo rpm -i /tmp/windscribe.rpm
	fi
	;;
3)
	if [ "$DISTRO" = debian ]; then
		curl -L -o /tmp/protonvpn-stable.deb https://repo.protonvpn.com/debian/dists/stable/main/binary-all/protonvpn-stable-release_1.0.8_all.deb
		apt_get install /tmp/protonvpn-stable.deb
		apt_get update
		pkg_install proton-vpn-gnome-desktop
	else
		pkg_install protonvpn-cli protonvpn-gui
	fi
	;;
*) die "Invalid choice" ;;
esac

ok "VPN client installed"
