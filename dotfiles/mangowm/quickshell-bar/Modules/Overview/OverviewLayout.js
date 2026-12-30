.pragma library

// Pure helpers for the window overview (no QML state).

// Screenshot written by overview_snapshot.sh; `stamp` busts the image cache.
function shotPath(cid, stamp) {
    return "file:///tmp/quickshell-overview/" + cid + ".jpg?" + (stamp % 2);
}

function clientHasTag(c, tagId) {
    if (!c || !c.tags) return false;
    const tags = c.tags;
    if (tags.length !== undefined) {
        for (let i = 0; i < tags.length; i++) {
            if (tags[i] === tagId) return true;
        }
        return false;
    }
    return tags === tagId;
}

// Badge text such as "WS 2" or "WS 1,3".
function clientTagText(c, fallbackTag) {
    if (!c) return "WS 1";
    const tags = c.tags;
    if (tags) {
        if (tags.length !== undefined && tags.length > 0) {
            const parts = [];
            for (let i = 0; i < tags.length; i++) parts.push(tags[i]);
            return "WS " + parts.join(",");
        }
        if (typeof tags === "number") return "WS " + tags;
        if (tags[0] !== undefined) return "WS " + tags[0];
    }
    if (typeof c.tag === "number") return "WS " + c.tag;
    return "WS " + (fallbackTag || 1);
}

// First tag of a client, used to switch to its workspace.
function primaryTag(client) {
    if (client && client.tags) {
        if (client.tags.length !== undefined && client.tags.length > 0) return client.tags[0];
        if (typeof client.tags === "number") return client.tags;
    } else if (client && typeof client.tag === "number") {
        return client.tag;
    }
    return 1;
}

// Aspect-preserving grid (from bezel-hyprland): try every row count, keep the
// one giving the tallest tiles, centre rows inside `area` (a Qt rect).
// Returns one {x, y, width, height} per window, in input order.
function gridLayout(wins, area, gap) {
    const n = wins.length, W = area.width, H = area.height;
    if (!n) return [];
    const rs = wins.map(c => ({ x: c.x, y: c.y, width: c.width, height: c.height }));
    let best = null;
    for (let r = 1; r <= n; r++) {
        const per = Math.ceil(n / r);
        const rows = [];
        for (let i = 0; i < n; i += per) {
            rows.push([...Array(Math.min(per, n - i)).keys()].map(k => i + k).sort((a, b) => rs[a].x - rs[b].x));
        }
        let h = (H - gap * (rows.length - 1)) / rows.length;
        for (const row of rows) {
            const aspect = row.reduce((s, i) => s + (rs[i].width / Math.max(1, rs[i].height)), 0);
            h = Math.min(h, (W - gap * (row.length - 1)) / aspect);
        }
        h = Math.min(h, Math.max(...rs.map(q => q.height)) * 0.85);
        if (!best || h > best.h) best = { h, rows };
    }
    const out = new Array(n);
    const totalH = best.rows.length * best.h + gap * (best.rows.length - 1);
    let y = area.y + (H - totalH) / 2;
    for (const row of best.rows) {
        const ws = row.map(i => best.h * (rs[i].width / Math.max(1, rs[i].height)));
        let x = area.x + (W - ws.reduce((s, w) => s + w, 0) - gap * (row.length - 1)) / 2;
        row.forEach((i, k) => {
            out[i] = { x: x, y: y, width: ws[k], height: best.h };
            x += ws[k] + gap;
        });
        y += best.h + gap;
    }
    return out;
}
