pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import "../Services"

// Which island popover is open, and on which monitor.
//
// One popover at a time across all outputs: opening a page on one monitor
// closes it on the other. Islands only *read* `pageFor(monitor)` and *ask*
// through toggle()/close() -- none of them hold page state of their own, so
// there is no binding for a click handler to accidentally overwrite.
Singleton {
    id: root

    // "" when nothing is open.
    property string page: ""
    property string monitor: ""

    readonly property var pageNames: ["calendar", "volume", "media", "system", "control", "session", "notifications"]

    function pageFor(monitorName: string): string {
        return monitorName === root.monitor ? root.page : "";
    }

    function open(name: string, monitorName: string): void {
        if (root.pageNames.indexOf(name) === -1) return;
        root.monitor = monitorName || Mango.focusedMonitor || (Quickshell.screens[0]?.name ?? "");
        root.page = name;
    }

    function toggle(name: string, monitorName: string): void {
        const mon = monitorName || Mango.focusedMonitor || (Quickshell.screens[0]?.name ?? "");
        if (root.page === name && root.monitor === mon) root.close();
        else root.open(name, mon);
    }

    function close(): void {
        root.page = "";
    }

    // Full-screen surfaces take over; a popover left open underneath them
    // would reappear, stale, when they close.
    Connections {
        target: LauncherManager
        function onOpenChanged() { if (LauncherManager.open) root.close(); }
    }
    Connections {
        target: OverviewManager
        function onOpenChanged() { if (OverviewManager.open) root.close(); }
    }
    Connections {
        target: WallpaperManager
        function onOpenChanged() { if (WallpaperManager.open) root.close(); }
    }
    Connections {
        target: DeadKeysManager
        function onOpenChanged() { if (DeadKeysManager.open) root.close(); }
    }

    // qs ipc call island toggle control      (opens on the focused monitor)
    IpcHandler {
        target: "island"

        function toggle(page: string): void {
            root.toggle(page, "");
        }

        function open(page: string): void {
            root.open(page, "");
        }

        function close(): void {
            root.close();
        }

        function current(): string {
            return root.page;
        }
    }
}
