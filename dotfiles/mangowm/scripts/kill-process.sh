#!/usr/bin/env bash
# Launch the QuickShell kill-process picker. Selects the monitor under the
# cursor so the picker opens on the display the user is looking at.
CONFIG_DIR="$HOME/.dotfiles/mangowm/quickshell-menu"

if [ -z "${MANGO_INSTANCE_SIGNATURE:-}" ] || [ ! -S "$MANGO_INSTANCE_SIGNATURE" ]; then
    mango_pid=$(pgrep -u "$USER" -x mango | head -n 1)
    if [ -n "$mango_pid" ]; then
        export MANGO_INSTANCE_SIGNATURE="/run/user/$(id -u)/mango-${mango_pid}.sock"
    fi
fi

monitor=$(mmsg get cursorpos 2>/dev/null | jq -r '.monitor // empty' 2>/dev/null)
export KILL_MONITOR="$monitor"

exec quickshell -n -p "$CONFIG_DIR/kill-process.qml"
