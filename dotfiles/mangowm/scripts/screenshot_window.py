#!/usr/bin/env python3
"""Capture the visible MangoWM window under the mouse cursor and open it in swappy."""

import json
import os
import subprocess
import sys


def ensure_mango_env() -> None:
    sig = os.environ.get("MANGO_INSTANCE_SIGNATURE", "")
    if sig and os.path.exists(sig):
        return
    try:
        uid = os.getuid()
        user = os.environ.get("USER") or str(uid)
        pids = subprocess.check_output(
            ["pgrep", "-u", user, "-x", "mango"],
            text=True,
            stderr=subprocess.DEVNULL,
        ).strip().splitlines()
        for pid in pids:
            cand = f"/run/user/{uid}/mango-{pid}.sock"
            if os.path.exists(cand):
                os.environ["MANGO_INSTANCE_SIGNATURE"] = cand
                return
    except Exception:
        pass


def mmsg_get(what: str) -> dict | None:
    try:
        out = subprocess.check_output(
            ["mmsg", "get", what],
            text=True,
            stderr=subprocess.DEVNULL,
        )
        data = json.loads(out)
        return data if isinstance(data, dict) else None
    except Exception:
        return None


def notify(message: str) -> None:
    try:
        subprocess.run(
            ["notify-send", "--app-name=Screenshot", "Window Screenshot", message],
            stderr=subprocess.DEVNULL,
        )
    except Exception:
        pass


def is_client_visible(client: dict, active_tags_by_mon: dict[str, set[int]]) -> bool:
    if client.get("is_minimized") or client.get("is_swallowedby"):
        return False
    if (client.get("width") or 0) <= 0 or (client.get("height") or 0) <= 0:
        return False
    if "is_visible" in client:
        return bool(client["is_visible"])

    active_tags = active_tags_by_mon.get(client.get("monitor") or "", set())
    tags = client.get("tags")
    if isinstance(tags, list):
        return any(t in active_tags for t in tags)
    if isinstance(client.get("tag"), int):
        return client["tag"] in active_tags
    return True


def point_in_client(cx: float, cy: float, client: dict, pad: float = 0.0) -> bool:
    x = client.get("x")
    y = client.get("y")
    w = client.get("width")
    h = client.get("height")
    if None in (x, y, w, h):
        return False
    return (x - pad) <= cx < (x + w + pad) and (y - pad) <= cy < (y + h + pad)


def find_window_under_cursor() -> dict | None:
    cursor = mmsg_get("cursorpos")
    clients_data = mmsg_get("all-clients")
    monitors_data = mmsg_get("all-monitors")
    focused = mmsg_get("focusing-client")

    active_tags_by_mon: dict[str, set[int]] = {}
    for mon in (monitors_data or {}).get("monitors") or []:
        name = mon.get("name")
        if name:
            active_tags_by_mon[name] = set(mon.get("active_tags") or [])

    clients = [
        c for c in ((clients_data or {}).get("clients") or [])
        if is_client_visible(c, active_tags_by_mon)
    ]

    if not cursor or cursor.get("x") is None or cursor.get("y") is None:
        if focused and is_client_visible(focused, active_tags_by_mon):
            return focused
        return None

    cx = float(cursor["x"])
    cy = float(cursor["y"])
    focused_id = focused.get("id") if focused else None

    matches = [c for c in clients if point_in_client(cx, cy, c, pad=0.0)]
    if not matches:
        matches = [c for c in clients if point_in_client(cx, cy, c, pad=6.0)]
    if not matches:
        return None

    def rank(c: dict) -> tuple:
        is_fs = bool(c.get("is_fullscreen") or c.get("is_fakefullscreen"))
        is_float = bool(
            c.get("is_floating")
            or c.get("is_scratchpad")
            or c.get("is_namedscratchpad")
        )
        is_foc = bool(
            c.get("is_focused")
            or (focused_id is not None and c.get("id") == focused_id)
        )
        area = (c.get("width") or 0) * (c.get("height") or 0)
        return (is_fs, is_float, is_foc, -area)

    return max(matches, key=rank)


def capture_window(client: dict) -> bytes | None:
    tid = client.get("foreign_toplevel_id")
    if tid:
        try:
            res = subprocess.run(
                ["grim", "-T", str(tid), "-"],
                capture_output=True,
                timeout=5,
            )
            if res.returncode == 0 and res.stdout:
                return res.stdout
        except Exception:
            pass

    x = client.get("x")
    y = client.get("y")
    w = client.get("width")
    h = client.get("height")
    if None not in (x, y, w, h) and w > 0 and h > 0:
        geom = f"{int(round(x))},{int(round(y))} {int(round(w))}x{int(round(h))}"
        try:
            res = subprocess.run(
                ["grim", "-g", geom, "-"],
                capture_output=True,
                timeout=5,
            )
            if res.returncode == 0 and res.stdout:
                return res.stdout
        except Exception:
            pass

    return None


def main() -> int:
    ensure_mango_env()
    client = find_window_under_cursor()
    if not client:
        notify("No window found under cursor.")
        return 1

    png_bytes = capture_window(client)
    if not png_bytes:
        notify("Failed to capture window screenshot.")
        return 1

    res = subprocess.run(["swappy", "-f", "-"], input=png_bytes)
    return res.returncode


if __name__ == "__main__":
    sys.exit(main())
