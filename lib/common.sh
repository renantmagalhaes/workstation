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

# Unattended: nothing the modules run may stop and wait for the keyboard.
# (sudo strips most of these, so apt_get passes them again explicitly.)
export NONINTERACTIVE=1               # Homebrew installer
export DEBIAN_FRONTEND=noninteractive # apt / debconf questions take their defaults
export NEEDRESTART_MODE=a             # needrestart restarts services instead of asking
export GIT_TERMINAL_PROMPT=0          # a missing/private repo fails instead of asking for credentials

# Flaky connections: make every curl and wget started from here retry, including the
# downloads inside third-party installers (Zen, Nix, kitty, ...) that we can't edit.
# The user's own ~/.curlrc / ~/.wgetrc are copied in first so their settings still apply.
# (sudo drops these variables; root downloads use `retry` explicitly.)
if [ -z "${_DOWNLOAD_RETRIES:-}" ]; then
	_rc_dir=$(mktemp -d "${TMPDIR:-/tmp}/workstation-net.XXXXXX")
	{
		[ -f "$HOME/.curlrc" ] && cat "$HOME/.curlrc"
		printf '%s\n' "retry = 5" "retry-delay = 5" "retry-all-errors" "connect-timeout = 30"
	} >"$_rc_dir/.curlrc"
	{
		[ -f "$HOME/.wgetrc" ] && cat "$HOME/.wgetrc"
		printf '%s\n' "tries = 5" "waitretry = 5" "retry_connrefused = on" "timeout = 60"
	} >"$_rc_dir/wgetrc"
	export CURL_HOME="$_rc_dir" WGETRC="$_rc_dir/wgetrc"
	export HOMEBREW_CURL_RETRIES=5 # brew's own curl calls
	export _DOWNLOAD_RETRIES=1
	unset _rc_dir
fi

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

# retry N CMD...: run CMD up to N times (for downloads that fail on a flaky connection)
retry() {
	local n="$1" i
	shift
	for ((i = 1; i <= n; i++)); do
		"$@" && return 0
		[ "$i" -lt "$n" ] && warn "Attempt $i/$n failed: $*; retrying in 10s" && sleep 10
	done
	return 1
}

# require_cmd CMD MODULE: stop with a pointer to the module that provides CMD
require_cmd() {
	has_cmd "$1" || die "'$1' not found. Run the '$2' module first (./install.sh)."
}

require_not_root() {
	[ "$(id -u)" != "0" ] || die "Don't run this as root"
}

# Ask for the sudo password once (none with passwordless sudo) and keep the
# timestamp fresh in the background, so a long install never stops at a second
# password prompt halfway through. Inherited by every module started from here.
sudo_keepalive() {
	[ -n "${_SUDO_KEEPALIVE:-}" ] && return 0
	# Passwordless sudo: nothing to keep alive. (Check with a real command: `sudo -v`
	# still asks on openSUSE, whose default sudoers adds a password rule for everyone.)
	if sudo -n true 2>/dev/null; then
		export _SUDO_KEEPALIVE=1
		return 0
	fi
	sudo -v || die "$USER needs sudo rights"
	(while kill -0 "$$" 2>/dev/null; do
		sudo -n true
		sleep 50
	done) >/dev/null 2>&1 &
	export _SUDO_KEEPALIVE=1
}

# run_remote_installer SHELL URL [ARGS...]: download an installer script to a temp
# file and run it with SHELL ("bash", "sh", "sudo -E bash", ...), retrying the whole thing. Installers usually do one big
# download a dropped connection kills; piping curl straight into a shell would also
# run a half-downloaded script, or an empty one that "succeeds".
run_remote_installer() {
	local -a shell
	read -ra shell <<<"$1"
	local url="$2"
	shift 2
	_remote_installer_once() {
		local script rc
		script=$(mktemp)
		curl -fsSL "$url" -o "$script" || {
			rm -f "$script"
			return 1
		}
		chmod a+r "$script"
		"${shell[@]}" "$script" "$@"
		rc=$?
		rm -f "$script"
		return $rc
	}
	retry 3 _remote_installer_once "$@"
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
		retry 3 git -C "$2" pull --ff-only || true
	elif [ -e "$2" ]; then
		warn "$2 exists but isn't a git checkout; leaving it alone"
	else
		retry 3 _clone_fresh "$1" "$2"
	fi
}

# _clone_fresh URL DEST: clone; on failure remove the partial checkout it left (DEST
# didn't exist before, see clone_or_pull) so the next attempt starts clean
_clone_fresh() {
	git clone "$1" "$2" || {
		rm -rf "$2"
		return 1
	}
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
		if ! zypper lr "$alias" </dev/null >/dev/null 2>&1; then
			sudo zypper --non-interactive --gpg-auto-import-keys addrepo -f "$url" "$alias" </dev/null
			unset _PKG_REFRESHED
		fi
	done < <(pkg_list_repos "$1")
}

# apt_get ARGS...: apt-get as root that never asks anything; config files changed
# locally are kept, new ones take the package default. Also installs local .deb files.
apt_get() {
	sudo DEBIAN_FRONTEND=noninteractive NEEDRESTART_MODE=a apt-get -y \
		-o Acquire::Retries=5 \
		-o Dpkg::Options::=--force-confdef -o Dpkg::Options::=--force-confold "$@"
}

pkg_refresh() {
	[ -n "${_PKG_REFRESHED:-}" ] && return 0
	case "$DISTRO" in
	opensuse) retry 3 sudo zypper --non-interactive refresh ;;
	debian) apt_get update ;;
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
			retry 3 sudo zypper --non-interactive install -y --auto-agree-with-licenses "${pkgs[@]}"
		fi
		if [ ${#patterns[@]} -gt 0 ]; then
			retry 3 sudo zypper --non-interactive install -y --auto-agree-with-licenses -t pattern "${patterns[@]}"
		fi
		;;
	debian)
		[ ${#patterns[@]} -eq 0 ] || die "zypper patterns in a Debian list: ${patterns[*]}"
		apt_get install "${pkgs[@]}"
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
	local file="$PACKAGES_DIR/$DISTRO/$1.txt" p pkgs
	info "Installing $DISTRO/$1 packages (optional)"
	[ "$DISTRO" = opensuse ] && pkg_add_list_repos "$file"
	pkg_refresh
	# Read the list first: installers read stdin and would swallow the rest of a `while read` loop
	mapfile -t pkgs < <(pkg_list "$file")
	for p in "${pkgs[@]}"; do
		pkg_install "$p" </dev/null || warn "Could not install $p, install it manually"
	done
}

# brew_install_group GROUP: packages/brew/<GROUP>.txt
brew_install_group() {
	local p pkgs
	require_cmd brew brew
	# Read the list first: brew reads stdin and would swallow the rest of a `while read` loop
	mapfile -t pkgs < <(pkg_list "$PACKAGES_DIR/brew/$1.txt")
	for p in "${pkgs[@]}"; do
		case "$p" in
		cask:*) retry 3 brew install --cask "${p#cask:}" </dev/null ;;
		*) retry 3 brew install "$p" </dev/null ;;
		esac
	done
}

# flatpak_install_group GROUP: packages/flatpak/<GROUP>.txt (Flathub app IDs)
flatpak_install_group() {
	require_cmd flatpak base
	sudo flatpak remote-add --if-not-exists flathub https://flathub.org/repo/flathub.flatpakrepo
	local apps
	mapfile -t apps < <(pkg_list "$PACKAGES_DIR/flatpak/$1.txt")
	retry 3 sudo flatpak install -y --noninteractive flathub "${apps[@]}"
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
