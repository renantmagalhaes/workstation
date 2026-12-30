import QtQuick
import "../Config"
import "../Services"
import "../Widgets"

// Control centre.
//
// Two levels, like a phone's quick settings:
//   main      -- four toggle tiles, power profile, appearance
//   network / bluetooth -- a drill-in list reached from a tile's chevron,
//                with a back arrow and the one on/off switch for that radio
//
// Swapping whole views (instead of unfolding lists in the middle of the page)
// means nothing below a tile ever jumps; the panel just eases to the new
// view's height while the views crossfade.
Item {
    id: root

    // "main" | "network" | "bluetooth"
    property string view: "main"

    readonly property bool hasWifi: Control.wifiDevice !== ""
    readonly property bool hasEth: Control.ethDevice !== ""
    // What the Network tile says: the link actually in use, by kind rather
    // than by interface name.
    readonly property string networkDetail: {
        if (Control.ethConnected) return Control.ethSpeedText !== "" ? `Ethernet · ${Control.ethSpeedText}` : "Ethernet";
        if (Control.wifiConnected) return Control.wifiSsid;
        if (Control.ethCarrier) return "Cable plugged in";
        if (hasWifi && !Control.wifiRadio) return "Offline · Wi-Fi off";
        return "Offline";
    }

    // The scan list, with the network you're on pinned first even before any
    // scan result has arrived -- Control already knows its name from the
    // state probe.
    readonly property var wifiRows: {
        const list = Control.wifiNetworks ?? [];
        if (!Control.wifiConnected || list.some(n => n.active || n.ssid === Control.wifiSsid)) return list;
        return [{ ssid: Control.wifiSsid, active: true, saved: true, signal: 100, security: "" }].concat(list);
    }

    readonly property Item currentView: view === "network" ? networkView : view === "bluetooth" ? btView : mainView

    implicitHeight: currentView.implicitHeight + Theme.panelPad * 2

    function show(name) {
        view = name;
        if (name !== "network") Control.closeWifiPrompt();
    }

    // Scans run only while this is true (see Control.wifiListVisible).
    Binding {
        target: Control
        property: "wifiListVisible"
        value: root.view === "network"
    }

    Component.onDestruction: {
        Control.wifiListVisible = false;
        Control.closeWifiPrompt();
    }

    // ---- View plumbing -------------------------------------------------------
    // Each view slides a few pixels in the direction of travel as it fades:
    // forward into a detail view comes from the right, back comes from the left.
    component View: Column {
        id: v

        required property string name
        readonly property bool current: root.view === name
        readonly property real travel: name === "main" ? -14 : 14

        x: Theme.panelPad + (current ? 0 : travel)
        y: Theme.panelPad
        width: root.width - Theme.panelPad * 2
        spacing: 8
        opacity: current ? 1 : 0
        visible: opacity > 0
        enabled: current

        Behavior on opacity {
            NumberAnimation {
                duration: Theme.durNormal
                easing.type: Easing.OutCubic
            }
        }
        Behavior on x {
            NumberAnimation {
                duration: Theme.durNormal
                easing.type: Easing.OutCubic
            }
        }
    }

    // Back arrow, title, and trailing controls for a detail view.
    component DetailHeader: Item {
        id: header

        property string title: ""
        default property alias trailing: trailingRow.data

        width: parent.width
        height: 30

        IconButton {
            id: back

            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            size: 26
            glyph: "󰅁"
            idleColor: Theme.fg
            onActivated: root.show("main")
        }

        Text {
            anchors.left: back.right
            anchors.leftMargin: 6
            anchors.verticalCenter: parent.verticalCenter
            text: header.title
            color: Theme.fg
            font.family: Theme.fontFamily
            renderType: Text.QtRendering
            font.pixelSize: Theme.fontSize
            font.weight: Font.DemiBold
        }

        Row {
            id: trailingRow

            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            spacing: 8
        }
    }

    // Label for one link inside the Network view, with its own controls.
    component GroupHeader: Item {
        property string title: ""
        default property alias trailing: groupTrailing.data

        width: parent.width
        height: 24

        SectionLabel {
            anchors.left: parent.left
            anchors.leftMargin: 4
            anchors.verticalCenter: parent.verticalCenter
            text: parent.title
        }

        Row {
            id: groupTrailing

            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            spacing: 8
        }
    }

    component Hint: Text {
        width: parent.width
        color: Theme.fgFaint
        wrapMode: Text.WordWrap
        font.family: Theme.fontFamily
        renderType: Text.QtRendering
        font.pixelSize: Theme.fontSizeSmall - 1
        leftPadding: 4
    }

    // ---- Main ----------------------------------------------------------------
    View {
        id: mainView
        name: "main"

        readonly property real tileWidth: (width - 8) / 2

        Grid {
            columns: 2
            columnSpacing: 8
            rowSpacing: 8

            // Covers both links, so there is no single thing for it to switch
            // off: the whole tile opens the Network view, where cable and
            // Wi-Fi each have their own switch. Lit whenever either is up.
            ControlTile {
                width: mainView.tileWidth
                title: "Network"
                detail: root.networkDetail
                glyph: Control.ethConnected ? "󰈁" : Control.wifiConnected ? "󰖩" : Control.ethCarrier ? "󰈀" : Control.wifiRadio ? "󰤯" : "󰖪"
                checked: Control.ethConnected || Control.wifiConnected
                available: root.hasWifi || root.hasEth
                expandable: true
                toggleable: false
                onActivated: root.show("network")
            }

            ControlTile {
                width: mainView.tileWidth
                title: "Bluetooth"
                detail: Control.btSummary
                glyph: Control.btPowered ? "󰂯" : "󰂲"
                checked: Control.btPowered
                expandable: true
                onToggled: Control.toggleBt()
                onActivated: root.show("bluetooth")
            }

            ControlTile {
                width: mainView.tileWidth
                title: "Do not disturb"
                detail: Control.dnd ? "Silenced" : "Off"
                glyph: Control.dnd ? "󰂛" : "󰂚"
                checked: Control.dnd
                onToggled: Control.toggleDnd()
            }

            ControlTile {
                width: mainView.tileWidth
                title: "Keep awake"
                detail: Control.keepAwake ? "Idle blocked" : "Off"
                glyph: "󰅶"
                checked: Control.keepAwake
                onToggled: Control.toggleKeepAwake()
            }
        }

        Item {
            width: parent.width
            height: 2
        }

        SectionLabel {
            text: "Power"
            visible: Control.profile !== ""
        }

        // Segmented control with a highlight that slides between segments.
        Item {
            id: profiles

            readonly property var labels: ({ "performance": "Performance", "balanced": "Balanced", "power-saver": "Saver" })
            readonly property var glyphs: ({ "performance": "󰓅", "balanced": "󰾅", "power-saver": "󰾆" })
            readonly property int count: Control.profiles.length
            readonly property int currentIndex: Control.profiles.indexOf(Control.profile)
            readonly property real segWidth: (width - 6) / count

            width: parent.width
            height: 32
            visible: Control.profile !== ""

            Rectangle {
                anchors.fill: parent
                radius: Theme.chipRadius + 2
                color: Theme.tint
            }

            Rectangle {
                visible: profiles.currentIndex >= 0
                x: 3 + profiles.segWidth * Math.max(0, profiles.currentIndex)
                y: 3
                width: profiles.segWidth
                height: parent.height - 6
                radius: Theme.chipRadius
                color: Theme.pressed
                border.width: 1
                border.color: Qt.alpha(Theme.accent, 0.35)

                Behavior on x {
                    NumberAnimation {
                        duration: Theme.durNormal
                        easing.type: Easing.OutCubic
                    }
                }
            }

            Row {
                x: 3
                y: 3

                Repeater {
                    model: Control.profiles

                    delegate: Item {
                        id: segment

                        required property var modelData
                        readonly property bool current: Control.profile === modelData

                        width: profiles.segWidth
                        height: profiles.height - 6

                        Row {
                            anchors.centerIn: parent
                            spacing: 5

                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text: profiles.glyphs[segment.modelData] ?? ""
                                color: segment.current ? Theme.accent : segArea.containsMouse ? Theme.fg : Theme.fgDim
                                font.family: Theme.iconFamily
                                renderType: Text.QtRendering
                                font.pixelSize: Theme.fontSizeSmall + 1
                            }

                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text: profiles.labels[segment.modelData] ?? segment.modelData
                                color: segment.current ? Theme.fg : segArea.containsMouse ? Theme.fg : Theme.fgDim
                                font.family: Theme.fontFamily
                                renderType: Text.QtRendering
                                font.pixelSize: Theme.fontSizeSmall - 1
                                font.weight: segment.current ? Font.DemiBold : Font.Normal
                            }
                        }

                        MouseArea {
                            id: segArea

                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: Control.act(["profile", segment.modelData])
                        }
                    }
                }
            }
        }

        SectionLabel {
            text: "Appearance"
        }

        ThemePicker {
            width: parent.width
        }

        // Scales every Theme duration to zero: no pour, no morphs, no slides.
        Item {
            width: parent.width
            height: 24

            Text {
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                text: "Reduce motion"
                color: Theme.fgDim
                font.family: Theme.fontFamily
                renderType: Text.QtRendering
                font.pixelSize: Theme.fontSizeSmall - 1
            }

            ToggleSwitch {
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                checked: Settings.reduceMotion
                onToggled: Settings.reduceMotion = !Settings.reduceMotion
            }
        }
    }

    // ---- Network -------------------------------------------------------------
    View {
        id: networkView
        name: "network"

        DetailHeader {
            title: "Network"
        }

        // ---- Cable
        GroupHeader {
            visible: root.hasEth
            title: "Ethernet"

            ToggleSwitch {
                anchors.verticalCenter: parent.verticalCenter
                checked: Control.ethConnected
                // Nothing to connect to without a cable.
                enabled: Control.ethConnected || Control.ethCarrier
                onToggled: Control.toggleEth()
            }
        }

        DeviceRow {
            width: parent.width
            visible: root.hasEth
            interactive: false
            icon: Control.ethConnected ? "󰈁" : Control.ethCarrier ? "󰈀" : "󰈂"
            label: Control.ethModel !== "" ? Control.ethModel : Control.ethDevice
            selected: Control.ethConnected
            badge: Control.ethConnected
                ? [Control.ethSpeedText, Control.ethIp].filter(x => x).join(" · ") || "Connected"
                : Control.ethCarrier ? "Plugged in" : "No cable"
        }

        Divider {
            width: parent.width
            visible: root.hasEth && root.hasWifi
        }

        // ---- Wi-Fi
        GroupHeader {
            visible: root.hasWifi
            title: "Wi-Fi"

            IconButton {
                visible: root.hasWifi && Control.wifiRadio
                anchors.verticalCenter: parent.verticalCenter
                size: 22
                glyph: "󰑐"
                idleColor: Control.scanning ? Theme.accent : Theme.fgDim
                rotation: Control.scanning ? 360 : 0
                onActivated: Control.scanWifi(true)

                Behavior on rotation {
                    NumberAnimation {
                        duration: 900
                        easing.type: Easing.InOutCubic
                    }
                }
            }

            ToggleSwitch {
                anchors.verticalCenter: parent.verticalCenter
                checked: Control.wifiRadio
                onToggled: Control.toggleWifi()
            }
        }

        Flickable {
            width: parent.width
            // About six rows, then scroll.
            height: Math.min(wifiList.implicitHeight, 6 * 28)
            contentHeight: wifiList.implicitHeight
            clip: true
            interactive: contentHeight > height
            boundsBehavior: Flickable.StopAtBounds
            visible: root.hasWifi && Control.wifiRadio && root.wifiRows.length > 0

            Column {
                id: wifiList

                width: parent.width
                spacing: 2

                Repeater {
                    model: root.wifiRows

                    delegate: DeviceRow {
                        id: netRow

                        required property var modelData

                        readonly property bool connecting: Control.wifiConnectingSsid === modelData.ssid
                        // Forget is two-step: the first click arms it for a
                        // few seconds and says so in the badge.
                        property bool forgetArmed: false

                        width: wifiList.width
                        label: modelData.ssid
                        selected: modelData.active === true
                        busy: connecting
                        actionsPinned: connecting || forgetArmed
                        badge: forgetArmed ? "Click again to forget"
                            : modelData.active ? "Connected" : (modelData.saved ? "Saved" : "")
                        rightIcon: modelData.security && !showActions ? "󰌾" : ""
                        icon: {
                            const sig = modelData.signal || 0;
                            if (sig >= 75) return "󰤨";
                            if (sig >= 50) return "󰤥";
                            if (sig >= 25) return "󰤢";
                            return "󰤟";
                        }

                        // The connected row does nothing on click: leaving a
                        // network is the explicit Disconnect button now.
                        onActivated: {
                            // Another network mid-connect is fine: Control
                            // cancels that attempt and starts this one.
                            if (modelData.active || netRow.connecting) return;
                            if (modelData.saved || !modelData.security) {
                                Control.closeWifiPrompt();
                                Control.connectWifi(modelData.ssid, "");
                            } else if (modelData.security.indexOf("802.1X") !== -1) {
                                Control.closeWifiPrompt();
                                Control.wifiError = `${modelData.ssid} uses Enterprise (802.1X) — set it up in Network settings`;
                            } else {
                                Control.openWifiPrompt(modelData.ssid);
                            }
                        }

                        Timer {
                            id: disarm
                            interval: 3000
                            onTriggered: netRow.forgetArmed = false
                        }

                        IconButton {
                            visible: netRow.connecting
                            size: 22
                            glyph: "󰅖"
                            accent: Theme.urgent
                            onActivated: Control.cancelWifiConnect()
                        }

                        IconButton {
                            visible: netRow.modelData.active && !netRow.connecting
                            size: 22
                            glyph: "󰖪"
                            onActivated: Control.disconnectWifi()
                        }

                        IconButton {
                            visible: netRow.modelData.saved && !netRow.connecting
                            size: 22
                            glyph: "󰆴"
                            accent: Theme.urgent
                            idleColor: netRow.forgetArmed ? Theme.urgent : Theme.fgDim
                            onActivated: {
                                if (!netRow.forgetArmed) {
                                    netRow.forgetArmed = true;
                                    disarm.restart();
                                    return;
                                }
                                netRow.forgetArmed = false;
                                disarm.stop();
                                Control.forgetWifi(netRow.modelData.ssid);
                            }
                        }
                    }
                }
            }
        }

        WifiPasswordPrompt {
            width: parent.width
            visible: root.hasWifi && Control.wifiRadio && Control.wifiPromptOpen
        }

        Hint {
            visible: root.hasWifi && Control.wifiError !== ""
            text: Control.wifiError
            color: Theme.urgent
        }

        Hint {
            visible: root.hasWifi && (!Control.wifiRadio || root.wifiRows.length === 0)
            text: !Control.wifiRadio ? "Wi-Fi is off" : Control.scanning ? "Scanning…" : "No networks found"
        }

        PillButton {
            width: parent.width
            glyph: "󰒓"
            text: "Network settings…"
            onActivated: Control.openEditor()
        }
    }

    // ---- Bluetooth -----------------------------------------------------------
    View {
        id: btView
        name: "bluetooth"

        DetailHeader {
            title: "Bluetooth"

            ToggleSwitch {
                anchors.verticalCenter: parent.verticalCenter
                checked: Control.btPowered
                onToggled: Control.toggleBt()
            }
        }

        Column {
            width: parent.width
            spacing: 2
            visible: Control.btPowered && Control.btDevices.length > 0

            Repeater {
                model: Control.btDevices

                delegate: DeviceRow {
                    required property var modelData

                    width: parent.width
                    icon: "󰂯"
                    label: modelData.name
                    selected: modelData.connected === true
                    badge: modelData.connected ? "Connected" : ""
                    onActivated: Control.toggleBtDevice(modelData)
                }
            }
        }

        Hint {
            visible: !Control.btPowered || Control.btDevices.length === 0
            text: Control.btPowered ? "No paired devices" : "Bluetooth is off"
        }
    }
}
