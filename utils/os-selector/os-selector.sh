#!/bin/bash
# Detect OS / WSL environment and launch the matching setup script.

set -e

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
cd "$REPO_DIR"

check_cmd() {
	command -v "$1" >/dev/null 2>&1
}

is_wsl() {
	grep -qiE '(microsoft|wsl)' /proc/sys/kernel/osrelease 2>/dev/null && return 0
	[[ -n "${WSL_INTEROP:-}" || -n "${WSL_DISTRO_NAME:-}" ]] && return 0
	check_cmd wsl.exe && return 0
	check_cmd explorer.exe && return 0
	return 1
}

macos_check="$(uname -s | tr '[:upper:]' '[:lower:]')"

if is_wsl; then
	if check_cmd apt-get; then
		echo "WSL (Debian/Ubuntu) detected. Running wsl-deb.sh..."
		bash "$REPO_DIR/OperatingSystem/wsl-deb.sh"
	elif check_cmd zypper; then
		echo "WSL (openSUSE) detected. Running wsl-zypper.sh..."
		bash "$REPO_DIR/OperatingSystem/wsl-zypper.sh"
	else
		echo "WSL detected, but package manager is not supported (expected apt-get or zypper)."
		exit 1
	fi
elif check_cmd apt-get; then
	echo "Debian detected. Running 0-debian-system.sh (with MangoWM)..."
	bash "$REPO_DIR/OperatingSystem/0-debian-system.sh"
elif check_cmd zypper; then
	echo "openSUSE detected. Running 2-opensuse-system.sh (with MangoWM)..."
	bash "$REPO_DIR/OperatingSystem/2-opensuse-system.sh"
elif check_cmd sw_vers && [[ "$macos_check" == "darwin" ]]; then
	echo "macOS detected. Running macos.sh..."
	bash "$REPO_DIR/OperatingSystem/macos.sh"
else
	echo "System not supported (supported: openSUSE, Debian, WSL on openSUSE/Debian, macOS)."
	exit 1
fi
