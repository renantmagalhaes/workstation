#!/bin/bash
# KVM / QEMU / libvirt and VirtualBox.
set -e
source "$(dirname "${BASH_SOURCE[0]}")/../lib/common.sh"

pkg_install_group virtualization

case "$DISTRO" in
opensuse)
	sudo systemctl enable libvirtd --now
	sudo usermod -aG libvirt "$USER"
	;;
debian)
	info "VirtualBox (Oracle repository)"
	codename=$(. /etc/os-release && echo "$VERSION_CODENAME")
	wget -O- -q https://download.virtualbox.org/virtualbox/debian/oracle_vbox_2016.asc |
		sudo gpg --dearmour --yes -o /usr/share/keyrings/oracle_vbox_2016.gpg
	echo "deb [arch=amd64 signed-by=/usr/share/keyrings/oracle_vbox_2016.gpg] http://download.virtualbox.org/virtualbox/debian $codename contrib" |
		sudo tee /etc/apt/sources.list.d/virtualbox.list >/dev/null
	sudo apt-get update
	pkg_install virtualbox-7.2 || warn "VirtualBox 7.2 not available for $codename"
	;;
esac

sudo usermod -aG vboxusers "$USER" || true
