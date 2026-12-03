#!/bin/bash
#
#?Site        :https://rtm.cc
#?Author      :Renan Toesqui Magalhães <renantmagalhaes@gmail.com>
#?                                     <https://github.com/renantmagalhaes>
#
# ---------------------------------------------------------------
# Debian Workstation Setup (MangoWM + QuickShell + DevSecTools)
# ---------------------------------------------------------------

set -e

# Root check
if [ "$(id -u)" = "0" ]; then
  echo "Don't run this script as root" >&2
  exit 1
fi

# Check if the user is a member of the sudo or adm group
if groups | grep -E -q "(^| )sudo($| )" || groups | grep -E -q "(^| )adm($| )" || groups | grep -E -q "(^| )root($| )"; then
  echo "User is a member of the sudo, adm or root group."
else
  echo "User is not a member of the sudo or adm group."
  exit 1
fi

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$REPO_DIR"

# Create git-folder
mkdir -p "$HOME/GIT-REPOS/CORE"

# Disable cdrom and enable contrib/non-free repositories when using traditional sources.list
if [ -f /etc/apt/sources.list ]; then
  sudo sed -i 's/deb\ cdrom/\#deb\ cdrom/g' /etc/apt/sources.list
  sudo sed -i 's/\bmain\b/main contrib non-free non-free-firmware/g' /etc/apt/sources.list
  sudo sed -i 's/contrib non-free non-free-firmware contrib non-free non-free-firmware/contrib non-free non-free-firmware/g' /etc/apt/sources.list
fi

# Update / upgrade
sudo apt-get update && sudo apt-get -y upgrade

# Dotfiles symlink
DOTFILES_DIR="$REPO_DIR/dotfiles"
if [[ ! -L "$HOME/.dotfiles" ]] || [[ "$(readlink "$HOME/.dotfiles")" != "$DOTFILES_DIR" ]]; then
  echo "🔗 Creating ~/.dotfiles symlink..."
  ln -sfn "$DOTFILES_DIR" "$HOME/.dotfiles"
fi

# Install base packages from Debian repo
sudo DEBIAN_FRONTEND=noninteractive apt-get -y install \
  wget zsh clementine strawberry breeze-cursor-theme dia vim nmap blender \
  fonts-powerline fonts-cantarell brasero gparted wireshark tmux curl net-tools \
  iproute2 vpnc-scripts network-manager-vpnc vpnc network-manager-vpnc-gnome \
  git idle fonts-hack-ttf htop meld dconf-cli openvpn network-manager-openvpn \
  nautilus nautilus-admin nautilus-data nautilus-share krita frei0r-plugins \
  audacity filezilla tree remmina remmina-plugin-rdp ffmpeg nload \
  gir1.2-gmenu-3.0 pwgen sysstat alacarte python3-pip gawk coreutils \
  gir1.2-gtop-2.0 lm-sensors cheese ncdu whois piper ratbagd timeshift adb \
  fastboot jp2a zip unrar-free bind9-dnsutils imagemagick apt-transport-https \
  ca-certificates flatpak xdg-desktop-portal xdg-desktop-portal-gtk xournal \
  evince jq pulseaudio-utils sassc gcc make nala python3-venv sqlite3 pipx \
  ruby-dev ntpsec ntpsec-ntpdate cifs-utils solaar nmon python-is-python3 \
  papirus-icon-theme cava ddcutil power-profiles-daemon btop kdeconnect \
  fastfetch || true

# Latest Go & Node
bash "$REPO_DIR/scripts/latest-go.sh"
bash "$REPO_DIR/scripts/latest-node.sh"

# Virtualization using KVM + QEMU + libvirt
sudo DEBIAN_FRONTEND=noninteractive apt-get -y install \
  qemu-system-x86 libvirt-clients libvirt-daemon libvirt-daemon-system \
  virtinst virt-manager bridge-utils ovmf

# VirtualBox (adjust codename if needed)
wget -O- -q https://download.virtualbox.org/virtualbox/debian/oracle_vbox_2016.asc | sudo gpg --dearmour --yes -o /usr/share/keyrings/oracle_vbox_2016.gpg
echo "deb [arch=amd64 signed-by=/usr/share/keyrings/oracle_vbox_2016.gpg] http://download.virtualbox.org/virtualbox/debian trixie contrib" | sudo tee /etc/apt/sources.list.d/virtualbox.list
sudo apt-get update
sudo apt-get install -y virtualbox-7.2 || true
sudo usermod -aG vboxusers "$USER" || true

# Docker Latest
sudo install -m 0755 -d /etc/apt/keyrings
sudo curl -fsSL https://download.docker.com/linux/debian/gpg -o /etc/apt/keyrings/docker.asc
sudo chmod a+r /etc/apt/keyrings/docker.asc
echo \
  "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.asc] https://download.docker.com/linux/debian \
  $(. /etc/os-release && echo "$VERSION_CODENAME") stable" |
  sudo tee /etc/apt/sources.list.d/docker.list >/dev/null
sudo apt-get update
sudo apt-get install -y docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin
sudo systemctl enable docker
sudo systemctl restart docker
sudo usermod -aG docker "$USER"

# Vivaldi Browser
sudo wget -qO- https://repo.vivaldi.com/archive/linux_signing_key.pub | sudo gpg --dearmor --yes -o /usr/share/keyrings/vivaldi-archive-keyring.gpg
echo "deb [signed-by=/usr/share/keyrings/vivaldi-archive-keyring.gpg arch=amd64] https://repo.vivaldi.com/archive/deb/ stable main" | sudo tee /etc/apt/sources.list.d/vivaldi.list
sudo apt-get update
sudo apt-get install -y vivaldi-snapshot

# Google Chrome
wget https://dl.google.com/linux/direct/google-chrome-stable_current_amd64.deb -O /tmp/google-chrome-stable_current_amd64.deb
sudo dpkg -i /tmp/google-chrome-stable_current_amd64.deb || sudo apt-get -f install -y
rm -f /tmp/google-chrome-stable_current_amd64.deb

# Visual Studio Code
wget --content-disposition https://go.microsoft.com/fwlink/?LinkID=760868 -O /tmp/visual_code_amd64.deb
sudo dpkg -i /tmp/visual_code_amd64.deb || sudo apt-get -f install -y
rm -f /tmp/visual_code_amd64.deb
if [ -f /etc/apt/sources.list.d/vscode.list ]; then
  sudo sed -i 's/,arm64,armhf//g' /etc/apt/sources.list.d/vscode.list
fi

# Google Antigravity
bash "$REPO_DIR/scripts/latest-antigravity.sh"

# Flatpak repo
sudo flatpak remote-add --if-not-exists flathub https://flathub.org/repo/flathub.flatpakrepo

# Install Nix (must happen before mangowm.sh so Debian gets grim >= 1.5 and awww)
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

# Brew
bash "$REPO_DIR/scripts/brew.sh"

# Flatpak apps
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

# Enable BT FastConnectable
if [ -f /etc/bluetooth/main.conf ]; then
  sudo sed -i 's/#FastConnectable = false/FastConnectable = true/' /etc/bluetooth/main.conf
fi

# Python pipx packages
pipx install virtualenv || true
pipx install virtualenvwrapper || true
pipx install pylint || true
pipx ensurepath || true

# Clean up apt
sudo apt-get -f install -y
sudo apt-get autoremove -y

echo "#################################"
echo "#                               #"
echo "#            rtm.cc             #"
echo "#     Please reboot your pc     #"
echo "#                               #"
echo "#################################"
