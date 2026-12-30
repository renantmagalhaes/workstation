#!/usr/bin/env bash
# High-speed window snapshot script for QuickShell Overview on MangoWM
set -eo pipefail

OUT_DIR="${1:-/tmp/quickshell-overview}"
mkdir -p "$OUT_DIR"

if [ -z "$MANGO_INSTANCE_SIGNATURE" ] || [ ! -S "$MANGO_INSTANCE_SIGNATURE" ]; then
    mango_pid=$(pgrep -u "$USER" -x mango | head -n 1)
    if [ -n "$mango_pid" ]; then
        export MANGO_INSTANCE_SIGNATURE="/run/user/$(id -u)/mango-${mango_pid}.sock"
    fi
fi

clients=$(mmsg get all-clients 2>/dev/null || echo '{"clients":[]}')
monitors=$(mmsg get all-monitors 2>/dev/null || echo '{"monitors":[]}')

# Trigger background captures for all mapped toplevels (atomic write via .tmp)
while read -r tid cid; do
    (
        # grim's stderr is kept: a capture that silently fails is otherwise
        # indistinguishable from "no preview yet". Exit 124 = timed out.
        if timeout 2.5 grim -t jpeg -q 75 -T "$tid" "$OUT_DIR/${cid}.tmp.jpg" </dev/null 2>"$OUT_DIR/${cid}.err"; then
            mv -f "$OUT_DIR/${cid}.tmp.jpg" "$OUT_DIR/${cid}.jpg"
            rm -f "$OUT_DIR/${cid}.err"
        else
            rc=$?
            rm -f "$OUT_DIR/${cid}.tmp.jpg"
            printf '%s client=%s toplevel=%s exit=%s %s\n' "$(date +%T)" "$cid" "$tid" "$rc" \
                "$(tr '\n' ' ' < "$OUT_DIR/${cid}.err" 2>/dev/null)" >> "$OUT_DIR/capture-errors.log"
            rm -f "$OUT_DIR/${cid}.err"
        fi
    ) &
done < <(jq -r '.clients[] | select(.foreign_toplevel_id != null and .width > 50) | "\(.foreign_toplevel_id) \(.id)"' <<<"$clients" 2>/dev/null)

wait

# Output merged state to stdout for QuickShell
jq -n --argjson c "$clients" --argjson m "$monitors" '{clients: $c.clients, monitors: $m.monitors}'
