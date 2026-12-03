#!/usr/bin/env bash
# Right-click context menu for QuickShell EdgeTriggers (quickshell-menu).

# Add Nix profile bin dirs so tools like waypaper are in PATH when launched from the compositor.
export PATH="$HOME/.nix-profile/bin:/nix/var/nix/profiles/default/bin:$PATH"

edge="${1:-bottom}"

if [ -z "${MANGO_INSTANCE_SIGNATURE:-}" ] || [ ! -S "$MANGO_INSTANCE_SIGNATURE" ]; then
    mango_pid=$(pgrep -u "$USER" -x mango | head -n 1)
    if [ -n "$mango_pid" ]; then
        export MANGO_INSTANCE_SIGNATURE="/run/user/$(id -u)/mango-${mango_pid}.sock"
    fi
fi

cursor=$(mmsg get cursorpos 2>/dev/null)
monitor=$(printf '%s' "$cursor" | jq -r '.monitor // empty' 2>/dev/null)
cursor_x=$(printf '%s' "$cursor" | jq -r '.x // 0' 2>/dev/null)
cursor_y=$(printf '%s' "$cursor" | jq -r '.y // 0' 2>/dev/null)

if [ -n "$monitor" ]; then
    geom=$(mmsg get monitor "$monitor" 2>/dev/null)
    mon_x=$(printf '%s' "$geom" | jq -r '.x // 0' 2>/dev/null)
    mon_y=$(printf '%s' "$geom" | jq -r '.y // 0' 2>/dev/null)
else
    mon_x=0
    mon_y=0
fi

MENU_CURSOR_X=$(awk "BEGIN { printf \"%d\", ($cursor_x) - ($mon_x) }")
MENU_CURSOR_Y=$(awk "BEGIN { printf \"%d\", ($cursor_y) - ($mon_y) }")
export MENU_EDGE="$edge" MENU_MONITOR="$monitor" MENU_CURSOR_X MENU_CURSOR_Y
exec quickshell -n -p "$HOME/.dotfiles/mangowm/quickshell-menu/shell.qml"
