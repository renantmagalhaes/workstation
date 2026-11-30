import QtQuick
import "../Config"
import "../Services"
import "../Widgets"

// Quick toggles plus one shared detail list.
//
// Only one list is open at a time and both WiFi and Bluetooth render through
// the same DeviceRow, so adding a third device type later costs a case
// statement rather than another list implementation.
Item {
    id: root

    // "" | "network" | "bluetooth"
    property string section: "network"
    property bool showWifiPassword: false

    readonly property real tileWidth: (width - Theme.panelPad * 2 - 6) / 2

    implicitHeight: column.implicitHeight + Theme.panelPad * 2

    Component.onCompleted: {
        if (Control.wifiRadio) {
            Control.scanWifi();
        }
    }

    Component.onDestruction: Control.closeWifiPrompt()

    Connections {
        target: Control
        function onWifiPromptSsidChanged() {
            if (Control.wifiPromptSsid !== "") {
                root.showWifiPassword = false;
                wifiPasswordInput.text = "";
                Qt.callLater(() => wifiPasswordInput.forceActiveFocus());
            }
        }
    }

    function open(name) {
        section = section === name ? "" : name;
        if (section !== "network") {
            Control.closeWifiPrompt();
        }
        // Only scan while the network list is actually visible.
        if (section === "network" && Control.wifiRadio) {
            Control.scanWifi();
        }
    }

    Column {
        id: column

        anchors {
            left: parent.left
            right: parent.right
            top: parent.top
            margins: Theme.panelPad
        }
        spacing: 6

        Grid {
            columns: 2
            columnSpacing: 6
            rowSpacing: 6

            ControlTile {
                width: root.tileWidth
                title: "Network"
                detail: Control.networkSummary
                glyph: Control.ethConnected ? "󰈁" : Control.wifiConnected ? "󰖩" : Control.wifiRadio ? "󰖪" : "󰖪"
                checked: Control.ethConnected || Control.wifiConnected
                expandable: Control.wifiDevice !== "" || Control.ethDevice !== ""
                expanded: root.section === "network"
                onToggled: {
                    if (Control.ethConnected) {
                        Control.toggleEth();
                    } else if (Control.wifiDevice !== "") {
                        Control.toggleWifi();
                    } else if (Control.ethDevice !== "") {
                        Control.toggleEth();
                    }
                }
                onActivated: root.open("network")
            }

            ControlTile {
                width: root.tileWidth
                title: "Bluetooth"
                detail: Control.btSummary
                glyph: Control.btPowered ? "󰂯" : "󰂲"
                checked: Control.btPowered
                expandable: true
                expanded: root.section === "bluetooth"
                onToggled: Control.toggleBt()
                onActivated: root.open("bluetooth")
            }

            ControlTile {
                width: root.tileWidth
                title: "Do not disturb"
                detail: Control.dnd ? "silenced" : "notifying"
                glyph: Control.dnd ? "󰂛" : "󰂚"
                checked: Control.dnd
                onToggled: Control.toggleDnd()
            }

            ControlTile {
                width: root.tileWidth
                title: "Keep awake"
                detail: Control.keepAwake ? "idle blocked" : "idle allowed"
                glyph: "󰅶"
                checked: Control.keepAwake
                onToggled: Control.toggleKeepAwake()
            }

            ControlTile {
                width: root.tileWidth
                title: "Audio Out"
                detail: Audio.muted ? "muted" : `${Audio.percent}%`
                glyph: Audio.icon
                checked: !Audio.muted
                onToggled: Audio.toggleMute()
            }

            ControlTile {
                width: root.tileWidth
                title: "Microphone"
                detail: Audio.micMuted ? "muted" : `${Audio.micPercent}%`
                glyph: Audio.micIcon
                checked: !Audio.micMuted
                onToggled: Audio.toggleMicMute()
            }
        }

        // =====================================================================
        // SECTION: NETWORK (INTERNAL CABLE ADAPTER + WI-FI)
        // =====================================================================
        Column {
            width: parent.width
            spacing: 6
            visible: root.section === "network"

            // Section label: Wired / Cable Adapter
            Text {
                text: "INTERNAL CABLE ADAPTER"
                color: Theme.fgFaint
                font.family: Theme.fontFamily
                renderType: Text.QtRendering
                font.pixelSize: Theme.fontSizeSmall - 2
                font.weight: Font.DemiBold
                font.letterSpacing: 1
                visible: Control.ethDevice !== ""
            }

            // Wired Adapter Card
            EthernetCard {
                width: parent.width
                visible: Control.ethDevice !== ""
            }

            // Section label: Wi-Fi Networks with rescan & toggle
            Item {
                width: parent.width
                height: 24
                visible: Control.wifiDevice !== ""

                Text {
                    anchors.left: parent.left
                    anchors.verticalCenter: parent.verticalCenter
                    text: "WI-FI NETWORKS"
                    color: Theme.fgFaint
                    font.family: Theme.fontFamily
                    renderType: Text.QtRendering
                    font.pixelSize: Theme.fontSizeSmall - 2
                    font.weight: Font.DemiBold
                    font.letterSpacing: 1
                }

                Row {
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 6

                    // Rescan button
                    Rectangle {
                        anchors.verticalCenter: parent.verticalCenter
                        width: 22
                        height: 20
                        radius: 10
                        color: rescanMouse.containsMouse ? Theme.hover : Theme.tint
                        border.width: 1
                        border.color: Theme.islandBorder

                        Behavior on color {
                            ColorAnimation { duration: Theme.durSnappy }
                        }

                        Text {
                            anchors.centerIn: parent
                            text: "󰑐"
                            color: Control.scanning ? Theme.accent : rescanMouse.containsMouse ? Theme.fg : Theme.fgDim
                            font.family: Theme.iconFamily
                            renderType: Text.QtRendering
                            font.pixelSize: 11
                            rotation: Control.scanning ? 180 : 0

                            Behavior on rotation {
                                NumberAnimation { duration: 500 }
                            }
                        }

                        MouseArea {
                            id: rescanMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: Control.scanWifi(true)
                        }
                    }

                    // Wi-Fi On/Off pill
                    Rectangle {
                        id: wifiTogglePill
                        anchors.verticalCenter: parent.verticalCenter
                        height: 20
                        width: wifiToggleText.implicitWidth + 14
                        radius: 10
                        color: wifiToggleMouse.containsMouse ? Theme.hover : (Control.wifiRadio ? Theme.pressed : Theme.tint)
                        border.width: 1
                        border.color: Control.wifiRadio ? Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.4) : Theme.islandBorder

                        Behavior on color {
                            ColorAnimation { duration: Theme.durSnappy }
                        }

                        Text {
                            id: wifiToggleText
                            anchors.centerIn: parent
                            text: Control.wifiRadio ? "Wi-Fi On" : "Wi-Fi Off"
                            color: Control.wifiRadio ? Theme.accent : Theme.fgDim
                            font.family: Theme.fontFamily
                            renderType: Text.QtRendering
                            font.pixelSize: Theme.fontSizeSmall - 2
                            font.weight: Font.Medium
                        }

                        MouseArea {
                            id: wifiToggleMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: Control.toggleWifi()
                        }
                    }
                }
            }

            // Wi-Fi network list
            Flickable {
                width: parent.width
                height: Math.min(wifiListCol.implicitHeight, 220)
                contentHeight: wifiListCol.implicitHeight
                clip: true
                interactive: contentHeight > height
                boundsBehavior: Flickable.StopAtBounds
                visible: Control.wifiDevice !== "" && Control.wifiRadio && Control.wifiNetworks.length > 0

                Column {
                    id: wifiListCol
                    width: parent.width
                    spacing: 2

                    Repeater {
                        model: Control.wifiNetworks

                        delegate: DeviceRow {
                            required property var modelData

                            width: parent.width
                            label: modelData.ssid
                            selected: modelData.active === true
                            busy: Control.wifiConnectingSsid === modelData.ssid
                            badge: modelData.active ? "Connected" : (modelData.saved ? "Saved" : "")
                            rightIcon: modelData.security ? "󰌾" : ""
                            icon: {
                                const sig = modelData.signal || 0;
                                if (sig >= 75) return "󰤨";
                                if (sig >= 50) return "󰤥";
                                if (sig >= 25) return "󰤢";
                                return "󰤟";
                            }
                            onActivated: {
                                if (Control.wifiConnectingSsid !== "") return;
                                if (modelData.active) {
                                    Control.disconnectWifi();
                                } else if (modelData.saved || !modelData.security) {
                                    Control.closeWifiPrompt();
                                    Control.connectWifi(modelData.ssid, "");
                                } else if (modelData.security.indexOf("802.1X") !== -1) {
                                    Control.closeWifiPrompt();
                                    Control.wifiError = `${modelData.ssid} uses Enterprise (802.1X) — configure it in Network Connections`;
                                    Control.openEditor();
                                } else {
                                    Control.openWifiPrompt(modelData.ssid);
                                }
                            }
                        }
                    }
                }
            }

            // Inline Wi-Fi password prompt
            Rectangle {
                id: wifiPromptCard
                width: parent.width
                implicitHeight: wifiPromptCol.implicitHeight + 16
                radius: Theme.chipRadius + 2
                color: Theme.tint
                border.width: 1
                border.color: Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.45)
                visible: Control.wifiDevice !== "" && Control.wifiRadio && Control.wifiPromptOpen

                Column {
                    id: wifiPromptCol
                    anchors {
                        left: parent.left
                        right: parent.right
                        top: parent.top
                        margins: 8
                    }
                    spacing: 8

                    Item {
                        width: parent.width
                        height: 20

                        Row {
                            anchors.left: parent.left
                            anchors.right: promptCloseBtn.left
                            anchors.rightMargin: 6
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: 6

                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text: "󰌾"
                                color: Theme.accent
                                font.family: Theme.iconFamily
                                renderType: Text.QtRendering
                                font.pixelSize: 12
                            }

                            Text {
                                width: parent.width - 18
                                anchors.verticalCenter: parent.verticalCenter
                                text: `Password for ${Control.wifiPromptSsid}`
                                color: Theme.fg
                                font.family: Theme.fontFamily
                                renderType: Text.QtRendering
                                font.pixelSize: Theme.fontSizeSmall
                                font.weight: Font.DemiBold
                                elide: Text.ElideRight
                            }
                        }

                        Rectangle {
                            id: promptCloseBtn
                            anchors.right: parent.right
                            anchors.verticalCenter: parent.verticalCenter
                            width: 20
                            height: 20
                            radius: 10
                            color: promptCloseMouse.containsMouse ? Theme.hover : "transparent"

                            Text {
                                anchors.centerIn: parent
                                text: "󰅖"
                                color: promptCloseMouse.containsMouse ? Theme.fg : Theme.fgDim
                                font.family: Theme.iconFamily
                                renderType: Text.QtRendering
                                font.pixelSize: 11
                            }

                            MouseArea {
                                id: promptCloseMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: Control.closeWifiPrompt()
                            }
                        }
                    }

                    Rectangle {
                        width: parent.width
                        height: 30
                        radius: Theme.chipRadius
                        color: Theme.pressed
                        border.width: 1
                        border.color: wifiPasswordInput.activeFocus ? Theme.accent : Theme.islandBorder

                        TextInput {
                            id: wifiPasswordInput
                            anchors {
                                left: parent.left
                                right: toggleVisBtn.left
                                leftMargin: 10
                                rightMargin: 6
                                verticalCenter: parent.verticalCenter
                            }
                            color: Theme.fg
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontSizeSmall
                            echoMode: root.showWifiPassword ? TextInput.Normal : TextInput.Password
                            selectionColor: Theme.accent
                            selectedTextColor: Theme.onAccent
                            clip: true
                            enabled: Control.wifiConnectingSsid === ""

                            Text {
                                anchors.fill: parent
                                verticalAlignment: Text.AlignVCenter
                                visible: wifiPasswordInput.text.length === 0
                                text: "Enter Wi-Fi password…"
                                color: Theme.fgFaint
                                font.family: Theme.fontFamily
                                renderType: Text.QtRendering
                                font.pixelSize: Theme.fontSizeSmall
                            }

                            Keys.onPressed: event => {
                                if (event.key === Qt.Key_Escape) {
                                    Control.closeWifiPrompt();
                                    event.accepted = true;
                                } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                                    if (wifiPasswordInput.text.length > 0 && Control.wifiConnectingSsid === "") {
                                        Control.connectWifi(Control.wifiPromptSsid, wifiPasswordInput.text);
                                    }
                                    event.accepted = true;
                                }
                            }
                        }

                        Rectangle {
                            id: toggleVisBtn
                            anchors.right: parent.right
                            anchors.rightMargin: 4
                            anchors.verticalCenter: parent.verticalCenter
                            width: 22
                            height: 22
                            radius: 6
                            color: visMouse.containsMouse ? Theme.hover : "transparent"

                            Text {
                                anchors.centerIn: parent
                                text: root.showWifiPassword ? "󰈉" : "󰈈"
                                color: visMouse.containsMouse ? Theme.fg : Theme.fgDim
                                font.family: Theme.iconFamily
                                renderType: Text.QtRendering
                                font.pixelSize: 13
                            }

                            MouseArea {
                                id: visMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    root.showWifiPassword = !root.showWifiPassword;
                                    wifiPasswordInput.forceActiveFocus();
                                }
                            }
                        }
                    }

                    Row {
                        width: parent.width
                        spacing: 6
                        layoutDirection: Qt.RightToLeft

                        Rectangle {
                            height: 24
                            width: connectBtnText.implicitWidth + 18
                            radius: Theme.chipRadius
                            readonly property bool canSubmit: wifiPasswordInput.text.length > 0 && Control.wifiConnectingSsid === ""
                            color: canSubmit
                                ? (connectBtnMouse.containsMouse ? Qt.lighter(Theme.accent, 1.1) : Theme.accent)
                                : Theme.pressed
                            opacity: canSubmit ? 1.0 : 0.55

                            Text {
                                id: connectBtnText
                                anchors.centerIn: parent
                                text: Control.wifiConnectingSsid === Control.wifiPromptSsid ? "Connecting…" : "Connect"
                                color: parent.canSubmit ? Theme.onAccent : Theme.fgDim
                                font.family: Theme.fontFamily
                                renderType: Text.QtRendering
                                font.pixelSize: Theme.fontSizeSmall - 1
                                font.weight: Font.DemiBold
                            }

                            MouseArea {
                                id: connectBtnMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: parent.canSubmit ? Qt.PointingHandCursor : Qt.ArrowCursor
                                onClicked: {
                                    if (parent.canSubmit) {
                                        Control.connectWifi(Control.wifiPromptSsid, wifiPasswordInput.text);
                                    }
                                }
                            }
                        }

                        Rectangle {
                            height: 24
                            width: cancelBtnText.implicitWidth + 16
                            radius: Theme.chipRadius
                            color: cancelBtnMouse.containsMouse ? Theme.hover : Theme.tint
                            border.width: 1
                            border.color: Theme.islandBorder

                            Text {
                                id: cancelBtnText
                                anchors.centerIn: parent
                                text: "Cancel"
                                color: Theme.fgDim
                                font.family: Theme.fontFamily
                                renderType: Text.QtRendering
                                font.pixelSize: Theme.fontSizeSmall - 1
                            }

                            MouseArea {
                                id: cancelBtnMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: Control.closeWifiPrompt()
                            }
                        }
                    }
                }
            }

            // Wi-Fi error feedback
            Text {
                width: parent.width
                visible: Control.wifiDevice !== "" && Control.wifiRadio && Control.wifiError !== ""
                text: Control.wifiError
                color: Theme.urgent
                wrapMode: Text.WordWrap
                font.family: Theme.fontFamily
                renderType: Text.QtRendering
                font.pixelSize: Theme.fontSizeSmall - 1
            }

            Text {
                width: parent.width
                visible: Control.wifiDevice !== "" && (!Control.wifiRadio || Control.wifiNetworks.length === 0)
                text: !Control.wifiRadio ? "Wi-Fi radio is turned off" : (Control.scanning ? "Scanning for networks…" : "No Wi-Fi networks found")
                color: Theme.fgFaint
                font.family: Theme.fontFamily
                renderType: Text.QtRendering
                font.pixelSize: Theme.fontSizeSmall - 1
            }

            // Launch Network Connections GUI (nm-connection-editor)
            Rectangle {
                width: parent.width
                height: 26
                radius: Theme.chipRadius
                color: advMouse.containsMouse ? Theme.hover : Theme.tint
                border.width: 1
                border.color: advMouse.containsMouse ? Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.4) : Theme.islandBorder

                Behavior on color {
                    ColorAnimation { duration: Theme.durSnappy }
                }

                Row {
                    anchors.centerIn: parent
                    spacing: 6

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: "󰢻"
                        color: advMouse.containsMouse ? Theme.accent : Theme.fgDim
                        font.family: Theme.iconFamily
                        renderType: Text.QtRendering
                        font.pixelSize: 13
                    }

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: "Edit Network Connections…"
                        color: advMouse.containsMouse ? Theme.fg : Theme.fgDim
                        font.family: Theme.fontFamily
                        renderType: Text.QtRendering
                        font.pixelSize: Theme.fontSizeSmall - 1
                        font.weight: Font.Medium
                    }
                }

                MouseArea {
                    id: advMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: Control.openEditor()
                }
            }
        }

        // =====================================================================
        // SECTION: BLUETOOTH
        // =====================================================================
        Column {
            width: parent.width
            spacing: 6
            visible: root.section === "bluetooth"

            Item {
                width: parent.width
                height: 24

                Text {
                    anchors.left: parent.left
                    anchors.verticalCenter: parent.verticalCenter
                    text: "BLUETOOTH DEVICES"
                    color: Theme.fgFaint
                    font.family: Theme.fontFamily
                    renderType: Text.QtRendering
                    font.pixelSize: Theme.fontSizeSmall - 2
                    font.weight: Font.DemiBold
                    font.letterSpacing: 1
                }

                Rectangle {
                    id: btTogglePill
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    height: 20
                    width: btToggleText.implicitWidth + 14
                    radius: 10
                    color: btToggleMouse.containsMouse ? Theme.hover : (Control.btPowered ? Theme.pressed : Theme.tint)
                    border.width: 1
                    border.color: Control.btPowered ? Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.4) : Theme.islandBorder

                    Behavior on color {
                        ColorAnimation { duration: Theme.durSnappy }
                    }

                    Text {
                        id: btToggleText
                        anchors.centerIn: parent
                        text: Control.btPowered ? "Bluetooth On" : "Bluetooth Off"
                        color: Control.btPowered ? Theme.accent : Theme.fgDim
                        font.family: Theme.fontFamily
                        renderType: Text.QtRendering
                        font.pixelSize: Theme.fontSizeSmall - 2
                        font.weight: Font.Medium
                    }

                    MouseArea {
                        id: btToggleMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: Control.toggleBt()
                    }
                }
            }

            Column {
                width: parent.width
                spacing: 2
                visible: Control.btDevices.length > 0

                Repeater {
                    model: Control.btDevices

                    delegate: DeviceRow {
                        required property var modelData

                        width: parent.width
                        label: modelData.name
                        selected: modelData.connected === true
                        onActivated: Control.toggleBtDevice(modelData)
                    }
                }
            }

            Text {
                width: parent.width
                visible: Control.btDevices.length === 0
                text: Control.btPowered ? "No paired devices" : "Bluetooth is turned off"
                color: Theme.fgFaint
                font.family: Theme.fontFamily
                renderType: Text.QtRendering
                font.pixelSize: Theme.fontSizeSmall - 1
            }
        }

        Rectangle {
            width: parent.width
            height: 1
            color: Theme.fgFaint
            opacity: 0.5
        }

        // ---- Power profile ----------------------------------------------------
        Row {
            width: parent.width
            spacing: 4

            Repeater {
                model: Control.profiles

                delegate: Rectangle {
                    id: segment

                    required property var modelData

                    readonly property bool current: Control.profile === modelData

                    width: (root.width - Theme.panelPad * 2 - 8) / 3
                    height: 24
                    radius: Theme.chipRadius
                    color: segment.current ? Theme.pressed : segmentArea.containsMouse ? Theme.hover : Theme.tint

                    Behavior on color {
                        ColorAnimation {
                            duration: Theme.durSnappy
                        }
                    }

                    Text {
                        anchors.centerIn: parent
                        text: modelData === "power-saver" ? "saver" : modelData
                        color: segment.current ? Theme.fg : Theme.fgDim
                        font.family: Theme.fontFamily
                        renderType: Text.QtRendering
                        font.pixelSize: Theme.fontSizeSmall - 2
                        font.weight: segment.current ? Font.DemiBold : Font.Normal
                    }

                    MouseArea {
                        id: segmentArea

                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: Control.act(["profile", segment.modelData])
                    }
                }
            }
        }

        Rectangle {
            width: parent.width
            height: 1
            color: Theme.fgFaint
            opacity: 0.5
        }

        ThemePicker {
            width: parent.width
        }
    }
}
