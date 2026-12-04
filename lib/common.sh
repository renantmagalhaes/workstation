#!/bin/bash
#
# Shared helpers for install.sh, profiles/ and modules/.
# Source it; don't run it:  source "$(dirname "${BASH_SOURCE[0]}")/../lib/common.sh"
#

[ -n "${_WORKSTATION_COMMON:-}" ] && return 0
_WORKSTATION_COMMON=1

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
DOTFILES_DIR="$REPO_DIR/dotfiles"
MODULES_DIR="$REPO_DIR/modules"
PACKAGES_DIR="$REPO_DIR/packages"
CORE_DIR="$HOME/GIT-REPOS/CORE"

# ---------------------------------------------------------------------------
# Output
# ---------------------------------------------------------------------------
info() { echo "==> $*"; }
ok() { echo "✅ $*"; }
warn() { echo "⚠️  $*" >&2; }
die() {
	echo "❌ $*" >&2
	exit 1
}

has_cmd() { command -v "$1" >/dev/null 2>&1; }

# require_cmd CMD MODULE: stop with a pointer to the module that provides CMD
require_cmd() {
	has_cmd "$1" || die "'$1' not found. Run the '$2' module first (./install.sh)."
}

require_not_root() {
	[ "$(id -u)" != "0" ] || die "Don't run this as root"
}

# ---------------------------------------------------------------------------
# Platform detection
# ---------------------------------------------------------------------------
is_wsl() {
	grep -qiE '(microsoft|wsl)' /proc/sys/kernel/osrelease 2>/dev/null && return 0
	[[ -n "${WSL_INTEROP:-}" || -n "${WSL_DISTRO_NAME:-}" ]] && return 0
	return 1
}

# DISTRO: opensuse | debian | macos | unknown
detect_distro() {
	if [ "$(uname -s)" = "Darwin" ]; then
		echo macos
	elif has_cmd zypper; then
		echo opensuse
	elif has_cmd apt-get; then
		echo debian
	else
		echo unknown
	fi
}
DISTRO="${DISTRO:-$(detect_distro)}"

# PLATFORM: desktop | wsl | macos | unknown (picks the profile)
detect_platform() {
	case "$DISTRO" in
	macos) echo macos ;;
	opensuse | debian) if is_wsl; then echo wsl; else echo desktop; fi ;;
	*) echo unknown ;;
	esac
}

# ---------------------------------------------------------------------------
# Repo layout helpers
# ---------------------------------------------------------------------------
ensure_dotfiles_link() {
	if [[ ! -L "$HOME/.dotfiles" ]] || [[ "$(readlink "$HOME/.dotfiles")" != "$DOTFILES_DIR" ]]; then
		ln -sfn "$DOTFILES_DIR" "$HOME/.dotfiles"
		ok "$HOME/.dotfiles -> $DOTFILES_DIR"
	fi
}

ensure_core_dir() { mkdir -p "$CORE_DIR"; }

# link_config SRC DEST: replace DEST (file, dir or link) with a symlink to SRC
link_config() {
	local src="$1" dest="$2"
	[ -e "$src" ] || {
		warn "Missing source: $src, skipping."
		return 0
	}
	mkdir -p "$(dirname "$dest")"
	rm -rf "$dest"
	ln -sfn "$src" "$dest"
	echo "🔗 $dest -> $src"
}

# clone_or_pull URL DEST
clone_or_pull() {
	if [ -d "$2/.git" ]; then
		git -C "$2" pull --ff-only || true
	else
		git clone "$1" "$2"
	fi
}

load_nix() {
	if [ -f "$HOME/.nix-profile/etc/profile.d/nix.sh" ]; then
		. "$HOME/.nix-profile/etc/profile.d/nix.sh"
	elif [ -f /etc/profile.d/nix.sh ]; then
		. /etc/profile.d/nix.sh
	fi
}

load_brew() {
	if [ -x /home/linuxbrew/.linuxbrew/bin/brew ]; then
		eval "$(/home/linuxbrew/.linuxbrew/bin/brew shellenv)"
	elif [ -x /opt/homebrew/bin/brew ]; then
		eval "$(/opt/homebrew/bin/brew shellenv)"
	fi
}

# ---------------------------------------------------------------------------
# Packages
#
# Lists live in packages/<distro>/<group>.txt (or packages/<manager>/<group>.txt):
# one entry per line, '#' comments allowed. "pattern:NAME" installs a zypper
# pattern, "cask:NAME" a Homebrew cask. "@repo ALIAS URL" adds a zypper repo
# the list needs (tests/check-packages.sh reads the same line).
# ---------------------------------------------------------------------------

# pkg_list FILE: print the entries of a list file
pkg_list() {
	[ -f "$1" ] || die "Package list not found: $1"
	sed -e 's/#.*//' -e 's/[[:space:]]*$//' -e 's/^[[:space:]]*//' -e '/^$/d' -e '/^@/d' "$1"
}

# pkg_list_repos FILE: print "ALIAS URL" for every @repo line
pkg_list_repos() {
	sed -n 's/^@repo[[:space:]]\{1,\}//p' "$1"
}

# pkg_add_list_repos FILE: add the zypper repos a list declares
pkg_add_list_repos() {
	local alias url
	while read -r alias url; do
		[ -n "$alias" ] || continue
		if ! zypper lr "$alias" >/dev/null 2>&1; then
			sudo zypper --non-interactive --gpg-auto-import-keys addrepo -f "$url" "$alias"
			unset _PKG_REFRESHED
		fi
	done < <(pkg_list_repos "$1")
}

pkg_refresh() {
	[ -n "${_PKG_REFRESHED:-}" ] && return 0
	case "$DISTRO" in
	opensuse) sudo zypper --non-interactive refresh ;;
	debian) sudo apt-get update ;;
	esac
	export _PKG_REFRESHED=1
}

# pkg_install NAME...: install with the distro package manager
pkg_install() {
	[ $# -gt 0 ] || return 0
	local pkgs=() patterns=() p
	for p in "$@"; do
		case "$p" in
		pattern:*) patterns+=("${p#pattern:}") ;;
		*) pkgs+=("$p") ;;
		esac
	done
	case "$DISTRO" in
	opensuse)
		if [ ${#pkgs[@]} -gt 0 ]; then
			sudo zypper --non-interactive install -y --auto-agree-with-licenses "${pkgs[@]}"
		fi
		if [ ${#patterns[@]} -gt 0 ]; then
			sudo zypper --non-interactive install -y --auto-agree-with-licenses -t pattern "${patterns[@]}"
		fi
		;;
	debian)
		[ ${#patterns[@]} -eq 0 ] || die "zypper patterns in a Debian list: ${patterns[*]}"
		sudo DEBIAN_FRONTEND=noninteractive apt-get install -y "${pkgs[@]}"
		;;
	*) die "pkg_install: unsupported distro '$DISTRO'" ;;
	esac
}

# pkg_install_group GROUP: install packages/<distro>/<GROUP>.txt in one transaction
pkg_install_group() {
	local file="$PACKAGES_DIR/$DISTRO/$1.txt" pkgs
	info "Installing $DISTRO/$1 packages"
	[ "$DISTRO" = opensuse ] && pkg_add_list_repos "$file"
	pkg_refresh
	mapfile -t pkgs < <(pkg_list "$file")
	pkg_install "${pkgs[@]}"
}

# pkg_install_group_optional GROUP: one at a time, a missing package only warns
pkg_install_group_optional() {
	local file="$PACKAGES_DIR/$DISTRO/$1.txt" p
	info "Installing $DISTRO/$1 packages (optional)"
	[ "$DISTRO" = opensuse ] && pkg_add_list_repos "$file"
	pkg_refresh
	while read -r p; do
		pkg_install "$p" || warn "Could not install $p, install it manually"
	done < <(pkg_list "$file")
}

# brew_install_group GROUP: packages/brew/<GROUP>.txt
brew_install_group() {
	local p
	require_cmd brew brew
	while read -r p; do
		case "$p" in
		cask:*) brew install --cask "${p#cask:}" ;;
		*) brew install "$p" ;;
		esac
	done < <(pkg_list "$PACKAGES_DIR/brew/$1.txt")
}

# flatpak_install_group GROUP: packages/flatpak/<GROUP>.txt (Flathub app IDs)
flatpak_install_group() {
	require_cmd flatpak base
	sudo flatpak remote-add --if-not-exists flathub https://flathub.org/repo/flathub.flatpakrepo
	local apps
	mapfile -t apps < <(pkg_list "$PACKAGES_DIR/flatpak/$1.txt")
	sudo flatpak install -y --noninteractive flathub "${apps[@]}"
}

# ---------------------------------------------------------------------------
# Modules
# ---------------------------------------------------------------------------

# run_module NAME [ARGS...]: run modules/NAME.sh in its own bash process
run_module() {
	local name="$1"
	shift
	local file="$MODULES_DIR/$name.sh"
	[ -f "$file" ] || die "Unknown module: $name"
	echo
	echo "############ $name ############"
	bash "$file" "$@"
}

# run_modules NAME...: run several modules in order, stop at the first failure
run_modules() {
	local m
	for m in "$@"; do
		run_module "$m" || die "Module '$m' failed. Fix it and re-run: ./install.sh $m"
	done
}
