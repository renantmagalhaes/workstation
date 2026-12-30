import QtQuick
import "../../Config"

// Segmented pills that pick the active tab. `tabs` is a list of
// { id, label, icon }; `current` is the active id and `selected` fires on a
// click so the owner stays the single source of truth.
Row {
    id: root

    property var tabs: []
    property string current: ""

    signal selected(string id)

    spacing: 6

    Repeater {
        model: root.tabs

        delegate: Rectangle {
            required property var modelData

            readonly property bool active: root.current === modelData.id

            width: tabText.implicitWidth + 24
            height: 26
            radius: 13
            color: active ? Theme.pressed : tabMouse.containsMouse ? Theme.hover : "transparent"
            border.width: 1
            border.color: active ? Theme.islandBorder : "transparent"

            Behavior on color {
                ColorAnimation { duration: Theme.durSnappy }
            }

            Row {
                id: tabText

                anchors.centerIn: parent
                spacing: 6

                Text {
                    text: modelData.icon
                    color: active ? Theme.accent : Theme.fgDim
                    font.family: Theme.iconFamily; renderType: Text.QtRendering
                    font.pixelSize: Theme.fontSizeSmall
                }

                Text {
                    text: modelData.label
                    color: active ? Theme.fg : Theme.fgDim
                    font.family: Theme.fontFamily; renderType: Text.QtRendering
                    font.pixelSize: Theme.fontSizeSmall
                    font.weight: active ? Font.DemiBold : Font.Normal
                }
            }

            MouseArea {
                id: tabMouse

                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: root.selected(modelData.id)
            }
        }
    }
}
