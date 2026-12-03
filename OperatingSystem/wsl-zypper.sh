#!/usr/bin/env bash
#
#?Site        :https://rtm.cc
#?Author      :Renan Toesqui Magalhães <renantmagalhaes@gmail.com>
#?                                     <https://github.com/renantmagalhaes>
#
# WSL2 openSUSE Tumbleweed Setup

# Root check
if [ "$(id -u)" = "0" ]; then
  echo "Don't run this script as root" >&2
  exit 1
fi

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$REPO_DIR"

# Check if /etc/wsl.conf exists and systemd is configured
if [ ! -f /etc/wsl.conf ]; then
  sudo zypper -n in --auto-agree-with-licenses -t pattern wsl_systemd
  sudo zypper -n in -t pattern wsl_gui
  wsl.exe --shutdown
else
  echo "systemd configured. Proceeding."
fi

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

# Refresh repos and upgrade system
sudo zypper ref && sudo zypper dup -y

# Dotfiles symlink
DOTFILES_DIR="$REPO_DIR/dotfiles"
if [[ ! -L "$HOME/.dotfiles" ]] || [[ "$(readlink "$HOME/.dotfiles")" != "$DOTFILES_DIR" ]]; then
  echo "🔗 Creating ~/.dotfiles symlink..."
  ln -sfn "$DOTFILES_DIR" "$HOME/.dotfiles"
fi

# Set tz
sudo zypper install -y ntp
sudo ntpdate pool.ntp.org || true

# Install packages from openSUSE repo
sudo zypper --non-interactive install -y \
  zsh vim curl net-tools net-tools-deprecated iproute2 git htop meld tree nload \
  pwgen sysstat xclip unrar unzip python3 python3-pip ncdu whois flatpak \
  fastfetch evince jq firefox bind-utils gcc-c++ rsync sassc gawk bc cron golang \
  npm libcap-progs sqlite3 python312-pipx cifs-utils ffmpeg python3-requests \
  nmon zoxide btop || true

# Install yarn
sudo npm install --global yarn

# Patterns
sudo zypper -n install --type pattern devel_basis

# Flatpak repo
sudo flatpak remote-add --if-not-exists flathub https://flathub.org/repo/flathub.flatpakrepo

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

# Brew
bash "$REPO_DIR/scripts/brew.sh"

# Fonts & Vim
bash "$REPO_DIR/scripts/fonts.sh"
bash "$REPO_DIR/scripts/vim.sh"

# Tmux (via brew for latest version on Tumbleweed)
/home/linuxbrew/.linuxbrew/bin/brew install tmux
sudo ln -sf /home/linuxbrew/.linuxbrew/bin/tmux /usr/bin/tmux
bash "$REPO_DIR/scripts/tmux.sh"

# Zsh
bash "$REPO_DIR/scripts/zsh.sh"

# Fastfetch
rm -rf "$HOME/.config/fastfetch"
ln -sfn "$REPO_DIR/dotfiles/fastfetch" "$HOME/.config/fastfetch"

# Btop
bash "$REPO_DIR/scripts/btop.sh"

# Git
bash "$REPO_DIR/utils/git-config/git-config.sh"

# Fix python default paths
sudo ln -sf /usr/bin/python3 /usr/bin/python
sudo ln -sf /usr/bin/pip3 /usr/bin/pip

# Python pipx packages
pipx install wheel || true
pipx install virtualenv virtualenvwrapper pylint || true
pipx ensurepath || true

# Create git-folder
mkdir -p "$HOME/GIT-REPOS/CORE"

# Fix ping
sudo setcap 'cap_net_raw+p' /bin/ping

# WSL config
write_wslconfig() {
  _target_dir="$1"
  [ -d "$_target_dir" ] || return 0
  echo "Configuring WSL (.wslconfig) for: $_target_dir"
  sudo tee "$_target_dir/.wslconfig" >/dev/null <<'EOF'
[wsl2]
memory=12GB # Limits VM memory in WSL 2
swap=0
#processors=4 # Makes the WSL 2 VM use 4 virtual processors
#localhostForwarding=true
networkingMode=mirrored
EOF
}

WIN_USER="${WIN_USER:-${WINDOWS_USER:-}}"
CONFIGURED_WSL=false
DETECTED_PROFILE=""

if [ -n "$WIN_USER" ]; then
  if [ -d "/mnt/c/Users/$WIN_USER" ]; then
    write_wslconfig "/mnt/c/Users/$WIN_USER"
    CONFIGURED_WSL=true
  elif [ -d "$WIN_USER" ]; then
    write_wslconfig "$WIN_USER"
    CONFIGURED_WSL=true
  else
    echo "Warning: Windows user directory for '$WIN_USER' not found."
  fi
else
  CMD_EXE=$(command -v cmd.exe 2>/dev/null || echo "/mnt/c/Windows/System32/cmd.exe")
  if [ -x "$CMD_EXE" ]; then
    WIN_PROFILE_RAW=$("$CMD_EXE" /c "echo %USERPROFILE%" 2>/dev/null | tr -d '\r\n')
    if [ -n "$WIN_PROFILE_RAW" ] && command -v wslpath >/dev/null 2>&1; then
      DETECTED_PROFILE=$(wslpath "$WIN_PROFILE_RAW" 2>/dev/null)
      if [ -d "$DETECTED_PROFILE" ]; then
        write_wslconfig "$DETECTED_PROFILE"
        CONFIGURED_WSL=true
      fi
    fi
    if [ "$CONFIGURED_WSL" = false ]; then
      WIN_NAME_RAW=$("$CMD_EXE" /c "echo %USERNAME%" 2>/dev/null | tr -d '\r\n ')
      if [ -n "$WIN_NAME_RAW" ] && [ -d "/mnt/c/Users/$WIN_NAME_RAW" ]; then
        DETECTED_PROFILE="/mnt/c/Users/$WIN_NAME_RAW"
        write_wslconfig "$DETECTED_PROFILE"
        CONFIGURED_WSL=true
      fi
    fi
  fi

  if [ -d "/mnt/c/Users" ]; then
    for udir in /mnt/c/Users/*; do
      [ -d "$udir" ] || continue
      ubase=$(basename "$udir")
      case "$ubase" in
      Public | Default | "Default User" | "All Users" | defaultuser* | desktop.ini)
        continue
        ;;
      *)
        if [ "$CONFIGURED_WSL" = true ] && [ "$udir" = "$DETECTED_PROFILE" ]; then
          continue
        fi
        write_wslconfig "$udir"
        CONFIGURED_WSL=true
        ;;
      esac
    done
  fi
fi

if [ "$CONFIGURED_WSL" = false ]; then
  echo "Warning: Could not detect Windows user profile directory. Skipping .wslconfig creation."
fi

# Set WSL default distro
wsl.exe --setdefault openSUSE-Tumbleweed || true

# Docker
sudo zypper install -y docker docker-compose docker-compose-switch
sudo systemctl enable docker
sudo usermod -G docker -a "$USER"
sudo systemctl restart docker

# fd - ignore patterns
bash "$REPO_DIR/scripts/fd-ignore.sh"

# Make tmux default shell
sudo usermod --shell /usr/bin/tmux "$USER"

# Set locale
sudo localectl set-locale LANG=en_US.UTF-8 || true

echo "#################################"
echo "#                               #"
echo "#            rtm.cc             #"
echo "#     Please reboot your pc     #"
echo "#                               #"
echo "#################################"
