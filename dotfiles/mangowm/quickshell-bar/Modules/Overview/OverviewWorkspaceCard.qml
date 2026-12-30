pragma ComponentBehavior: Bound

import QtQuick
import "../../Config"
import "OverviewLayout.js" as Layout

// One workspace preview in the top strip: miniature window blocks, label,
// and drop-target highlight while a window is dragged over it.
Item {
    id: wsCard

    required property int wsId
    required property bool isActive
    required property bool isDropTarget
    required property real cardW
    required property real cardH
    // Clients on this workspace + monitor, and the geometry to scale them by.
    required property var clients
    required property real monW
    required property real monOffX
    required property real monOffY
    required property bool mapped
    required property int stamp

    signal clicked()

    width: cardW
    height: cardH + 26
    z: isDropTarget ? 10 : 1

    Rectangle {
        width: wsCard.cardW
        height: wsCard.cardH
        radius: 8
        color: wsCard.isDropTarget ? Qt.rgba(0.12, 0.22, 0.35, 0.98) : wsCard.isActive ? Qt.rgba(0.12, 0.16, 0.24, 0.95) : Qt.rgba(0.06, 0.07, 0.10, 0.85)
        border.width: wsCard.isDropTarget ? 3 : wsCard.isActive ? 2 : 1
        border.color: wsCard.isDropTarget ? "#00E5FF" : wsCard.isActive ? "#78FFB4" : Qt.rgba(1, 1, 1, 0.15)
        clip: true
        scale: wsCard.isDropTarget ? 1.10 : 1.0

        Behavior on scale {
            NumberAnimation { duration: Theme.durNormal; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.curveSpring }
        }
        Behavior on color {
            ColorAnimation { duration: Theme.durSnappy }
        }

        // Miniature window blocks
        Repeater {
            model: wsCard.clients

            Rectangle {
                id: miniTile
                required property var modelData
                readonly property real scaleFactor: wsCard.cardW / wsCard.monW

                x: Math.max(2, (modelData.x - wsCard.monOffX) * scaleFactor)
                y: Math.max(2, (modelData.y - wsCard.monOffY) * scaleFactor)
                width: Math.min(parent.width - 4, modelData.width * scaleFactor)
                height: Math.min(parent.height - 4, modelData.height * scaleFactor)
                radius: 3
                color: Qt.rgba(0.18, 0.22, 0.32, 0.85)
                border.color: Qt.rgba(1, 1, 1, 0.25)
                border.width: 1
                clip: true

                Image {
                    anchors.fill: parent
                    source: wsCard.mapped ? Layout.shotPath(miniTile.modelData.id, wsCard.stamp) : ""
                    sourceSize.width: 160
                    sourceSize.height: 100
                    cache: false
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                    opacity: 0.85
                }
            }
        }

        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: wsCard.clicked()
        }
    }

    Text {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        text: "Workspace " + wsCard.wsId
        font.family: "Inter, sans-serif"
        font.pixelSize: 12
        font.bold: wsCard.isActive
        color: wsCard.isActive ? "#78FFB4" : Qt.rgba(1, 1, 1, 0.7)
    }
}
