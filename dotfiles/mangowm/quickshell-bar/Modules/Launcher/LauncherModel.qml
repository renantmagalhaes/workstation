import QtQuick
import "../../Config"
import "Scoring.js" as Scoring

// Non-visual: turns the launcher query + mode into a flat list of rows
// (section headers and selectable results) for the result list.
QtObject {
    id: model

    readonly property string q: LauncherManager.searchQuery.trim().toLowerCase()
    readonly property string mode: LauncherManager.mode
    readonly property string kind: LauncherManager.kind

    readonly property var filteredWindows: {
        const list = LauncherManager.allClients || [];
        if (!q) return list;
        return list.map(w => ({ w, score: Scoring.scoreWindow(w, q) }))
                   .filter(x => x.score > 0)
                   .sort((a, b) => b.score - a.score)
                   .map(x => x.w);
    }

    readonly property var filteredApps: {
        const list = LauncherManager.allApps || [];
        if (!q) return list.slice(0, 30);
        return list.map(a => ({ a, score: Scoring.scoreApp(a, q) }))
                   .filter(x => x.score > 0)
                   .sort((a, b) => b.score - a.score || a.a.name.localeCompare(b.a.name))
                   .slice(0, 35)
                   .map(x => x.a);
    }

    readonly property var filteredShortcuts: {
        const list = LauncherManager.shortcuts || [];
        if (!q) return list;
        return list.filter(s =>
            (s.key || "").toLowerCase().includes(q) ||
            (s.title || "").toLowerCase().includes(q) ||
            (s.desc || "").toLowerCase().includes(q) ||
            (s.category || "").toLowerCase().includes(q)
        );
    }

    readonly property var filteredSystemActions: {
        const list = LauncherManager.systemActions || [];
        if (!q) return [];
        return list.filter(s =>
            q === "system" || q === "sys" ||
            s.id.toLowerCase().includes(q) ||
            s.title.toLowerCase().includes(q) ||
            s.subtitle.toLowerCase().includes(q) ||
            (s.keywords && s.keywords.some(k => k.toLowerCase().includes(q) || q.includes(k.toLowerCase())))
        );
    }

    readonly property var filteredThemes: {
        const list = Palettes.list || [];
        if (!q) return [];
        const isThemeQuery = q.includes("theme") || q.includes("color") || q.includes("palette");
        return list.filter(t =>
            isThemeQuery ||
            t.id.toLowerCase().includes(q) ||
            t.name.toLowerCase().includes(q) ||
            (t.note || "").toLowerCase().includes(q)
        );
    }

    function pushSection(out, title, rowKind, list): void {
        if (list.length === 0) return;
        out.push({ isHeader: true, kind: "header", title: title, count: list.length });
        for (let i = 0; i < list.length; i++)
            out.push({ isHeader: false, kind: rowKind, data: list[i] });
    }

    // Flat list: { isHeader, kind, title?, count?, data? }
    readonly property var items: {
        const out = [];
        const raw = LauncherManager.searchQuery;

        // Prefix modes replace the whole list.
        if (kind === "cmd") {
            out.push({ isHeader: false, kind: "cmd", data: { cmd: raw.replace(/^[>$]\s*/, "") } });
            return out;
        }
        if (kind === "web") {
            out.push({ isHeader: false, kind: "web", data: { query: raw.replace(/^\?\s*/, "") } });
            return out;
        }
        if (kind === "files") {
            const files = LauncherManager.filesResults || [];
            if (files.length > 0)
                pushSection(out, "FILES & DIRECTORIES", "file", files);
            else
                out.push({ isHeader: false, kind: "file_hint", data: { query: raw.slice(1) } });
            return out;
        }

        if (LauncherManager.calcResult)
            out.push({ isHeader: false, kind: "calc", data: LauncherManager.calcResult });

        if (mode === "all") {
            pushSection(out, "SYSTEM ACTIONS", "system", filteredSystemActions);
            pushSection(out, "COLOR THEMES", "theme", filteredThemes);
        }
        if (mode === "all" || mode === "windows")
            pushSection(out, "OPEN WINDOWS", "window", filteredWindows);
        if (mode === "all" || mode === "apps")
            pushSection(out, "APPLICATIONS", "app", filteredApps);
        if (mode === "shortcuts")
            pushSection(out, "MANGO WM SHORTCUTS", "shortcut", filteredShortcuts);

        return out;
    }

    // Indices into `items` that can hold the selection.
    readonly property var selectableIndices: {
        const indices = [];
        for (let i = 0; i < items.length; i++) {
            if (!items[i].isHeader) indices.push(i);
        }
        return indices;
    }
}
