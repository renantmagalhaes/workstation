//@ pragma IconTheme Papirus
import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Io
import "Theme.js" as Theme

// Searchable process picker launched from the context menu, the QuickShell
// launcher, or the Kill Process desktop entry. Selecting a process kills its
// entire process tree via scripts/kill-process-tree.sh.
ShellRoot {
    id: root

    readonly property string monitorName: Quickshell.env("KILL_MONITOR") || ""
    readonly property string killTreeScript: Quickshell.env("HOME") + "/.dotfiles/mangowm/scripts/kill-process-tree.sh"

    property var processes: []
    property string query: ""
    property string selectedKey: ""

    readonly property var filtered: {
        const all = root.processes || [];
        const q = root.query.trim().toLowerCase();
        if (!q) return all;
        const tokens = q.split(/\s+/).filter(Boolean);
        return all.filter(p => tokens.every(t => p.searchText.includes(t)));
    }

    function targetScreen() {
        for (let i = 0; i < Quickshell.screens.length; i++) {
            if (Quickshell.screens[i].name === root.monitorName)
                return Quickshell.screens[i];
        }
        return Quickshell.screens[0];
    }

    function syncSelection() {
        const list = root.filtered;
        if (list.length === 0) {
            root.selectedKey = "";
            return;
        }
        let found = false;
        for (let i = 0; i < list.length; i++) {
            if (list[i].key === root.selectedKey) {
                found = true;
                break;
            }
        }
        if (!found)
            root.selectedKey = list[0].key;
    }

    function selectedIndex() {
        const list = root.filtered;
        for (let i = 0; i < list.length; i++) {
            if (list[i].key === root.selectedKey)
                return i;
        }
        return -1;
    }

    function moveSelection(delta) {
        const list = root.filtered;
        if (list.length === 0) return;
        let idx = root.selectedIndex();
        if (idx < 0) idx = 0;
        idx = (idx + delta + list.length) % list.length;
        root.selectedKey = list[idx].key;
        processList.positionViewAtIndex(idx, ListView.Contain);
    }

    function refresh() {
        if (!listProc.running)
            listProc.running = true;
    }

    function killGroup(group) {
        if (!group || !group.pids || group.pids.length === 0) return;
        Quickshell.execDetached(["bash", root.killTreeScript, ...group.pids.map(String)]);
        Qt.quit();
    }

    function killSelected() {
        const list = root.filtered;
        for (let i = 0; i < list.length; i++) {
            if (list[i].key === root.selectedKey) {
                root.killGroup(list[i]);
                return;
            }
        }
    }

    onQueryChanged: {
        root.selectedKey = "";
        root.syncSelection();
        if (processList)
            processList.positionViewAtIndex(0, ListView.Beginning);
    }

    onFilteredChanged: root.syncSelection()

    Process {
        id: listProc
        command: ["sh", "-c", 'ps -u "$(id -un)" -o pid=,ppid=,args= --sort=pid']
        stdout: StdioCollector {
            onStreamFinished: {
                const groups = new Map();
                const lines = text.split("\n");
                for (const line of lines) {
                    const m = line.match(/^\s*(\d+)\s+(\d+)\s+(.*)$/);
                    if (!m) continue;
                    const pid = parseInt(m[1], 10);
                    const ppid = parseInt(m[2], 10);
                    const args = m[3].trim();
                    if (!args) continue;

                    // Don't list the picker/helper itself or the transient ps.
                    if (args.includes("quickshell-menu/kill-process.qml")) continue;
                    if (args.includes("scripts/kill-process.sh")) continue;
                    if (args.includes("scripts/kill-process-tree.sh")) continue;
                    if (/^ps -u /.test(args)) continue;

                    const first = args.split(/\s+/)[0];
                    const name = first.split("/").pop() || first;
                    const key = name.toLowerCase();
                    let group = groups.get(key);
                    if (!group) {
                        group = {
                            key: key,
                            name: name,
                            pids: [],
                            ppids: [],
                            argsList: [],
                            searchParts: []
                        };
                        groups.set(key, group);
                    }
                    group.pids.push(pid);
                    group.ppids.push(ppid);
                    group.argsList.push(args);
                    group.searchParts.push(name + " " + args + " " + pid + " " + ppid);
                }
                const out = Array.from(groups.values()).map(g => {
                    const count = g.pids.length;
                    const argsPreview = count === 1
                        ? g.argsList[0]
                        : g.argsList[0] + "  (+" + (count - 1) + " more)";
                    return {
                        key: g.key,
                        name: g.name,
                        pids: g.pids,
                        count: count,
                        ppid: g.ppids[0],
                        args: argsPreview,
                        badge: count === 1 ? ("PID " + g.pids[0]) : (count + " procs"),
                        searchText: g.searchParts.join(" ").toLowerCase()
                    };
                });
                out.sort((a, b) => a.name.toLowerCase().localeCompare(b.name.toLowerCase()));
                root.processes = out;
            }
        }
    }

    Timer {
        id: refreshTimer
        interval: 2000
        repeat: true
        running: true
        triggeredOnStart: true
        onTriggered: root.refresh()
    }

    Component.onCompleted: root.refresh()

    PanelWindow {
        id: win
        screen: root.targetScreen()
        color: "transparent"
        exclusionMode: ExclusionMode.Ignore

        WlrLayershell.namespace: "mango-kill-process"
        WlrLayershell.layer: WlrLayershell.Overlay
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

        anchors {
            top: true
            bottom: true
            left: true
            right: true
        }

        MouseArea {
            anchors.fill: parent
            onClicked: Qt.quit()
        }

        Rectangle {
            id: card
            anchors.centerIn: parent
            width: Math.min(680, Math.max(340, win.width - 32))
            height: Math.min(560, Math.max(300, win.height - 64))
            radius: Theme.radiusOuter + 4
            color: Theme.bg
            border.width: 1
            border.color: Theme.border
            clip: true

            MouseArea {
                anchors.fill: parent
            }

            // ---------- Header ----------
            Item {
                id: header
                anchors.top: parent.top
                anchors.left: parent.left
                anchors.right: parent.right
                height: 62

                Rectangle {
                    id: headerIcon
                    anchors.left: parent.left
                    anchors.leftMargin: 18
                    anchors.verticalCenter: parent.verticalCenter
                    width: 36
                    height: 36
                    radius: 10
                    color: Qt.rgba(0.94, 0.27, 0.27, 0.15)
                    border.width: 1
                    border.color: Qt.rgba(0.94, 0.27, 0.27, 0.32)

                    Text {
                        anchors.centerIn: parent
                        text: "󰅖"
                        font.family: Theme.fontFamily
                        font.pixelSize: 18
                        color: "#EF4444"
                    }
                }

                Column {
                    anchors.left: headerIcon.right
                    anchors.leftMargin: 12
                    anchors.right: closeBtn.left
                    anchors.rightMargin: 12
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 2

                    Text {
                        text: "KILL PROCESS"
                        color: Theme.fg
                        font.family: Theme.fontFamily
                        font.pixelSize: 14
                        font.weight: Font.Bold
                        font.letterSpacing: 0.8
                    }

                    Text {
                        width: parent.width
                        text: "Search running processes · killing removes the whole process tree"
                        color: Theme.fgDim
                        font.family: Theme.fontFamily
                        font.pixelSize: 11
                        elide: Text.ElideRight
                    }
                }

                Rectangle {
                    id: closeBtn
                    anchors.right: parent.right
                    anchors.rightMargin: 16
                    anchors.verticalCenter: parent.verticalCenter
                    width: 28
                    height: 28
                    radius: 14
                    color: closeMouse.containsMouse ? Qt.rgba(0.94, 0.27, 0.27, 0.24) : Qt.rgba(1, 1, 1, 0.06)

                    Text {
                        anchors.centerIn: parent
                        text: "󰅖"
                        font.family: Theme.fontFamily
                        font.pixelSize: 12
                        color: closeMouse.containsMouse ? "#EF4444" : Theme.fgDim
                    }

                    MouseArea {
                        id: closeMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: Qt.quit()
                    }
                }
            }

            // ---------- Search ----------
            Rectangle {
                id: searchBox
                anchors.top: header.bottom
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.leftMargin: 16
                anchors.rightMargin: 16
                height: 38
                radius: 10
                color: Qt.rgba(1, 1, 1, 0.06)
                border.width: 1
                border.color: searchInput.activeFocus ? Theme.accent : Theme.border

                Row {
                    anchors.fill: parent
                    anchors.leftMargin: 12
                    anchors.rightMargin: 12
                    spacing: 8

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: "󰍉"
                        font.family: Theme.fontFamily
                        font.pixelSize: 14
                        color: Theme.fgDim
                    }

                    TextInput {
                        id: searchInput
                        width: parent.width - 30
                        anchors.verticalCenter: parent.verticalCenter
                        focus: true
                        color: Theme.fg
                        font.family: Theme.fontFamily
                        font.pixelSize: 13
                        selectionColor: Theme.accent
                        selectedTextColor: Theme.fgSelected
                        clip: true

                        onTextChanged: root.query = text

                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            visible: searchInput.text.length === 0
                            text: "Search processes by name, command, or PID..."
                            color: Theme.fgDim
                            font.family: Theme.fontFamily
                            font.pixelSize: 13
                        }

                        Keys.onPressed: event => {
                            const ctrl = event.modifiers & Qt.ControlModifier;
                            if (event.key === Qt.Key_Escape) {
                                Qt.quit();
                                event.accepted = true;
                            } else if (event.key === Qt.Key_Down || (ctrl && event.key === Qt.Key_J)) {
                                root.moveSelection(1);
                                event.accepted = true;
                            } else if (event.key === Qt.Key_Up || (ctrl && event.key === Qt.Key_K)) {
                                root.moveSelection(-1);
                                event.accepted = true;
                            } else if (event.key === Qt.Key_PageDown) {
                                root.moveSelection(8);
                                event.accepted = true;
                            } else if (event.key === Qt.Key_PageUp) {
                                root.moveSelection(-8);
                                event.accepted = true;
                            } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                                root.killSelected();
                                event.accepted = true;
                            }
                        }
                    }
                }
            }

            Rectangle {
                id: topDivider
                anchors.top: searchBox.bottom
                anchors.topMargin: 12
                anchors.left: parent.left
                anchors.right: parent.right
                height: 1
                color: Theme.border
            }

            // ---------- Process list ----------
            ListView {
                id: processList
                anchors.top: topDivider.bottom
                anchors.bottom: bottomDivider.top
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.leftMargin: 8
                anchors.rightMargin: 8
                anchors.topMargin: 6
                anchors.bottomMargin: 6
                clip: true
                spacing: 2
                model: root.filtered
                boundsBehavior: Flickable.StopAtBounds

                delegate: Rectangle {
                    id: row
                    required property var modelData
                    required property int index
                    readonly property bool isSelected: row.modelData.key === root.selectedKey

                    width: processList.width
                    height: 50
                    radius: Theme.radiusRow
                    color: row.isSelected ? Theme.accentBg : (rowMouse.containsMouse ? Qt.rgba(1, 1, 1, 0.05) : "transparent")
                    border.width: row.isSelected ? 1 : 0
                    border.color: Theme.accent

                    MouseArea {
                        id: rowMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onEntered: root.selectedKey = row.modelData.key
                        onClicked: {
                            root.selectedKey = row.modelData.key;
                            root.killGroup(row.modelData);
                        }
                    }

                    Item {
                        anchors.fill: parent
                        anchors.leftMargin: 10
                        anchors.rightMargin: 10

                        Rectangle {
                            id: rowIcon
                            anchors.left: parent.left
                            anchors.verticalCenter: parent.verticalCenter
                            width: 30
                            height: 30
                            radius: 8
                            color: Qt.rgba(1, 1, 1, 0.06)

                            Text {
                                anchors.centerIn: parent
                                text: row.modelData.name.length > 0 ? row.modelData.name[0].toUpperCase() : "?"
                                color: row.isSelected ? Theme.fgSelected : Theme.fg
                                font.family: Theme.fontFamily
                                font.pixelSize: 13
                                font.weight: Font.Bold
                            }
                        }

                        Rectangle {
                            id: pidBadge
                            anchors.right: parent.right
                            anchors.verticalCenter: parent.verticalCenter
                            height: 20
                            width: pidText.implicitWidth + 12
                            radius: 6
                            color: row.isSelected ? Qt.rgba(0.55, 0.36, 0.96, 0.28) : Qt.rgba(1, 1, 1, 0.06)

                            Text {
                                id: pidText
                                anchors.centerIn: parent
                                text: row.modelData.badge
                                color: row.isSelected ? Theme.fgSelected : Theme.fgDim
                                font.family: Theme.fontFamily
                                font.pixelSize: 10
                                font.weight: Font.DemiBold
                            }
                        }

                        Column {
                            anchors.left: rowIcon.right
                            anchors.leftMargin: 10
                            anchors.right: pidBadge.left
                            anchors.rightMargin: 10
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: 2

                            Text {
                                width: parent.width
                                text: row.modelData.name
                                color: row.isSelected ? Theme.fgSelected : Theme.fg
                                font.family: Theme.fontFamily
                                font.pixelSize: 13
                                font.weight: Font.DemiBold
                                elide: Text.ElideRight
                            }

                            Text {
                                width: parent.width
                                text: row.modelData.args
                                color: Theme.fgDim
                                font.family: Theme.fontFamily
                                font.pixelSize: 10
                                elide: Text.ElideRight
                            }
                        }
                    }
                }
            }

            // Empty state
            Item {
                anchors.fill: processList
                visible: root.filtered.length === 0
                Column {
                    anchors.centerIn: parent
                    spacing: 6
                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: "󰅖"
                        color: Qt.rgba(1, 1, 1, 0.25)
                        font.family: Theme.fontFamily
                        font.pixelSize: 24
                    }
                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: root.processes.length === 0
                            ? "Loading processes..."
                            : "No processes match \"" + root.query + "\""
                        color: Theme.fgDim
                        font.family: Theme.fontFamily
                        font.pixelSize: 12
                    }
                }
            }

            Rectangle {
                id: bottomDivider
                anchors.bottom: footer.top
                anchors.left: parent.left
                anchors.right: parent.right
                height: 1
                color: Theme.border
            }

            // ---------- Footer ----------
            Item {
                id: footer
                anchors.bottom: parent.bottom
                anchors.left: parent.left
                anchors.right: parent.right
                height: 36

                Row {
                    anchors.left: parent.left
                    anchors.leftMargin: 16
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 14

                    Row {
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 5
                        Rectangle {
                            width: 30; height: 18; radius: 4; color: Qt.rgba(1, 1, 1, 0.08)
                            Text { anchors.centerIn: parent; text: "↑↓"; font.family: Theme.fontFamily; font.pixelSize: 10; color: Theme.fgDim }
                        }
                        Text { text: "Navigate"; anchors.verticalCenter: parent.verticalCenter; color: Theme.fgDim; font.family: Theme.fontFamily; font.pixelSize: 11 }
                    }

                    Row {
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 5
                        Rectangle {
                            width: 20; height: 18; radius: 4; color: Qt.rgba(1, 1, 1, 0.08)
                            Text { anchors.centerIn: parent; text: "↵"; font.family: Theme.fontFamily; font.pixelSize: 11; color: Theme.fgDim }
                        }
                        Text { text: "Kill tree"; anchors.verticalCenter: parent.verticalCenter; color: Theme.fgDim; font.family: Theme.fontFamily; font.pixelSize: 11 }
                    }

                    Row {
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 5
                        Rectangle {
                            width: 28; height: 18; radius: 4; color: Qt.rgba(1, 1, 1, 0.08)
                            Text { anchors.centerIn: parent; text: "Esc"; font.family: Theme.fontFamily; font.pixelSize: 10; color: Theme.fgDim }
                        }
                        Text { text: "Close"; anchors.verticalCenter: parent.verticalCenter; color: Theme.fgDim; font.family: Theme.fontFamily; font.pixelSize: 11 }
                    }
                }

                Text {
                    anchors.right: parent.right
                    anchors.rightMargin: 16
                    anchors.verticalCenter: parent.verticalCenter
                    text: root.filtered.length + " of " + root.processes.length + " processes"
                    color: Theme.fgDim
                    font.family: Theme.fontFamily
                    font.pixelSize: 11
                }
            }
        }

        Component.onCompleted: Qt.callLater(() => searchInput.forceActiveFocus())
    }
}
