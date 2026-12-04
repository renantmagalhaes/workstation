#!/bin/bash
# GUI dev apps: DBeaver, Postman, ... (flatpaks on Linux, casks on macOS).
set -e
source "$(dirname "${BASH_SOURCE[0]}")/../lib/common.sh"

if [ "$DISTRO" = macos ]; then
	load_brew
	brew_install_group macos-dev-apps
else
	flatpak_install_group dev-apps
fi
