import QtQuick
import "../Config"
import "../Services"
import "../Widgets"

// Left-click opens the notification centre, right-click toggles
// do-not-disturb, middle-click dismisses everything.
BarButton {
    id: root

    glyph: Notifs.icon
    idleColor: Notifs.dnd ? Theme.fgFaint : Theme.fg
    acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton

    onClicked: button => {
        if (button === Qt.RightButton) Notifs.toggleDnd();
        else if (button === Qt.MiddleButton) Notifs.dismissAll();
    }

    Rectangle {
        x: root.glyphItem.x + root.glyphItem.width - width / 2 + 1
        y: root.glyphItem.y - 2
        width: Math.max(12, badge.implicitWidth + 5)
        height: 12
        radius: 6
        color: Theme.urgent
        scale: Notifs.count > 0 ? 1 : 0
        visible: scale > 0

        Behavior on scale {
            NumberAnimation {
                duration: Theme.durSnappy
                easing.type: Easing.OutBack
            }
        }

        Text {
            id: badge

            anchors.centerIn: parent
            text: Notifs.count > 9 ? "9+" : Notifs.count
            color: Theme.foregroundFor(Theme.urgent)
            font.family: Theme.fontFamily
            renderType: Text.QtRendering
            font.pixelSize: 8
            font.weight: Font.Bold
        }
    }
}
