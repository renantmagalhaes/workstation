#!/bin/bash
# MangoWM + QuickShell desktop (openSUSE Tumbleweed / Debian).
#
# Builds wlroots, scenefx and mango (and quickshell on Debian) from source, plus
# whichever of wayland/wayland-protocols/libdrm/xkbcommon/pixman the distro's own
# packages are too old for (each is version-gated below). Installs the runtime
# dependencies the dotfiles/mangowm configs call, links the config and sets up
# udev/uinput for the mouse and headset scripts.
#
# Debian needs nix (modules/nix.sh) for grim >= 1.5 and awww.
#
set -e
source "$(dirname "${BASH_SOURCE[0]}")/../lib/common.sh"
source "$REPO_DIR/lib/build.sh"

require_not_root
[ "$DISTRO" = opensuse ] || [ "$DISTRO" = debian ] || die "MangoWM: openSUSE and Debian only"
ensure_dotfiles_link
ensure_core_dir

# ---------------------------------------------------------------------------
# Packages
# ---------------------------------------------------------------------------
pkg_install_group mangowm-build
pkg_install_group mangowm-runtime

if [ "$DISTRO" = debian ]; then
	# Debian ships grim 1.4.0, which lacks -T (per-toplevel capture) used by the overview
	# previews, and doesn't package awww at all.
	load_nix
	require_cmd nix nix
	info "Installing grim >= 1.5 and awww via nix"
	nix --extra-experimental-features 'nix-command flakes' profile add nixpkgs#grim nixpkgs#awww
	# The mango session's PATH doesn't include ~/.nix-profile/bin; /usr/local/bin is on it.
	for bin in grim awww awww-daemon; do
		sudo ln -sf "$HOME/.nix-profile/bin/$bin" "/usr/local/bin/$bin"
	done
fi

# GTK theme set by GTK_THEME in envs.conf
if [ -d "$HOME/.themes/Graphite-Dark" ] || [ -d /usr/share/themes/Graphite-Dark ]; then
	info "Graphite GTK theme already installed, skipping"
else
	info "Installing Graphite GTK theme"
	clone_or_pull https://github.com/vinceliuice/Graphite-gtk-theme.git "$CORE_DIR/Graphite-gtk-theme"
	bash "$CORE_DIR/Graphite-gtk-theme/install.sh" --tweaks black normal rimless
fi

# ---------------------------------------------------------------------------
# Source builds
# ---------------------------------------------------------------------------
remove_brew_poisoned_pc

if pkg-config --atleast-version=1.24.0 wayland-server 2>/dev/null; then
	info "wayland-server >= 1.24.0 already installed, skipping"
else
	build_meson wayland https://gitlab.freedesktop.org/wayland/wayland.git 1.26.0 \
		-Dtests=false -Ddocumentation=false
fi

if pkg-config --atleast-version=1.47 wayland-protocols 2>/dev/null; then
	info "wayland-protocols >= 1.47 already installed, skipping"
else
	build_meson wayland-protocols https://gitlab.freedesktop.org/wayland/wayland-protocols.git 1.49
fi

if pkg-config --atleast-version=2.4.129 libdrm 2>/dev/null; then
	info "libdrm >= 2.4.129 already installed, skipping"
else
	build_meson libdrm https://gitlab.freedesktop.org/mesa/libdrm.git libdrm-2.4.134 \
		-Dtests=false -Dcairo-tests=disabled -Dman-pages=disabled -Dvalgrind=disabled
fi

if pkg-config --atleast-version=1.8.0 xkbcommon 2>/dev/null; then
	info "xkbcommon >= 1.8.0 already installed, skipping"
else
	build_meson libxkbcommon https://github.com/xkbcommon/libxkbcommon.git xkbcommon-1.13.2
fi

if pkg-config --atleast-version=0.46.0 pixman-1 2>/dev/null; then
	info "pixman-1 >= 0.46.0 already installed, skipping"
else
	build_meson pixman https://gitlab.freedesktop.org/pixman/pixman.git pixman-0.46.4 \
		-Ddemos=disabled -Dtests=disabled
fi

if [ -f /usr/include/wlroots-0.20/wlr/render/egl.h ]; then
	info "wlroots 0.20 already installed with EGL, skipping"
else
	build_meson wlroots https://gitlab.freedesktop.org/wlroots/wlroots.git 0.20.2
fi

if [ -d /usr/include/scenefx-0.5 ]; then
	info "scenefx already installed, skipping"
else
	build_meson scenefx https://github.com/wlrfx/scenefx.git 0.5
fi

build_meson mango "$MANGO_REPO" main

# openSUSE gets quickshell from the danklinux repo (see packages/opensuse/mangowm-runtime.txt)
if [ "$DISTRO" = debian ]; then
	if has_cmd quickshell; then
		info "QuickShell already installed, skipping build"
	else
		build_cmake quickshell https://git.outfoxxed.me/outfoxxed/quickshell.git master
	fi
fi

# ---------------------------------------------------------------------------
# Configuration
# ---------------------------------------------------------------------------
link_config "$DOTFILES_DIR/mangowm" "$HOME/.config/mango"
link_config "$DOTFILES_DIR/mangowm/xdg-desktop-portal" "$HOME/.config/xdg-desktop-portal"

mkdir -p "$HOME/.config/swappy"
cat <<'EOF' >"$HOME/.config/swappy/config"
[Default]
save_dir=$HOME/Pictures/Screenshots
save_filename_format=Screenshot_%Y%m%d_%H%M%S.png
early_exit=true
EOF

chmod +x "$DOTFILES_DIR/mangowm/scripts/"*.sh "$DOTFILES_DIR/mangowm/scripts/"*.py

# ---------------------------------------------------------------------------
# udev / uinput (ProtoArc mouse, INZONE Buds battery, mouse_actions.py virtual keyboard)
# ---------------------------------------------------------------------------
info "Installing udev rules"
udev_rules_changed=0
for rule_src in "$DOTFILES_DIR/mangowm/udev"/*.rules; do
	rule_dest="/etc/udev/rules.d/$(basename "$rule_src")"
	if ! cmp -s "$rule_src" "$rule_dest" 2>/dev/null; then
		sudo cp "$rule_src" "$rule_dest"
		ok "$(basename "$rule_src") installed"
		udev_rules_changed=1
	fi
done

echo uinput | sudo tee /etc/modules-load.d/uinput.conf >/dev/null
sudo modprobe uinput

if [ "$udev_rules_changed" -eq 1 ]; then
	sudo udevadm control --reload-rules
	sudo udevadm trigger
fi

# Fallback when the udev rule doesn't apply the group/mode to /dev/uinput
if [ "$(stat -c %G /dev/uinput)" != input ]; then
	warn "/dev/uinput is not group 'input' after the udev rule, adding a tmpfiles.d rule"
	echo "z /dev/uinput 0660 root input -" | sudo tee /etc/tmpfiles.d/uinput.conf >/dev/null
	sudo systemd-tmpfiles --create /etc/tmpfiles.d/uinput.conf
fi

# mouse_actions.py reads /dev/input/event* and writes /dev/uinput
if ! id -nG "$USER" | tr ' ' '\n' | grep -qx input; then
	sudo usermod -aG input "$USER"
	ok "Added $USER to the input group (log out and back in for it to apply)"
fi

ok "MangoWM installed"
