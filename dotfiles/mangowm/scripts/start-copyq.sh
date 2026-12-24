#!/usr/bin/env bash
# Start the Flatpak CopyQ server (hidden) and make sure it actually stays up.
# A single `exec_once` launch at login was not reliable (it exited at boot
# without leaving a server running), so retry until the server is alive and
# log every attempt to ~/.cache/copyq-start.log for diagnosis.

LOG="$HOME/.cache/copyq-start.log"
APP=com.github.hluk.copyq
mkdir -p "$(dirname "$LOG")"

server_running() {
    pgrep -f "/app/bin/copyq -s" >/dev/null 2>&1
}

log() { printf '%s %s\n' "$(date '+%F %T')" "$*" >>"$LOG"; }

server_running && { log "already running"; exit 0; }

# Give the portal / session bus a moment at login.
for _ in $(seq 1 30); do
    gdbus call --session --dest org.freedesktop.DBus --object-path /org/freedesktop/DBus \
        --method org.freedesktop.DBus.NameHasOwner org.freedesktop.portal.Desktop 2>/dev/null \
        | grep -q true && break
    sleep 1
done

for attempt in $(seq 1 10); do
    log "attempt $attempt: launching"
    flatpak run --command=copyq "$APP" --start-server hide >>"$LOG" 2>&1
    log "attempt $attempt: flatpak exited with $?"
    sleep 3
    if server_running; then
        log "server is up"
        exit 0
    fi
    sleep 3
done

log "GIVING UP: server never came up"
command -v notify-send >/dev/null && notify-send -u critical "CopyQ failed to start" "See $LOG"
exit 1
