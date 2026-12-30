import QtQuick
import "../../Config"

// Top row of the launcher: prompt icon, query field, clear button, mode tabs
// and close button. Owns the keyboard handling; actions go up as signals.
Item {
    id: row

    required property string mode
    required property string kind
    required property int windowCount
    // While a confirmation is pending, Enter confirms and any other key cancels.
    required property bool confirming

    signal edited(string text)
    signal navigate(int delta)
    signal activate(bool alternate)
    signal killRequested()
    signal cancelConfirm()
    signal acceptConfirm()

    readonly property alias text: input.text

    function focusInput(): void { input.forceActiveFocus(); }
    function clear(): void { input.text = ""; }

    height: 58

    // Prompt icon reflects the active mode / prefix
    Text {
        id: promptIcon
        anchors.left: parent.left
        anchors.leftMargin: 20
        anchors.verticalCenter: parent.verticalCenter
        font.family: Theme.iconFamily
        renderType: Text.QtRendering
        font.pixelSize: 20
        color: {
            if (row.kind === "calc") return "#00E5FF";
            if (row.kind === "cmd") return "#34D399";
            if (row.kind === "files") return "#FBBF24";
            if (row.kind === "web") return "#60A5FA";
            if (row.mode === "shortcuts") return "#FBBF24";
            if (row.mode === "windows") return "#A78BFA";
            return Theme.accent;
        }
        text: {
            if (row.kind === "calc") return "󰃬";
            if (row.kind === "cmd") return "󰞌";
            if (row.kind === "files") return "󰉋";
            if (row.kind === "web") return "󰍉";
            if (row.mode === "shortcuts") return "󰌌";
            if (row.mode === "windows") return "󱂬";
            return "󰍉";
        }

        Behavior on color {
            ColorAnimation { duration: Theme.durSnappy }
        }
    }

    // Clear button + mode tabs + close-launcher button
    Row {
        id: rightControls
        anchors.right: parent.right
        anchors.rightMargin: 16
        anchors.verticalCenter: parent.verticalCenter
        spacing: 8
        z: 10

        Rectangle {
            id: clearBtn
            width: 24
            height: 24
            radius: 12
            visible: input.text.length > 0
            anchors.verticalCenter: parent.verticalCenter
            color: clearMouse.containsMouse ? Theme.hover : Qt.rgba(255, 255, 255, 0.08)

            Text {
                anchors.centerIn: parent
                text: "󰅖"
                color: clearMouse.containsMouse ? Theme.fg : Theme.fgDim
                font.family: Theme.iconFamily
                renderType: Text.QtRendering
                font.pixelSize: 12
            }

            MouseArea {
                id: clearMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    input.text = "";
                    input.forceActiveFocus();
                }
            }
        }

        LauncherModeTabs {
            anchors.verticalCenter: parent.verticalCenter
            mode: row.mode
            windowCount: row.windowCount
            onPicked: modeId => {
                LauncherManager.setMode(modeId);
                input.forceActiveFocus();
            }
        }

        Rectangle {
            id: closeLauncherBtn
            width: 28
            height: 28
            radius: 14
            anchors.verticalCenter: parent.verticalCenter
            color: closeLauncherMouse.containsMouse ? Qt.rgba(0.937, 0.267, 0.267, 0.22) : Qt.rgba(255, 255, 255, 0.08)
            border.width: 1
            border.color: closeLauncherMouse.containsMouse ? Qt.rgba(0.937, 0.267, 0.267, 0.45) : Qt.rgba(255, 255, 255, 0.12)

            Behavior on color {
                ColorAnimation { duration: Theme.durSnappy }
            }

            Text {
                anchors.centerIn: parent
                text: "󰅖"
                font.family: Theme.iconFamily
                renderType: Text.QtRendering
                font.pixelSize: 13
                color: closeLauncherMouse.containsMouse ? "#EF4444" : Theme.fgDim
            }

            MouseArea {
                id: closeLauncherMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: LauncherManager.closeLauncher()
            }
        }
    }

    TextInput {
        id: input
        anchors.left: promptIcon.right
        anchors.leftMargin: 14
        anchors.right: rightControls.left
        anchors.rightMargin: 12
        anchors.verticalCenter: parent.verticalCenter
        color: Theme.fg
        font.family: Theme.fontFamily
        font.pixelSize: 17
        font.weight: Font.Medium
        selectionColor: Theme.accent
        selectedTextColor: Theme.onAccent
        clip: true
        focus: LauncherManager.open

        onTextChanged: row.edited(text)

        // Placeholder
        Text {
            anchors.verticalCenter: parent.verticalCenter
            anchors.left: parent.left
            anchors.right: parent.right
            elide: Text.ElideRight
            visible: input.text.length === 0
            color: Theme.fgDim
            font.family: Theme.fontFamily
            font.pixelSize: 15
            text: {
                if (row.kind === "cmd") return "Type shell command to execute...";
                if (row.kind === "files") return "Search files and folders in home...";
                if (row.kind === "web") return "Search web on DuckDuckGo...";
                if (row.mode === "shortcuts") return "Search MangoWM shortcuts...";
                if (row.mode === "windows") return "Search open windows...";
                if (row.mode === "apps") return "Search applications...";
                return "Search apps, open windows, =calc, >cmd, /files, ?web...";
            }
        }

        Keys.onPressed: event => {
            const shift = event.modifiers & Qt.ShiftModifier;
            const ctrl = event.modifiers & Qt.ControlModifier;
            const alt = event.modifiers & Qt.AltModifier;
            const isEnter = event.key === Qt.Key_Return || event.key === Qt.Key_Enter;

            if (row.confirming) {
                if (isEnter) row.acceptConfirm();
                else row.cancelConfirm();
                event.accepted = true;
                return;
            }

            event.accepted = true;
            if (event.key === Qt.Key_Escape) {
                LauncherManager.closeLauncher();
            } else if (event.key === Qt.Key_Down || (ctrl && event.key === Qt.Key_J)) {
                row.navigate(1);
            } else if (event.key === Qt.Key_Up || (ctrl && event.key === Qt.Key_K)) {
                row.navigate(-1);
            } else if (event.key === Qt.Key_PageDown) {
                row.navigate(5);
            } else if (event.key === Qt.Key_PageUp) {
                row.navigate(-5);
            } else if (event.key === Qt.Key_Tab) {
                LauncherManager.cycleMode(true);
            } else if (event.key === Qt.Key_Backtab) {
                LauncherManager.cycleMode(false);
            } else if (isEnter) {
                row.activate(shift || alt || ctrl);
            } else if (shift && event.key === Qt.Key_Delete) {
                row.killRequested();
            } else {
                event.accepted = false;
            }
        }
    }
}
