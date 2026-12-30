import QtQuick
import QtQuick.Layouts
import "../../Config"

// Rounded, tinted square holding a glyph (leading icon of a result row).
Rectangle {
    id: badge

    property int size: 36
    property string glyph: ""
    property color glyphColor: Theme.fg
    property int glyphSize: 18

    Layout.preferredWidth: size
    Layout.preferredHeight: size
    radius: 8

    Text {
        anchors.centerIn: parent
        text: badge.glyph
        font.family: Theme.iconFamily
        renderType: Text.QtRendering
        font.pixelSize: badge.glyphSize
        color: badge.glyphColor
    }
}
