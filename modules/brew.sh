#!/bin/bash
# Homebrew (Linux or macOS) + the CLI tools in packages/brew/cli.txt.
set -e
source "$(dirname "${BASH_SOURCE[0]}")/../lib/common.sh"

load_brew
if ! has_cmd brew; then
	# NONINTERACTIVE: no "Press RETURN" prompt; uses the sudo timestamp from sudo_keepalive
	NONINTERACTIVE=1 /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
	if [ "$DISTRO" = macos ]; then
		shellenv='eval "$(/opt/homebrew/bin/brew shellenv)"'
		rc_files=("$HOME/.zprofile")
	else
		shellenv='eval "$(/home/linuxbrew/.linuxbrew/bin/brew shellenv)"'
		rc_files=("$HOME/.zprofile" "$HOME/.profile")
	fi
	for rc in "${rc_files[@]}"; do
		grep -qF "$shellenv" "$rc" 2>/dev/null || echo "$shellenv" >>"$rc"
	done
	load_brew
fi

brew_install_group cli
