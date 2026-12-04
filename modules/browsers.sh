#!/bin/bash
# Vivaldi (snapshot), Google Chrome and Zen Browser.
set -e
source "$(dirname "${BASH_SOURCE[0]}")/../lib/common.sh"

case "$DISTRO" in
opensuse)
	sudo rpm --import https://repo.vivaldi.com/stable/linux_signing_key.pub
	sudo zypper ar -cf https://repo.vivaldi.com/archive/rpm/x86_64 vivaldi || true
	sudo rpm --import https://dl.google.com/linux/linux_signing_key.pub
	sudo zypper ar -cf https://dl.google.com/linux/chrome/rpm/stable/x86_64 google-chrome || true
	sudo zypper --non-interactive refresh
	pkg_install vivaldi-snapshot google-chrome-stable
	;;
debian)
	wget -qO- https://repo.vivaldi.com/archive/linux_signing_key.pub |
		sudo gpg --dearmor --yes -o /usr/share/keyrings/vivaldi-archive-keyring.gpg
	echo "deb [signed-by=/usr/share/keyrings/vivaldi-archive-keyring.gpg arch=amd64] https://repo.vivaldi.com/archive/deb/ stable main" |
		sudo tee /etc/apt/sources.list.d/vivaldi.list >/dev/null
	apt_get update
	pkg_install vivaldi-snapshot

	wget https://dl.google.com/linux/direct/google-chrome-stable_current_amd64.deb -O /tmp/google-chrome.deb
	apt_get install /tmp/google-chrome.deb
	rm -f /tmp/google-chrome.deb
	;;
*) die "browsers: unsupported distro '$DISTRO'" ;;
esac

# Zen: upstream tarball into ~/.tarball-installations, launcher in ~/.local/bin (same on every distro)
# Its installer creates ~/.local/bin without -p, so it fails for a user that has no ~/.local yet
mkdir -p "$HOME/.local/bin" "$HOME/.local/share/applications"
run_remote_installer bash https://updates.zen-browser.app/install.sh
