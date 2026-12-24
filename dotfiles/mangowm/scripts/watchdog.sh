#!/usr/bin/env bash
# Watchdog script to monitor and restart the QuickShell island bar and
# mouse_actions.py for MangoWM.
# Checks every 10 seconds and relaunches if processes are not running.

set -euo pipefail

is_running() {
    local pattern="$1"
    pgrep -f "$pattern" >/dev/null 2>&1
}

launch_main_bar() {
    if ! is_running "quickshell .*quickshell-bar"; then
        quickshell -n -p "$HOME/.dotfiles/mangowm/quickshell-bar" >/dev/null 2>&1 &
    fi
}

launch_mouse_actions() {
    if ! is_running "mangowm/scripts/mouse_actions.py"; then
        "$HOME/.dotfiles/mangowm/scripts/mouse_actions.py" --invert-hwheel >/dev/null 2>&1 &
    fi
}

launch_copyq() {
    # start-copyq.sh retries and logs; skip if a launch is already in progress.
    if ! is_running "/app/bin/copyq -s" && ! is_running "scripts/start-copyq.sh"; then
        "$HOME/.dotfiles/mangowm/scripts/start-copyq.sh" >/dev/null 2>&1 &
    fi
}

while true; do
    launch_main_bar
    launch_copyq
    launch_mouse_actions
    sleep 10
done
