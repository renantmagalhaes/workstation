import QtQuick
import "../Config"

// Base for every chip in the island row: hover/pressed/active background, a
// small press squish, and click + wheel routing.
//
// Content is stacked *above* the chip-wide MouseArea, so a nested MouseArea
// (the volume chip's microphone target, say) gets first refusal on an event;
// plain content items don't take mouse events, so everything else falls
// through to the chip.
Item {
    id: root

    // "My popover is open."
    property bool active: false
    property int acceptedButtons: Qt.LeftButton
    // Off by default so scrolling over a chip that doesn't use the wheel
    // isn't swallowed.
    property bool wheelEnabled: false

    readonly property bool hovered: mouse.containsMouse
    readonly property bool pressed: mouse.pressed

    default property alias content: contentLayer.data

    // Left click.
    signal activated
    // Any accepted button, including left.
    signal clicked(int button)
    signal wheelMoved(var wheel)

    implicitHeight: Theme.islandHeight

    scale: mouse.pressed ? 0.92 : 1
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
        onWheel: wheel => {
            if (!root.wheelEnabled) {
                wheel.accepted = false;
                return;
            }
            root.wheelMoved(wheel);
        }
    }

    Item {
        id: contentLayer
        anchors.fill: parent
    }
}
