#!/bin/bash
set -e

# Root Verification
if [ "$(id -u)" = "0" ]; then
	echo "Don't run this script as root" >&2
	exit 1
fi

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$REPO_DIR"

# Menu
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
echo ""
echo ""

# Bootstrap ~/.dotfiles symlink
DOTFILES_DIR="$REPO_DIR/dotfiles"
if [[ ! -L "$HOME/.dotfiles" ]] || [[ "$(readlink "$HOME/.dotfiles")" != "$DOTFILES_DIR" ]]; then
	echo "Checking ~/.dotfiles symlink..."
	ln -sfn "$DOTFILES_DIR" "$HOME/.dotfiles"
	echo "Symlink created: ~/.dotfiles -> $DOTFILES_DIR"
fi

echo "#### Menu Selector ####"
echo " 1) Full Workstation setup (openSUSE / Debian / WSL / macOS)"
echo ""
echo "#### Individual Packages ####"
echo " 2) Install Tmux"
echo " 3) Install ZSH setup"
echo " 4) Install Neovim setup"
echo " 5) Install Kitty"
echo " 6) Install DEV Tools"
echo " 7) Install DevOps Tools"
echo " 8) Install Security Tools"
echo ""
echo " ==== UTILS ===="
echo " 21) VirtualBox Extension Pack"
echo " 22) 1Password"
echo " 23) VPN Provider"
echo " 24) Git Config"
echo ""
echo " ==== Window Manager ===="
echo " 31) MangoWM (openSUSE / Debian)"
echo " 32) Update MangoWM"
echo " 33) Keyd (Super-tap launcher)"
echo ""
echo " ==== NIX ===="
echo " 41) Nix package manager"
echo " 42) Install NIX BASE packages"
echo " 43) Install NIX extra packages"
echo ""
echo " ==== EXTRA ===="
echo " 91) Custom grub2 screen"
echo " 99) Post-Installation Instructions"
echo " ==============="
echo ""
echo " 0) Exit"

read -r n
case $n in
1) bash "$REPO_DIR/utils/os-selector/os-selector.sh" ;;
2) bash "$REPO_DIR/scripts/tmux.sh" ;;
3) bash "$REPO_DIR/scripts/zsh.sh" ;;
4) bash "$REPO_DIR/scripts/vim.sh" ;;
5) bash "$REPO_DIR/scripts/kitty.sh" ;;
6) bash "$REPO_DIR/DevSecTools/software.sh" ;;
7) bash "$REPO_DIR/DevSecTools/devops.sh" ;;
8) bash "$REPO_DIR/DevSecTools/security.sh" ;;
# ===================================================================================
21) bash "$REPO_DIR/utils/virtualization/virtualbox/virtualbox-ext-pack.sh" ;;
22) bash "$REPO_DIR/utils/1password/install-1password.sh" ;;
23) bash "$REPO_DIR/scripts/vpn-client.sh" ;;
24) bash "$REPO_DIR/utils/git-config/git-config.sh" ;;
# ===================================================================================
31) bash "$REPO_DIR/scripts/mangowm.sh" ;;
32) bash "$REPO_DIR/scripts/update_mango.sh" ;;
33) bash "$REPO_DIR/scripts/keyd.sh" ;;
# ===================================================================================
41) bash "$REPO_DIR/scripts/nix-install.sh" ;;
42) bash "$REPO_DIR/OperatingSystem/nix-basesystem.sh" ;;
43) bash "$REPO_DIR/OperatingSystem/nix-packages.sh" ;;
# ===================================================================================
91) sudo bash "$REPO_DIR/utils/grub2-customizer/custom-grub2.sh" ;;
# ===================================================================================
99) bash "$REPO_DIR/utils/post-install/env-detector.sh" ;;
# ===================================================================================
0) echo "Bye" && exit 0 ;;
# ===================================================================================
*) echo "Invalid option" ;;
esac
