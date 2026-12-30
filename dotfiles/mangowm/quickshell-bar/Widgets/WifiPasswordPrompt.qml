import QtQuick
import "../Config"
import "../Services"

// Inline passphrase entry for a secured Wi-Fi network. Driven entirely by
// Control: it shows while Control.wifiPromptSsid is set and submits through
// Control.connectWifi(). The bar window grabs keyboard focus while it is open.
Rectangle {
    id: root

    property bool reveal: false

    implicitHeight: col.implicitHeight + 20
    radius: Theme.chipRadius + 2
    color: Theme.tint
    border.width: 1
    border.color: Qt.alpha(Theme.accent, 0.45)

    // Busy only while *this* network is connecting; another attempt in
    // flight is cancelled when this one is submitted.
    readonly property bool busy: Control.wifiConnectingSsid !== "" && Control.wifiConnectingSsid === Control.wifiPromptSsid
    readonly property bool canSubmit: input.text.length > 0 && !busy

    function submit() {
        if (canSubmit) Control.connectWifi(Control.wifiPromptSsid, input.text);
    }

    function reset() {
        reveal = false;
        input.text = "";
        Qt.callLater(() => input.forceActiveFocus());
    }

    Component.onCompleted: if (Control.wifiPromptOpen) reset()

    Connections {
        target: Control
        function onWifiPromptSsidChanged() {
            if (Control.wifiPromptOpen) root.reset();
        }
    }

    Column {
        id: col

        anchors {
            left: parent.left
            right: parent.right
            top: parent.top
            margins: 10
        }
        spacing: 8

        Text {
            width: parent.width
            text: `󰌾  ${Control.wifiPromptSsid}`
            color: Theme.fg
            font.family: Theme.fontFamily
            renderType: Text.QtRendering
            font.pixelSize: Theme.fontSizeSmall
            font.weight: Font.DemiBold
            elide: Text.ElideRight
        }

        Rectangle {
            width: parent.width
            height: 30
            radius: Theme.chipRadius
            color: Theme.pressed
            border.width: 1
            border.color: input.activeFocus ? Theme.accent : Theme.islandBorder

            Behavior on border.color {
                ColorAnimation {
                    duration: Theme.durSnappy
                }
            }

            TextInput {
                id: input

                anchors {
                    left: parent.left
                    right: eye.left
                    leftMargin: 10
                    rightMargin: 6
                    verticalCenter: parent.verticalCenter
                }
                color: Theme.fg
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSizeSmall
                echoMode: root.reveal ? TextInput.Normal : TextInput.Password
                selectionColor: Theme.accent
                selectedTextColor: Theme.onAccent
                clip: true
                enabled: !root.busy

                Text {
                    anchors.fill: parent
                    verticalAlignment: Text.AlignVCenter
                    visible: input.text.length === 0
                    text: "Password"
                    color: Theme.fgFaint
                    font: input.font
                    renderType: Text.QtRendering
                }

                Keys.onPressed: event => {
                    if (event.key === Qt.Key_Escape) {
                        Control.closeWifiPrompt();
                        event.accepted = true;
                    } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                        root.submit();
                        event.accepted = true;
                    }
                }
            }

            IconButton {
                id: eye

                anchors.right: parent.right
                anchors.rightMargin: 4
                anchors.verticalCenter: parent.verticalCenter
                size: 22
                glyph: root.reveal ? "󰈉" : "󰈈"
                onActivated: {
                    root.reveal = !root.reveal;
                    input.forceActiveFocus();
                }
            }
        }

        Row {
            anchors.right: parent.right
            spacing: 6

            // While connecting this aborts the attempt; otherwise it just
            // closes the prompt.
            PillButton {
                text: root.busy ? "Stop" : "Cancel"
                onActivated: root.busy ? Control.cancelWifiConnect() : Control.closeWifiPrompt()
            }

            PillButton {
                text: Control.wifiConnectingSsid === Control.wifiPromptSsid ? "Connecting…" : "Connect"
                primary: true
                enabled: root.canSubmit
                onActivated: root.submit()
            }
        }
    }
}
