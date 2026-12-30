pragma ComponentBehavior: Bound

import QtQuick
import "../Config"
import "Launcher"

// Spotlight-style launcher card: composition of the search row, result list,
// footer and confirmation dialog. Selection state and activation live here.
Item {
    id: root

    readonly property int maxVisibleHeight: 480
    readonly property int panelWidth: 700

    // Minimum card height while the confirmation dialog is up; animated here
    // (not on `height`) so the card never chases its own animated content.
    property real minHeight: root.pendingSystemAction ? 240 : 0
    Behavior on minHeight {
        NumberAnimation { duration: Theme.durNormal; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.curveMorph }
    }

    width: panelWidth
    implicitWidth: panelWidth
    implicitHeight: Math.max(root.minHeight, Math.min(col.implicitHeight, 620))
    height: implicitHeight

    readonly property string mode: launcherModel.mode
    readonly property string kind: launcherModel.kind
    readonly property var modelItems: launcherModel.items
    readonly property var selectableIndices: launcherModel.selectableIndices

    LauncherModel {
        id: launcherModel
    }

    property var pendingSystemAction: null
    onPendingSystemActionChanged: {
        if (pendingSystemAction) {
            Qt.callLater(() => searchRow.focusInput());
        }
    }

    function cancelPendingAction(): void {
        pendingSystemAction = null;
        searchRow.focusInput();
    }

    function confirmPendingAction(): void {
        if (!pendingSystemAction) return;
        const action = pendingSystemAction;
        pendingSystemAction = null;
        LauncherManager.executeSystemAction(action);
    }

    property int currentSelectable: 0

    onModelItemsChanged: {
        currentSelectable = 0;
    }

    function moveSelection(delta) {
        const total = selectableIndices.length;
        if (total === 0) return;
        currentSelectable = (currentSelectable + delta + total) % total;
        ensureVisible();
    }

    function ensureVisible() {
        if (selectableIndices.length === 0) return;
        results.positionAt(selectableIndices[currentSelectable]);
    }

    function activateCurrent(shift) {
        if (selectableIndices.length === 0) return;
        const targetModelIndex = selectableIndices[currentSelectable];
        const item = modelItems[targetModelIndex];
        if (!item || item.isHeader) return;

        if (item.kind === "calc") {
            LauncherManager.copyCalc(item.data.raw ?? item.data.result);
        } else if (item.kind === "window") {
            if (shift) {
                LauncherManager.launchWindowApp(item.data);
            } else {
                LauncherManager.focusWindow(item.data);
            }
        } else if (item.kind === "app") {
            LauncherManager.launchApp(item.data);
        } else if (item.kind === "cmd") {
            LauncherManager.executeCommand(item.data.cmd, shift);
        } else if (item.kind === "web") {
            LauncherManager.searchWeb(item.data.query);
        } else if (item.kind === "file") {
            LauncherManager.openFile(item.data.path, shift);
        } else if (item.kind === "system") {
            if (item.data.confirm) {
                root.pendingSystemAction = item.data;
            } else {
                LauncherManager.executeSystemAction(item.data);
            }
        } else if (item.kind === "theme") {
            Settings.theme = item.data.id;
            LauncherManager.closeLauncher();
        }
    }

    function killCurrent() {
        if (selectableIndices.length === 0) return;
        const item = modelItems[selectableIndices[currentSelectable]];
        if (item && item.kind === "window") {
            LauncherManager.killWindow(item.data);
        }
    }

    Connections {
        target: LauncherManager
        function onOpenChanged() {
            root.pendingSystemAction = null;
            if (LauncherManager.open) {
                searchRow.clear();
                root.currentSelectable = 0;
                results.playIntro();
                Qt.callLater(() => searchRow.focusInput());
            }
        }
    }

    // Card background: rounded translucent dark glass
    Rectangle {
        id: bgCard
        anchors.fill: parent
        radius: 18
        color: Qt.rgba(0.08, 0.09, 0.13, 0.82)
        border.width: 1
        border.color: Qt.rgba(255, 255, 255, 0.18)

        // Outer glow/shadow
        Rectangle {
            z: -1
            anchors.fill: parent
            anchors.margins: -1
            radius: 19
            color: "transparent"
            border.width: 1
            border.color: Qt.rgba(1, 1, 1, 0.08)
        }
    }

    Column {
        id: col
        width: parent.width

        LauncherSearchRow {
            id: searchRow
            width: parent.width
            mode: root.mode
            kind: root.kind
            windowCount: launcherModel.filteredWindows.length
            confirming: root.pendingSystemAction !== null
            onEdited: text => {
                root.pendingSystemAction = null;
                LauncherManager.searchQuery = text;
            }
            onNavigate: delta => root.moveSelection(delta)
            onActivate: alternate => root.activateCurrent(alternate)
            onKillRequested: root.killCurrent()
            onCancelConfirm: root.cancelPendingAction()
            onAcceptConfirm: root.confirmPendingAction()
        }

        // Divider
        Rectangle {
            width: parent.width
            height: 1
            color: Qt.rgba(1, 1, 1, 0.08)
        }

        LauncherResultList {
            id: results
            width: parent.width
            items: root.modelItems
            selectableIndices: root.selectableIndices
            currentSelectable: root.currentSelectable
            mode: root.mode
            maxVisibleHeight: root.maxVisibleHeight
            onRowClicked: modelIndex => {
                const selIdx = root.selectableIndices.indexOf(modelIndex);
                if (selIdx !== -1) root.currentSelectable = selIdx;
                root.activateCurrent(false);
            }
        }

        // Divider above footer
        Rectangle {
            width: parent.width
            height: 1
            color: Qt.rgba(1, 1, 1, 0.08)
        }

        LauncherFooter {
            width: parent.width
            mode: root.mode
            kind: root.kind
            windowCount: launcherModel.filteredWindows.length
            shortcutCount: launcherModel.filteredShortcuts.length
        }
    }

    LauncherConfirmDialog {
        anchors.fill: parent
        action: root.pendingSystemAction
        onCancelled: root.cancelPendingAction()
        onConfirmed: root.confirmPendingAction()
    }
}
