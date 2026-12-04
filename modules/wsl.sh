#!/bin/bash
# Last WSL step: .wslconfig on the Windows side, interop/ping fixes, default distro,
# tmux as login shell.
set -e
source "$(dirname "${BASH_SOURCE[0]}")/../lib/common.sh"

is_wsl || die "wsl: not running under WSL"

sudo flatpak remote-add --if-not-exists flathub https://flathub.org/repo/flathub.flatpakrepo

# ---------------------------------------------------------------------------
# .wslconfig in the Windows user profile(s)
# Set WIN_USER (name or path) to pick the profile instead of auto-detecting.
# ---------------------------------------------------------------------------
write_wslconfig() {
	[ -d "$1" ] || return 0
	info "Writing $1/.wslconfig"
	sudo tee "$1/.wslconfig" >/dev/null <<'EOF'
[wsl2]
memory=12GB # Limits VM memory in WSL 2
swap=0
networkingMode=mirrored
EOF
}

WIN_USER="${WIN_USER:-${WINDOWS_USER:-}}"
configured=false
detected=""

if [ -n "$WIN_USER" ]; then
	if [ -d "/mnt/c/Users/$WIN_USER" ]; then
		write_wslconfig "/mnt/c/Users/$WIN_USER" && configured=true
	elif [ -d "$WIN_USER" ]; then
		write_wslconfig "$WIN_USER" && configured=true
	else
		warn "Windows user directory for '$WIN_USER' not found"
	fi
else
	CMD_EXE=$(command -v cmd.exe 2>/dev/null || echo /mnt/c/Windows/System32/cmd.exe)
	if [ -x "$CMD_EXE" ]; then
		win_profile=$("$CMD_EXE" /c "echo %USERPROFILE%" 2>/dev/null | tr -d '\r\n')
		if [ -n "$win_profile" ] && has_cmd wslpath; then
			detected=$(wslpath "$win_profile" 2>/dev/null)
			[ -d "$detected" ] && write_wslconfig "$detected" && configured=true
		fi
		if [ "$configured" = false ]; then
			win_name=$("$CMD_EXE" /c "echo %USERNAME%" 2>/dev/null | tr -d '\r\n ')
			if [ -n "$win_name" ] && [ -d "/mnt/c/Users/$win_name" ]; then
				detected="/mnt/c/Users/$win_name"
				write_wslconfig "$detected" && configured=true
			fi
		fi
	fi

	for udir in /mnt/c/Users/*; do
		[ -d "$udir" ] || continue
		case "$(basename "$udir")" in
		Public | Default | "Default User" | "All Users" | defaultuser* | desktop.ini) continue ;;
		esac
		[ "$udir" = "$detected" ] && continue
		write_wslconfig "$udir" && configured=true
	done
fi

[ "$configured" = true ] || warn "Could not detect the Windows user profile; .wslconfig not written"

# ---------------------------------------------------------------------------
# Distro specifics
# ---------------------------------------------------------------------------
case "$DISTRO" in
debian)
	# Interop for Windows .exe files
	echo ':WSLInterop:M::MZ::/init:PF' | sudo tee /usr/lib/binfmt.d/WSLInterop.conf >/dev/null
	wsl.exe --setdefault Debian || true
	# PowerToys Windows modifier
	if has_cmd pip3.exe; then
		pip3.exe install keyboard || true
	fi
	;;
opensuse)
	sudo ln -sf /usr/bin/python3 /usr/bin/python
	sudo ln -sf /usr/bin/pip3 /usr/bin/pip
	wsl.exe --setdefault openSUSE-Tumbleweed || true
	sudo localectl set-locale LANG=en_US.UTF-8 || true
	;;
esac

# ping without root
sudo setcap 'cap_net_raw+p' /bin/ping

# Open straight into tmux
require_cmd tmux tmux
sudo usermod --shell "$(command -v tmux)" "$USER"
