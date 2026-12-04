#!/bin/bash
#
# MangoWM Installation Script for openSUSE & Debian
# Builds wlroots, scenefx, mangowm, and quickshell (Debian) from source,
# plus whichever of wayland/wayland-protocols/libdrm/xkbcommon/pixman the distro's
# own packages are too old to satisfy (each is version-gated, see below).
# Also installs the runtime dependencies dotfiles/mangowm uses. Meant to run after
# the full workstation setup (os-selector.sh), which provides nix, flatpak/CopyQ and kitty.
#

set -e

SCRIPT_DIR=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
WORKSTATION_DIR=$(cd "$SCRIPT_DIR/.." && pwd)
DOTFILES_DIR="$WORKSTATION_DIR/dotfiles"
CORE_DIR="$HOME/GIT-REPOS/CORE"

check_cmd() {
  command -v "$1" 2>/dev/null
}

echo "#################################"
echo "#     MangoWM Installation      #"
echo "#################################"
echo ""

# Prevent running as root
if [ "$(id -u)" = "0" ]; then
  echo "❌ Do not run this script as root"
  exit 1
fi

OS=""
if check_cmd zypper; then
  OS="opensuse"
  echo "✅ openSUSE detected"
elif check_cmd apt-get; then
  OS="debian"
  echo "✅ Debian/Ubuntu detected"
else
  echo "❌ This script only supports openSUSE and Debian"
  exit 1
fi

echo "🔗 Setting up main dotfiles symlink..."
DOTFILES="$HOME/.dotfiles"
if [[ ! -L "$DOTFILES" ]] || [[ "$(readlink "$DOTFILES")" != "$DOTFILES_DIR" ]]; then
  ln -sfn "$DOTFILES_DIR" "$DOTFILES"
  echo "✅ Main dotfiles symlink created"
fi

echo "📂 Setting up working directory at $CORE_DIR..."
mkdir -p "$CORE_DIR"

if [ "$OS" = "opensuse" ]; then
  echo "📦 Adding QuickShell repository..."
  sudo zypper addrepo https://download.opensuse.org/repositories/home:AvengeMedia:danklinux/openSUSE_Tumbleweed/home:AvengeMedia:danklinux.repo || true
  echo "🔄 Refreshing zypper repositories..."
  sudo zypper refresh

  echo "📦 Installing build dependencies (wlroots, scenefx, mango)..."
  sudo zypper install -y \
    wayland-devel \
    wayland-protocols-devel \
    libinput-devel \
    libdrm-devel \
    libxkbcommon-devel \
    libxkbregistry-devel \
    libpixman-1-0-devel \
    libdisplay-info-devel \
    libliftoff-devel \
    hwdata \
    seatd \
    seatd-devel \
    pcre2-devel \
    xwayland-devel \
    libxcb-devel \
    xcb-util-cursor-devel \
    systemd-devel \
    libgbm-devel \
    glslang-devel \
    vulkan-devel \
    cJSON-devel \
    pipewire-devel \
    libexpat-devel \
    libffi-devel \
    libxml2-devel \
    libpciaccess-devel \
    bison \
    meson \
    ninja \
    git \
    gcc \
    gcc-c++ \
    pkgconf-pkg-config

  # Packages dotfiles/mangowm calls at runtime
  echo "📦 Installing runtime dependencies..."
  sudo zypper install -y \
    quickshell \
    awww \
    swaybg \
    hyprlock \
    grim \
    slurp \
    swappy \
    wl-clipboard \
    cliphist \
    wlr-randr \
    wtype \
    xdotool \
    ImageMagick \
    jq \
    curl \
    sensors \
    pciutils \
    acl \
    upower \
    bluez \
    NetworkManager \
    power-profiles-daemon \
    wireplumber \
    pulseaudio-utils \
    pamixer \
    playerctl \
    libnotify-tools \
    mate-polkit \
    xdg-desktop-portal \
    xdg-desktop-portal-gtk \
    xdg-desktop-portal-wlr \
    xdg-utils \
    flatpak \
    kdeconnect-kde \
    nautilus \
    lxappearance \
    kvantum-qt6 \
    kvantum-manager \
    papirus-icon-theme \
    breeze5-cursors \
    sassc \
    python3

  # Names that depend on the current python / font packaging; install one by one
  # so a renamed package only warns instead of aborting the whole setup.
  for pkg in python3-evdev NetworkManager-connection-editor pipewire-pulseaudio 'font(inter)' 'font(adwaitasans)'; do
    sudo zypper install -y "$pkg" || echo "⚠️ Could not install $pkg, install it manually"
  done
elif [ "$OS" = "debian" ]; then
  echo "🔄 Refreshing apt repositories..."
  sudo apt-get update

  echo "📦 Installing build dependencies (wlroots, scenefx, mango, quickshell)..."
  sudo apt-get install -y \
    build-essential \
    cmake \
    meson \
    ninja-build \
    git \
    pkgconf \
    libcli11-dev \
    libjemalloc-dev \
    libdrm-dev \
    libgbm-dev \
    libwayland-dev \
    wayland-protocols \
    libinput-dev \
    libdisplay-info-dev \
    libliftoff-dev \
    hwdata \
    seatd \
    libseat-dev \
    libpcre2-dev \
    xwayland \
    libxcb1-dev \
    libxcb-composite0-dev \
    libxcb-render0-dev \
    libxcb-randr0-dev \
    libxcb-shape0-dev \
    libxcb-xfixes0-dev \
    libxcb-dri3-dev \
    libxcb-res0-dev \
    libxcb-render-util0-dev \
    libxcb-ewmh-dev \
    libxcb-icccm4-dev \
    libxcb-xinput-dev \
    libxcb-xkb-dev \
    libxcb-xrm-dev \
    libxcb-image0-dev \
    libxcb-errors-dev \
    libx11-xcb-dev \
    libsystemd-dev \
    glslang-tools \
    libcjson-dev \
    libgles-dev \
    libegl-dev \
    libpipewire-0.3-dev \
    libpam0g-dev \
    libpolkit-gobject-1-dev \
    libpolkit-agent-1-dev \
    libglib2.0-dev \
    libxkbregistry-dev \
    libexpat1-dev \
    libffi-dev \
    libxml2-dev \
    libpciaccess-dev \
    libdbus-1-dev \
    libunwind-dev \
    libdwarf-dev \
    libvulkan-dev \
    spirv-tools \
    qt6-base-dev \
    qt6-base-private-dev \
    qt6-declarative-dev \
    qt6-declarative-private-dev \
    qt6-shadertools-dev \
    qt6-wayland \
    qt6-wayland-dev \
    qt6-svg-dev \
    bison \
    qt6-wayland-private-dev

  # Packages dotfiles/mangowm calls at runtime.
  # The qml6-module-* packages are what the QuickShell configs import; a source build
  # of quickshell does not pull them in.
  echo "📦 Installing runtime dependencies..."
  sudo apt-get install -y \
    qml6-module-qtquick \
    qml6-module-qtquick-window \
    qml6-module-qtquick-layouts \
    qml6-module-qtquick-controls \
    qml6-module-qtquick-effects \
    qml6-module-qtquick-shapes \
    qml6-module-qtqml-workerscript \
    qml6-module-qt-labs-folderlistmodel \
    swaybg \
    swaylock \
    slurp \
    swappy \
    wl-clipboard \
    cliphist \
    wlr-randr \
    wtype \
    xdotool \
    imagemagick \
    jq \
    curl \
    lm-sensors \
    pciutils \
    acl \
    upower \
    bluez \
    network-manager \
    nm-connection-editor \
    power-profiles-daemon \
    wireplumber \
    pipewire-pulse \
    pulseaudio-utils \
    pamixer \
    playerctl \
    libnotify-bin \
    mate-polkit \
    xdg-desktop-portal \
    xdg-desktop-portal-gtk \
    xdg-desktop-portal-wlr \
    xdg-utils \
    flatpak \
    kdeconnect \
    nautilus \
    lxappearance \
    qt-style-kvantum \
    papirus-icon-theme \
    breeze-cursor-theme \
    fonts-inter \
    sassc \
    python3 \
    python3-evdev

  # Debian ships grim 1.4.0, which lacks -T (per-toplevel capture) used by the overview previews.
  # Nix provides grim >= 1.5.0.
  if check_cmd nix; then
    echo "📦 Installing grim >= 1.5 via nix (Debian's grim is too old for overview previews)..."
    nix --extra-experimental-features 'nix-command flakes' profile add nixpkgs#grim
    # The mango session's PATH doesn't include ~/.nix-profile/bin, so keybinds and quickshell
    # wouldn't find grim. /usr/local/bin is on that PATH.
    sudo ln -sf "$HOME/.nix-profile/bin/grim" /usr/local/bin/grim

    # awww (wallpaper daemon) isn't packaged for Debian either
    echo "📦 Installing awww via nix..."
    nix --extra-experimental-features 'nix-command flakes' profile add nixpkgs#awww
    sudo ln -sf "$HOME/.nix-profile/bin/awww" /usr/local/bin/awww
    sudo ln -sf "$HOME/.nix-profile/bin/awww-daemon" /usr/local/bin/awww-daemon
  else
    echo "⚠️ nix not found: install nix, then run 'nix profile add nixpkgs#grim nixpkgs#awww' and link them into /usr/local/bin"
  fi
fi

# GTK theme set by GTK_THEME in envs.conf
if [ -d "$HOME/.themes/Graphite-Dark" ] || [ -d /usr/share/themes/Graphite-Dark ]; then
  echo "ℹ️ Graphite GTK theme already installed, skipping."
else
  echo "🎨 Installing Graphite GTK theme..."
  if [ -d "$CORE_DIR/Graphite-gtk-theme" ]; then
    git -C "$CORE_DIR/Graphite-gtk-theme" pull
  else
    git clone https://github.com/vinceliuice/Graphite-gtk-theme.git "$CORE_DIR/Graphite-gtk-theme"
  fi
  bash "$CORE_DIR/Graphite-gtk-theme/install.sh" --tweaks black normal rimless
fi

# Homebrew (linuxbrew) path cleanup and pkg-config sanitization
CLEAN_PATH=$(echo "$PATH" | tr ':' '\n' | grep -v linuxbrew | paste -sd: -)

echo "🧹 Checking for stray Homebrew-poisoned pkg-config files..."
for pc in /usr/lib*/pkgconfig/fmt.pc /usr/lib*/pkgconfig/spdlog.pc /usr/lib/*/pkgconfig/fmt.pc /usr/lib/*/pkgconfig/spdlog.pc; do
  if [ -f "$pc" ] && grep -q "linuxbrew" "$pc" 2>/dev/null; then
    echo "⚠️ Removing stray $pc (references linuxbrew, leftover from a previous build)"
    sudo rm -f "$pc"
  fi
done

# Helper function to clone/update and build Meson projects
build_meson_project() {
  local name="$1" repo_url="$2" ref="$3"
  shift 3
  local meson_opts=("$@")

  echo "📥 Cloning and building $name (ref: $ref)..."
  cd "$CORE_DIR"
  if [ -d "$name" ]; then
    echo "ℹ️ $name directory already exists, updating repo..."
    cd "$name"
    git fetch --all
    git checkout "$ref"
    if [ "$ref" = "master" ] || [ "$ref" = "main" ]; then
      git pull
    fi
  else
    git clone "$repo_url" "$name"
    cd "$name"
    git checkout "$ref"
  fi
  if [ -d "build" ]; then
    echo "🧹 Cleaning previous build directory..."
    sudo rm -rf build
  fi
  PATH="$CLEAN_PATH" meson setup build -Dprefix=/usr "${meson_opts[@]}"
  PATH="$CLEAN_PATH" ninja -C build
  sudo ninja -C build install
}

# Helper function to clone/update and build CMake projects (e.g., QuickShell)
build_cmake_project() {
  local name="$1" repo_url="$2" ref="$3"

  echo "📥 Cloning and building $name via CMake (ref: $ref)..."
  cd "$CORE_DIR"
  if [ -d "$name" ]; then
    echo "ℹ️ $name directory already exists, updating repo..."
    cd "$name"
    git fetch --all
    git checkout "$ref"
    if [ "$ref" = "master" ] || [ "$ref" = "main" ]; then
      git pull
    fi
  else
    git clone "$repo_url" "$name"
    cd "$name"
    git checkout "$ref"
  fi
  if [ -d "build" ]; then
    echo "🧹 Cleaning previous build directory..."
    sudo rm -rf build
  fi
  PATH="$CLEAN_PATH" cmake -B build -G Ninja \
    -DCMAKE_BUILD_TYPE=Release \
    -DVENDOR_CPPTRACE=ON
  PATH="$CLEAN_PATH" cmake --build build
  sudo cmake --install build
}

# Version-gated dependency builds
if pkg-config --atleast-version=1.24.0 wayland-server 2>/dev/null; then
  echo "ℹ️ wayland-server >= 1.24.0 already installed, skipping."
else
  build_meson_project wayland https://gitlab.freedesktop.org/wayland/wayland.git 1.26.0 \
    -Dtests=false -Ddocumentation=false
fi

if pkg-config --atleast-version=1.47 wayland-protocols 2>/dev/null; then
  echo "ℹ️ wayland-protocols >= 1.47 already installed, skipping."
else
  build_meson_project wayland-protocols https://gitlab.freedesktop.org/wayland/wayland-protocols.git 1.49
fi

if pkg-config --atleast-version=2.4.129 libdrm 2>/dev/null; then
  echo "ℹ️ libdrm >= 2.4.129 already installed, skipping."
else
  build_meson_project libdrm https://gitlab.freedesktop.org/mesa/libdrm.git libdrm-2.4.134 \
    -Dtests=false -Dcairo-tests=disabled -Dman-pages=disabled -Dvalgrind=disabled
fi

if pkg-config --atleast-version=1.8.0 xkbcommon 2>/dev/null; then
  echo "ℹ️ xkbcommon >= 1.8.0 already installed, skipping."
else
  build_meson_project libxkbcommon https://github.com/xkbcommon/libxkbcommon.git xkbcommon-1.13.2
fi

if pkg-config --atleast-version=0.46.0 pixman-1 2>/dev/null; then
  echo "ℹ️ pixman-1 >= 0.46.0 already installed, skipping."
else
  build_meson_project pixman https://gitlab.freedesktop.org/pixman/pixman.git pixman-0.46.4 \
    -Ddemos=disabled -Dtests=disabled
fi

if [ -d /usr/include/wlroots-0.20 ] && [ -f /usr/include/wlroots-0.20/wlr/render/egl.h ]; then
  echo "ℹ️ wlroots already built and installed with EGL, skipping."
else
  build_meson_project wlroots https://gitlab.freedesktop.org/wlroots/wlroots.git 0.20.2
fi

if [ -d /usr/include/scenefx-0.5 ]; then
  echo "ℹ️ scenefx already built and installed, skipping."
else
  build_meson_project scenefx https://github.com/wlrfx/scenefx.git 0.5
fi

build_meson_project mango https://github.com/mangowm/mango.git main

# Build QuickShell from source on Debian
if [ "$OS" = "debian" ]; then
  if command -v quickshell >/dev/null 2>&1; then
    echo "ℹ️ QuickShell is already installed, skipping build."
  else
    build_cmake_project quickshell https://git.outfoxxed.me/outfoxxed/quickshell.git master
  fi
fi

link_config() {
  SRC="$1"
  DEST="$2"

  if [ ! -e "$SRC" ]; then
    echo "⚠️ Missing source: $SRC, skipping."
    return
  fi

  rm -rf "$DEST"
  ln -sfn "$SRC" "$DEST"
  echo "🔗 Linked $DEST → $SRC"
}

echo "📁 Linking configuration folders..."
mkdir -p "$HOME/.config"

link_config "$DOTFILES_DIR/mangowm" "$HOME/.config/mango"
link_config "$DOTFILES_DIR/mangowm/xdg-desktop-portal" "$HOME/.config/xdg-desktop-portal"

echo "⚙️ Creating swappy configuration..."
mkdir -p "$HOME/.config/swappy"
cat <<'EOF' >"$HOME/.config/swappy/config"
[Default]
save_dir=$HOME/Pictures/Screenshots
save_filename_format=Screenshot_%Y%m%d_%H%M%S.png
early_exit=true
EOF

if [ -d "$DOTFILES_DIR/mangowm/scripts" ]; then
  chmod +x "$DOTFILES_DIR/mangowm/scripts/"*.sh
  chmod +x "$DOTFILES_DIR/mangowm/scripts/"*.py
fi

echo "🔌 Installing udev rules (ProtoArc mouse, INZONE Buds battery access, uinput)..."
UDEV_RULE_DIR="$DOTFILES_DIR/mangowm/udev"
if [ -d "$UDEV_RULE_DIR" ]; then
  udev_rules_changed=0
  for rule_src in "$UDEV_RULE_DIR"/*.rules; do
    [ -e "$rule_src" ] || continue
    rule_name="$(basename "$rule_src")"
    rule_dest="/etc/udev/rules.d/$rule_name"
    if cmp -s "$rule_src" "$rule_dest" 2>/dev/null; then
      echo "ℹ️ $rule_name already up to date, skipping."
    else
      sudo cp "$rule_src" "$rule_dest"
      echo "✅ $rule_name installed"
      udev_rules_changed=1
    fi
  done
  if [ "$udev_rules_changed" -eq 1 ]; then
    sudo udevadm control --reload-rules
    sudo udevadm trigger
    echo "🔄 udev rules reloaded"
  fi
fi

# mouse_actions.py reads /dev/input/event* (group "input") and writes /dev/uinput
echo "👥 Ensuring $USER is in the input group..."
if id -nG "$USER" | tr ' ' '\n' | grep -qx input; then
  echo "ℹ️ $USER already in input group, skipping."
else
  sudo usermod -aG input "$USER"
  echo "✅ Added $USER to input group (log out and back in for it to apply)"
fi
echo uinput | sudo tee /etc/modules-load.d/uinput.conf >/dev/null

echo "#############################################################"
echo "##🎉 MangoWM installation and build completed successfully!##"
echo "#############################################################"
