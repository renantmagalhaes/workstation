#!/bin/bash
#
# Entry point.
#   ./install.sh                 interactive menu
#   ./install.sh <module>...     run modules/<module>.sh directly (e.g. ./install.sh mangowm keyd)
#   ./install.sh <profile>       run profiles/<profile>.sh (desktop | wsl | macos)
#   ./install.sh --list          list profiles and modules
#
set -e
source "$(dirname "${BASH_SOURCE[0]}")/lib/common.sh"

require_not_root
cd "$REPO_DIR"
ensure_dotfiles_link

describe() { sed -n '2s/^# \{0,1\}//p' "$1"; }

list() {
	echo "Profiles (detected: $(detect_platform)):"
	for f in profiles/*.sh; do printf '  %-16s %s\n' "$(basename "$f" .sh)" "$(describe "$f")"; done
	echo
	echo "Modules:"
	for f in modules/*.sh; do printf '  %-16s %s\n' "$(basename "$f" .sh)" "$(describe "$f")"; done
}

run_profile() {
	local f="$REPO_DIR/profiles/$1.sh"
	[ -f "$f" ] || die "No profile for '$1' (detected platform). Supported: openSUSE, Debian, WSL, macOS."
	bash "$f"
}

if [ $# -gt 0 ]; then
	case "$1" in
	--list | -l) list ;;
	-h | --help) sed -n '3,8p' "$0" | sed 's/^# \{0,1\}//' ;;
	*)
		sudo_keepalive
		if [ $# -eq 1 ] && [ -f "profiles/$1.sh" ]; then
			run_profile "$1"
		else
			run_modules "$@"
		fi
		;;
	esac
	exit 0
fi

cat <<"EOF"
                    ██████  ████████ ███    ███
                    ██   ██    ██    ████  ████
                    ██████     ██    ██ ████ ██
                    ██   ██    ██    ██  ██  ██
                    ██   ██    ██    ██      ██


██     ██  ██████  ██████  ██   ██ ███████ ████████  █████  ████████ ██  ██████  ███    ██
██     ██ ██    ██ ██   ██ ██  ██  ██         ██    ██   ██    ██    ██ ██    ██ ████   ██
██  █  ██ ██    ██ ██████  █████   ███████    ██    ███████    ██    ██ ██    ██ ██ ██  ██
██ ███ ██ ██    ██ ██   ██ ██  ██       ██    ██    ██   ██    ██    ██ ██    ██ ██  ██ ██
 ███ ███   ██████  ██   ██ ██   ██ ███████    ██    ██   ██    ██    ██  ██████  ██   ████
EOF

cat <<EOF


#### Menu Selector ####
 1) Full setup for this machine (detected: $(detect_platform), $DISTRO)

#### Individual Packages ####
 2) Tmux
 3) ZSH
 4) Neovim
 5) Kitty
 6) Dev apps
 7) DevOps tools
 8) Security tools

 ==== UTILS ====
 21) VirtualBox Extension Pack
 22) 1Password
 23) VPN client
 24) Git config

 ==== Window Manager ====
 31) MangoWM (openSUSE / Debian)
 32) Update MangoWM
 33) Keyd (Super-tap launcher)

 ==== NIX ====
 41) Nix package manager
 42) NIX base packages
 43) NIX extra packages

 ==== EXTRA ====
 91) Custom grub2 screen
 ===============

 0) Exit

Tip: ./install.sh --list shows every module; ./install.sh <module> runs one.
EOF

read -r n
case $n in 0 | "") ;; *) sudo_keepalive ;; esac
case $n in
1) run_profile "$(detect_platform)" ;;
2) run_modules tmux ;;
3) run_modules zsh ;;
4) run_modules nvim ;;
5) run_modules kitty ;;
6) run_modules dev-apps ;;
7) run_modules devops ;;
8) run_modules security ;;
21) bash "$REPO_DIR/utils/virtualization/virtualbox/virtualbox-ext-pack.sh" ;;
22) bash "$REPO_DIR/utils/1password/install-1password.sh" ;;
23) run_modules vpn ;;
24) run_modules git-config ;;
31) run_modules mangowm ;;
32) run_modules mangowm-update ;;
33) run_modules keyd ;;
41) run_modules nix ;;
42) run_module nix-packages base ;;
43) run_module nix-packages extra ;;
91) sudo bash "$REPO_DIR/utils/grub2-customizer/custom-grub2.sh" ;;
0) echo "Bye" ;;
*) echo "Invalid option" ;;
esac
