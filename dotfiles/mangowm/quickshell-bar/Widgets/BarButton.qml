import QtQuick
import "../Config"

// A square glyph chip for the island row: hover and pressed backgrounds, an
// `active` state for "my popover is open", and a slot for extras like a badge.
// Shared by the overview, notification, control and power buttons, which used
// to each carry their own copy of this.
Item {
    id: root

    property string glyph: ""
    property bool active: false
    // Glyph colour at rest, and when hovered or active.
    property color idleColor: Theme.fgDim
    property color hotColor: Theme.fg
    property int acceptedButtons: Qt.LeftButton

    readonly property bool hovered: mouse.containsMouse
    readonly property Item glyphItem: label

    default property alias extras: overlay.data

    signal activated
    signal clicked(int button)

    implicitWidth: Theme.islandHeight - 6
    implicitHeight: Theme.islandHeight

    // A quick squish under the pointer, springing back on release.
    scale: mouse.pressed ? 0.88 : 1
    Behavior on scale {
        NumberAnimation {
            duration: Theme.durSnappy
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Theme.curveSpring
        }
    }

    Rectangle {
        anchors.fill: parent
        anchors.topMargin: 3
        anchors.bottomMargin: 3
        radius: Theme.chipRadius
        color: root.active || mouse.pressed ? Theme.pressed : mouse.containsMouse ? Theme.hover : "transparent"

        Behavior on color {
            ColorAnimation {
                duration: Theme.durSnappy
            }
        }
    }

    Text {
        id: label

        anchors.centerIn: parent
        text: root.glyph
        color: root.active || mouse.containsMouse ? root.hotColor : root.idleColor
        font.family: Theme.iconFamily
        renderType: Text.QtRendering
        font.pixelSize: Theme.iconSize

        Behavior on color {
            ColorAnimation {
                duration: Theme.durSnappy
            }
        }
    }

    Item {
        id: overlay
        anchors.fill: parent
    }

    MouseArea {
        id: mouse

        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        acceptedButtons: root.acceptedButtons
        onClicked: event => {
            root.clicked(event.button);
            if (event.button === Qt.LeftButton) root.activated();
        }
    }
}
