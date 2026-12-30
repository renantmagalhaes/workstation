import QtQuick
import "../../Config"
import "Format.js" as Format

// Thermometer glyph + temperature, tinted warn/urgent as it climbs.
Row {
    id: root

    property var celsius: null
    property int pixelSize: Theme.fontSizeSmall - 1
    property bool showIcon: true

    readonly property color tone: celsius === null || celsius === undefined ? Theme.fg
        : celsius >= 80 ? Theme.urgent
        : celsius >= 65 ? Theme.warn
        : Theme.fg

    spacing: 3

    Text {
        visible: root.showIcon
        text: "󰔏"
        color: root.tone
        font.family: Theme.iconFamily; renderType: Text.QtRendering
        font.pixelSize: 11
    }
    Text {
        text: Format.tempText(root.celsius)
        color: root.tone
        font.family: Theme.fontFamily; renderType: Text.QtRendering
        font.pixelSize: root.pixelSize
        font.weight: Font.Medium
    }
}
