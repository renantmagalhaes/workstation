import QtQuick
import "../Config"

// A compact on/off switch. Emits toggled(); the owner flips the real state, so
// the knob always reflects what the system reports rather than the click.
Item {
    id: root

    property bool checked: false
    property bool enabled: true

    signal toggled

    implicitWidth: 34
    implicitHeight: 20
    opacity: enabled ? 1 : 0.4

    Rectangle {
        anchors.fill: parent
        radius: height / 2
        color: root.checked ? Theme.accent : Qt.alpha(Theme.fg, area.containsMouse ? 0.22 : 0.16)

        Behavior on color {
            ColorAnimation {
                duration: Theme.durSnappy
            }
        }

        Rectangle {
            width: parent.height - 6
            height: width
            radius: width / 2
            anchors.verticalCenter: parent.verticalCenter
            x: root.checked ? parent.width - width - 3 : 3
            color: root.checked ? Theme.onAccent : Theme.fg

            Behavior on x {
                NumberAnimation {
                    duration: Theme.durNormal
                    easing.type: Easing.OutCubic
                }
            }
            Behavior on color {
                ColorAnimation {
                    duration: Theme.durSnappy
                }
            }
        }
    }

    MouseArea {
        id: area

        anchors.fill: parent
        anchors.margins: -4
        hoverEnabled: true
        enabled: root.enabled
        cursorShape: Qt.PointingHandCursor
        onClicked: root.toggled()
    }
}
