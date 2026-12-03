#!/bin/bash
#
#?Site        :https://rtm.cc
#?Author      :Renan Toesqui Magalhães <renantmagalhaes@gmail.com>
#?                                     <https://github.com/renantmagalhaes>
#
# ---------------------------------------------------------------
# openSUSE Tumbleweed Workstation Setup (MangoWM + QuickShell)
# ---------------------------------------------------------------

set -e

# Root check
if [ "$(id -u)" = "0" ]; then
  echo "Don't run this script as root" >&2
  exit 1
fi

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$REPO_DIR"

# Disable packagekit
sudo systemctl stop packagekit || true
sudo systemctl mask packagekit || true

# Configure parallel downloads (20 concurrent connections for high-speed link)
sudo mkdir -p /etc/zypp/zypp.conf.d
sudo tee /etc/zypp/zypp.conf.d/downloads.conf >/dev/null <<'EOF'
[main]
download.max_concurrent_connections = 20
EOF

# Switch to official Fastly CDN repositories & disable source repos
sudo zypper in -y openSUSE-repos-Tumbleweed
sudo zypper mr -d download.opensuse.org-oss 2>/dev/null || true
sudo zypper mr -d 'Main Repository (Sources)' 2>/dev/null || true

# Update / upgrade (zypper dup is required for Tumbleweed)
sudo zypper refresh && sudo zypper dup -y

# Dotfiles symlink
DOTFILES_DIR="$REPO_DIR/dotfiles"
if [[ ! -L "$HOME/.dotfiles" ]] || [[ "$(readlink "$HOME/.dotfiles")" != "$DOTFILES_DIR" ]]; then
  echo "🔗 Creating ~/.dotfiles symlink..."
  ln -sfn "$DOTFILES_DIR" "$HOME/.dotfiles"
fi

# Install OPI
sudo zypper install -y opi

# Install packages from openSUSE repo
sudo zypper --non-interactive install -y \
  zsh clementine breeze5-cursors vim nmap blender brasero gparted wireshark \
  tmux curl vpnc git htop meld openvpn python3-pip gtk2-engines krita audacity \
  filezilla tree remmina nload pwgen sysstat alacarte fzf ffmpeg xclip unrar \
  zip awk net-tools coreutils ncdu whois piper openssl gnome-keyring telnet \
  openssh libstdc++-devel glibc-static net-tools-deprecated gcc-c++ sassc \
  virtualbox golang npm bc sqlite3 python3-pipx ruby ruby-devel nodejs make \
  libopenssl-devel sqlite3-devel cifs-utils cron kdeconnect-kde solaar \
  android-tools rustup libX11-devel libXcursor-devel papirus-icon-theme nmon \
  google-noto-sans-cjk-fonts python3-devel sensors xcb-util-cursor-devel \
  xdg-desktop-portal xdg-desktop-portal-gtk cava ddcutil power-profiles-daemon \
  btop fastfetch nautilus

# Install yarn
sudo npm install --global yarn

# Virtualization using KVM + QEMU + libvirt
sudo zypper install -y qemu libvirt virt-manager virt-install libvirt-daemon-config-network bridge-utils ovmf
sudo zypper -n install --type pattern kvm_server kvm_tools
sudo systemctl enable libvirtd --now
sudo usermod -aG libvirt "$USER"

# Development patterns
sudo zypper -n install --type pattern devel_basis

# VirtualBox & Piper groups
sudo usermod -aG vboxusers "$USER" || true
sudo usermod -aG games "$USER" || true

# SELinux permissive & uinput rules
sudo bash "$REPO_DIR/scripts/selinux.sh"

# Install Nix
bash "$REPO_DIR/scripts/nix-install.sh"

if [ -f "$HOME/.nix-profile/etc/profile.d/nix.sh" ]; then
  . "$HOME/.nix-profile/etc/profile.d/nix.sh"
elif [ -f "/etc/profile.d/nix.sh" ]; then
  . "/etc/profile.d/nix.sh"
else
  echo "Nix environment script not found."
  exit 1
fi

# Nix packages
bash "$REPO_DIR/OperatingSystem/nix-packages.sh"

# Docker
sudo zypper install -y docker docker-compose docker-compose-switch
sudo systemctl enable docker
sudo usermod -G docker -a "$USER"
sudo systemctl restart docker

# OpenSSH config
sudo systemctl start sshd
sudo systemctl enable sshd
sudo firewall-cmd --permanent --add-service=ssh || true
sudo firewall-cmd --reload || true

# Flatpak repo
sudo flatpak remote-add --if-not-exists flathub https://flathub.org/repo/flathub.flatpakrepo

# Python pipx utils
pipx install wheel || true
pipx install virtualenv virtualenvwrapper pylint || true
pipx ensurepath || true

# Vivaldi Browser
sudo rpm --import https://repo.vivaldi.com/stable/linux_signing_key.pub
sudo zypper ar -cf https://repo.vivaldi.com/archive/rpm/x86_64 vivaldi || true
sudo zypper in -y vivaldi-snapshot

# Google Chrome
sudo rpm --import https://dl.google.com/linux/linux_signing_key.pub
sudo zypper ar -cf https://dl.google.com/linux/chrome/rpm/stable/x86_64 google-chrome || true
sudo zypper in -y google-chrome-stable

# Zen Browser
bash <(curl -s https://updates.zen-browser.app/install.sh)

# Visual Studio Code
sudo rpm --import https://packages.microsoft.com/keys/microsoft.asc
sudo zypper ar -cf https://packages.microsoft.com/yumrepos/vscode vscode || true
sudo zypper in -y code

# Google Antigravity
bash "$REPO_DIR/scripts/latest-antigravity.sh"

# Create git-folder
mkdir -p "$HOME/GIT-REPOS/CORE"

# Brew & Flatpak
bash "$REPO_DIR/scripts/brew.sh"
bash "$REPO_DIR/scripts/flatpak.sh"

# MangoWM + QuickShell + Keyd
bash "$REPO_DIR/scripts/mangowm.sh"
bash "$REPO_DIR/scripts/keyd.sh"

# Core workflow tools & dotfiles
bash "$REPO_DIR/scripts/vim.sh"
bash "$REPO_DIR/scripts/fonts.sh"
bash "$REPO_DIR/scripts/tmux.sh"
bash "$REPO_DIR/scripts/zsh.sh"
bash "$REPO_DIR/scripts/kitty.sh"
bash "$REPO_DIR/utils/git-config/git-config.sh"
bash "$REPO_DIR/scripts/fd-ignore.sh"
bash "$REPO_DIR/scripts/btop.sh"

# Fastfetch
rm -rf "$HOME/.config/fastfetch"
ln -sfn "$REPO_DIR/dotfiles/fastfetch" "$HOME/.config/fastfetch"

# ClamAV
sudo zypper install -y clamav clamtk

echo "#################################"
echo "#                               #"
echo "#            rtm.cc             #"
echo "#     Please reboot your pc     #"
echo "#                               #"
echo "#################################"
