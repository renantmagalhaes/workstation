#!/bin/bash
# Rebuild MangoWM from the latest main. Run it from a TTY, not from inside a Mango session.
set -e
source "$(dirname "${BASH_SOURCE[0]}")/../lib/common.sh"
source "$REPO_DIR/lib/build.sh"

require_not_root

if pgrep -x mango >/dev/null 2>&1 ||
	[[ "${XDG_CURRENT_DESKTOP,,}" =~ ^mango(wm)?$ ]] ||
	[[ "${DESKTOP_SESSION,,}" =~ ^mango(wm)?$ ]]; then
	if [ -n "${DISPLAY:-}" ] || [ -n "${WAYLAND_DISPLAY:-}" ]; then
		die "MangoWM is running. Switch to a TTY (e.g. Ctrl+Alt+F3) and run this from there."
	fi
fi

build_meson mango "$MANGO_REPO" main
ok "mangowm updated"

# Only ask when someone is at the keyboard; unattended runs just print the reminder
choice=n
if [ -t 0 ]; then
	echo
	read -rp "⚠️  A restart is required to apply the update. Restart now? (y/N): " choice
fi
if [[ "$choice" =~ ^[Yy](es)?$ ]]; then
	sudo reboot
else
	info "Remember to restart before logging back into MangoWM."
fi
