pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Wayland
import "../Config"
import "Overview"
import "Overview/OverviewLayout.js" as Layout

// Mission-Control style window overview, one per screen: workspace strip,
// search bar, window grid and cross-monitor drag & drop.
PanelWindow {
    id: win

    required property var modelData
    screen: modelData

    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"

    readonly property bool open: OverviewManager.open
    // Mapped while open and while the exit animation plays; input passes
    // through during the exit.
    property bool exiting: false
    readonly property bool mapped: open || exiting
    visible: mapped
    mask: open ? null : passThrough

    Region { id: passThrough }

    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "quickshell-overview"
    WlrLayershell.keyboardFocus: (OverviewManager.open && (OverviewManager.focusedMonitor === monName)) ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    // closeOverview() clears the client list right away; while exiting,
    // show the snapshot taken just before closing so tiles and workspace
    // previews can animate out.
    property var heldClients: []
    property var heldMonitors: []
    readonly property var allClients: exiting ? heldClients : OverviewManager.allClients
    readonly property var allMonitors: exiting ? heldMonitors : OverviewManager.allMonitors
    readonly property int stamp: OverviewManager.stamp

    readonly property string monName: win.screen?.name ?? "DP-1"
    readonly property real monW: win.screen ? win.screen.width : 2560
    readonly property real monH: win.screen ? win.screen.height : 1440
    readonly property real monX: win.screen ? win.screen.x : 0
    readonly property real monY: win.screen ? win.screen.y : 0

    readonly property int activeTag: {
        const mon = allMonitors.find(m => m.name === monName);
        if (mon && Array.isArray(mon.active_tags) && mon.active_tags.length > 0 && mon.active_tags[0] > 0)
            return mon.active_tags[0];
        return 1;
    }

    // Windows shown in the grid: search matches, or the active tag's windows.
    readonly property var liveWins: {
        if (OverviewManager.isSearching) {
            const q = OverviewManager.searchQuery.trim().toLowerCase();
            return allClients.filter(c => {
                if (c.monitor !== monName || c.width <= 50 || c.height <= 50) return false;
                const title = (c.title ?? "").toLowerCase();
                const appid = (c.appid ?? "").toLowerCase();
                return title.includes(q) || appid.includes(q);
            });
        }
        return allClients.filter(c => c.monitor === monName && Layout.clientHasTag(c, activeTag) && !c.is_minimized && c.width > 50 && c.height > 50);
    }
    property var heldWins: []
    readonly property var wins: exiting ? heldWins : liveWins

    // Layout metrics
    readonly property int stripTop: 24
    readonly property int cardCount: 5
    readonly property int cardGap: 16
    readonly property real cardH: Math.min(100, Math.floor(((width - 160 - (cardCount - 1) * cardGap) / cardCount) * monH / monW))
    readonly property real cardW: cardH * (monW / monH)
    readonly property int bandH: stripTop + cardH + 36
    readonly property int searchBarH: 44
    readonly property rect area: Qt.rect(80, bandH + searchBarH + 28, width - 160, height - bandH - searchBarH - 28 - 48)

    readonly property var layout: Layout.gridLayout(wins, area, 24).map(r => Qt.rect(r.x, r.y, r.width, r.height))

    // Keyboard selection
    property int current: 0
    property bool keyboard: false

    // ---- Drag & drop tracking ----------------------------------------------
    readonly property var dragged: OverviewManager.dragged
    readonly property real localCursorX: OverviewManager.dragGlobalX - monX
    readonly property real localCursorY: OverviewManager.dragGlobalY - monY
    readonly property bool isCursorOnThisScreen: dragged !== null &&
        localCursorX >= 0 && localCursorX < width &&
        localCursorY >= 0 && localCursorY < height

    readonly property int hoveredWs: isCursorOnThisScreen ? strip.wsAt(Qt.point(localCursorX, localCursorY)) : 0
    // Other-monitor drop cards are disabled to keep the strip symmetric.
    readonly property string hoveredOtherMon: ""
    readonly property bool isOverDesktop: isCursorOnThisScreen && hoveredWs === 0 && hoveredOtherMon === ""

    function syncHover(): void {
        if (!isCursorOnThisScreen) return;
        if (hoveredWs > 0) {
            OverviewManager.hoverMonitor = monName;
            OverviewManager.hoverWorkspace = hoveredWs;
        } else if (hoveredOtherMon !== "") {
            OverviewManager.hoverMonitor = hoveredOtherMon;
            OverviewManager.hoverWorkspace = 0;
        } else {
            OverviewManager.hoverMonitor = monName;
            OverviewManager.hoverWorkspace = 0;
        }
    }
    onHoveredWsChanged: if (isCursorOnThisScreen && hoveredWs > 0) syncHover()
    onIsOverDesktopChanged: if (isOverDesktop) syncHover()
    onIsCursorOnThisScreenChanged: syncHover()

    onOpenChanged: {
        if (open) {
            exitTimer.stop();
            exiting = false;
            current = 0;
            keyboard = false;
            OverviewManager.clearDrag();
            searchBar.clear();
        }
    }

    Connections {
        target: OverviewManager
        function onAboutToClose() {
            win.heldClients = OverviewManager.allClients;
            win.heldMonitors = OverviewManager.allMonitors;
            win.heldWins = win.liveWins;
            win.exiting = true;
            exitTimer.restart();
        }
    }

    Timer {
        id: exitTimer
        interval: Theme.durNormal
        onTriggered: {
            win.exiting = false;
            win.heldClients = [];
            win.heldMonitors = [];
            win.heldWins = [];
        }
    }

    // ---- Actions -----------------------------------------------------------
    function appIcon(appId) {
        if (!appId) return "";
        const entry = DesktopEntries.heuristicLookup(appId);
        if (entry && entry.icon) return Quickshell.iconPath(entry.icon, true);
        return Quickshell.iconPath(appId, true);
    }

    function focusWindow(client) {
        OverviewManager.closeOverview();
        Quickshell.execDetached(["sh", "-c",
            'mmsg dispatch "focusmon,$1"; mmsg dispatch "view,$2,1"; mmsg dispatch focusid "client,$3"',
            "sh", String(client.monitor), String(Layout.primaryTag(client)), String(client.id)]);
    }

    function killWindow(client) {
        Quickshell.execDetached(["mmsg", "dispatch", "killclient", `client,${client.id}`]);
        OverviewManager.removeClient(client.id);
    }

    function moveWindow(client, tagId) {
        Quickshell.execDetached(["mmsg", "dispatch", `tag,${tagId},1`, `client,${client.id}`]);
        OverviewManager.updateClientTag(client.id, tagId);
    }

    function moveWindowToMonitor(client, targetMon, tagId) {
        let script = 'mmsg dispatch "tagmon,$1" "client,$2"';
        if (tagId && tagId > 0)
            script += '; mmsg dispatch "tag,$3,1" "client,$2"';
        Quickshell.execDetached(["sh", "-c", script, "sh", String(targetMon), String(client.id), String(tagId || 0)]);
        OverviewManager.updateClientMonitor(client.id, targetMon, tagId);
    }

    function goWorkspace(wsId) {
        OverviewManager.closeOverview();
        Quickshell.execDetached(["sh", "-c", 'mmsg dispatch "focusmon,$1"; mmsg dispatch "view,$2,1"', "sh", String(monName), String(wsId)]);
    }

    // Drop the dragged window on the hovered workspace / monitor.
    function dropDragged() {
        const client = OverviewManager.dragged.client;
        const targetMon = OverviewManager.hoverMonitor || monName;
        const targetWs = OverviewManager.hoverWorkspace;
        if (targetMon !== client.monitor)
            moveWindowToMonitor(client, targetMon, targetWs);
        else if (targetWs && targetWs !== activeTag)
            moveWindow(client, targetWs);
        OverviewManager.clearDrag();
    }

    // Move the keyboard selection; past either end, hop to the next monitor.
    function step(delta) {
        keyboard = true;
        if (delta < 0) {
            if (current > 0) current--;
            else OverviewManager.switchMonitor("left");
        } else {
            if (current < wins.length - 1) current++;
            else OverviewManager.switchMonitor("right");
        }
    }

    function activateCurrent() {
        const n = wins.length;
        if (n > 0) focusWindow(wins[Math.min(current, n - 1)]);
    }

    // ---- Scene -------------------------------------------------------------
    // Background veil (click to dismiss)
    Rectangle {
        anchors.fill: parent
        color: Qt.rgba(0.04, 0.05, 0.08, 0.82)
        opacity: win.open ? 1 : 0
        Behavior on opacity {
            NumberAnimation {
                duration: win.open ? Theme.durSlow : Theme.durNormal
                easing.type: Easing.BezierSpline
                easing.bezierCurve: win.open ? Theme.curveMorph : Theme.curveClose
            }
        }

        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.AllButtons
            onClicked: OverviewManager.closeOverview()
        }
    }

    OverviewWorkspaceStrip {
        id: strip
        anchors.fill: parent
        open: win.open
        mapped: win.mapped
        bandH: win.bandH
        stripTop: win.stripTop
        cardCount: win.cardCount
        cardGap: win.cardGap
        cardW: win.cardW
        cardH: win.cardH
        activeTag: win.activeTag
        monName: win.monName
        clients: win.allClients
        monW: win.monW
        monOffX: win.monX
        monOffY: win.monY
        stamp: win.stamp
        onWorkspaceClicked: wsId => win.goWorkspace(wsId)
    }

    OverviewDropBanner {
        visible: win.open && OverviewManager.dragged !== null &&
                 OverviewManager.dragged.sourceMonitor !== win.monName &&
                 win.isCursorOnThisScreen && win.hoveredWs === 0
        anchors.centerIn: parent
        width: Math.min(540, parent.width - 160)
        z: 45
        monName: win.monName
        activeTag: win.activeTag
    }

    OverviewSearchBar {
        id: searchBar
        anchors.horizontalCenter: parent.horizontalCenter
        y: win.bandH + 12
        width: Math.min(480, parent.width - 160)
        z: 50
        opacity: win.open ? 1 : 0
        visible: opacity > 0
        Behavior on opacity {
            NumberAnimation {
                duration: win.open ? Theme.durNormal : Theme.durSnappy
                easing.type: Easing.BezierSpline
                easing.bezierCurve: win.open ? Theme.curveMorph : Theme.curveClose
            }
        }
        matchCount: win.wins.length
        onQueryEdited: {
            win.current = 0;
            win.keyboard = true;
        }
        onCleared: win.current = 0
        onStep: delta => win.step(delta)
        onActivateRequested: win.activateCurrent()
    }

    Text {
        visible: win.wins.length === 0 && win.open
        anchors.centerIn: parent
        text: OverviewManager.isSearching
            ? `No windows matching "${OverviewManager.searchQuery}"`
            : "No active windows on this workspace"
        font.family: "Inter, sans-serif"
        font.pixelSize: 18
        color: Qt.rgba(1, 1, 1, 0.45)
    }

    // Window grid
    Repeater {
        model: win.wins

        OverviewWindowTile {
            open: win.open
            mapped: win.mapped
            monName: win.monName
            monX: win.monX
            monY: win.monY
            viewWidth: win.width
            viewHeight: win.height
            layoutRect: win.layout[index]
            keyboardSelected: win.keyboard && OverviewManager.activeMonitorName === win.monName && index === win.current
            isDragged: win.dragged !== null && win.dragged.client.id === modelData.id
            dragging: win.dragged !== null
            shotSource: Layout.shotPath(modelData.id, win.stamp)
            iconSource: win.appIcon(modelData.appid)
            tagText: Layout.clientTagText(modelData, win.activeTag)

            onHovered: {
                OverviewManager.setActiveMonitor(win.monName);
                win.current = index;
            }
            onActivated: win.focusWindow(modelData)
            onKillRequested: win.killWindow(modelData)
            onDropped: win.dropDragged()
        }
    }

    OverviewDragGhost {
        visible: win.isCursorOnThisScreen && OverviewManager.dragged !== null
        z: 150
        cursorX: win.localCursorX
        cursorY: win.localCursorY
        overWorkspace: win.isCursorOnThisScreen &&
            (win.hoveredWs > 0 || win.hoveredOtherMon !== "" || (win.localCursorY >= 0 && win.localCursorY <= win.bandH + 12))
        shrinkScale: (win.cardW * 0.70) / cardW
        monName: win.monName
        shotSource: (win.open && OverviewManager.dragged?.client?.id) ? Layout.shotPath(OverviewManager.dragged.client.id, win.stamp) : ""
    }

    // Keep keyboard focus on the monitor the selection moved to
    Connections {
        target: OverviewManager
        function onActiveMonitorNameChanged() {
            if (OverviewManager.activeMonitorName !== win.monName) return;
            if (win.wins.length > 0 && (win.current < 0 || win.current >= win.wins.length))
                win.current = 0;
            win.keyboard = true;
            if (OverviewManager.isSearching) searchBar.focusEnd();
            else keyHandler.forceActiveFocus();
        }
    }

    // Keyboard navigation when the search field isn't focused
    Item {
        id: keyHandler
        anchors.fill: parent
        focus: win.open && OverviewManager.activeMonitorName === win.monName

        Keys.onPressed: event => {
            if (!win.open) return;
            const k = event.key;

            if (k === Qt.Key_Escape) {
                if (OverviewManager.dragged !== null) {
                    OverviewManager.clearDrag();
                } else if (OverviewManager.isSearching) {
                    OverviewManager.searchQuery = "";
                    win.current = 0;
                } else {
                    OverviewManager.closeOverview();
                }
                event.accepted = true;
            } else if (k === Qt.Key_Backspace) {
                if (OverviewManager.searchQuery.length > 0) {
                    OverviewManager.searchQuery = OverviewManager.searchQuery.slice(0, -1);
                    win.current = 0;
                    win.keyboard = true;
                }
                event.accepted = true;
            } else if ((k === Qt.Key_Return || k === Qt.Key_Enter) && win.wins.length > 0) {
                win.activateCurrent();
                event.accepted = true;
            } else if (k === Qt.Key_Left || k === Qt.Key_Up) {
                win.step(-1);
                event.accepted = true;
            } else if (k === Qt.Key_Right || k === Qt.Key_Down || k === Qt.Key_Tab) {
                win.step(1);
                event.accepted = true;
            } else if (!OverviewManager.isSearching && k >= Qt.Key_1 && k <= Qt.Key_5) {
                win.goWorkspace(k - Qt.Key_0);
                event.accepted = true;
            } else if (event.text && event.text.length > 0 && event.text.charCodeAt(0) >= 32) {
                if (!(event.modifiers & (Qt.ControlModifier | Qt.AltModifier | Qt.MetaModifier))) {
                    searchBar.appendText(event.text);
                    win.current = 0;
                    win.keyboard = true;
                    event.accepted = true;
                }
            }
        }
    }
}
