import QtQuick
import "../Config"

// A square glyph chip: the overview, notification, control and power buttons.
// Extra children (a badge, say) stack over the glyph.
ChipBase {
    id: root

    property string glyph: ""
    // Glyph colour at rest, and when hovered or active.
    property color idleColor: Theme.fgDim
    property color hotColor: Theme.fg

    readonly property Item glyphItem: label

    implicitWidth: Theme.islandHeight - 6

    Text {
        id: label

        anchors.centerIn: parent
        text: root.glyph
        color: root.active || root.hovered ? root.hotColor : root.idleColor
        font.family: Theme.iconFamily
        renderType: Text.QtRendering
        font.pixelSize: Theme.iconSize

        Behavior on color {
            ColorAnimation {
                duration: Theme.durSnappy
            }
        }
    }
}
