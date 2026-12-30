import QtQuick
import QtQuick.Layouts
import "../../Config"

// File / directory search result.
RowLayout {
    id: rowRoot

    required property var entry
    required property bool selected

    anchors.fill: parent
    anchors.leftMargin: 14
    anchors.rightMargin: 14
    spacing: 12

    LauncherIconBadge {
        size: 34
        color: Qt.rgba(0.984, 0.749, 0.141, 0.12)
        glyph: rowRoot.entry.isDir ? "󰉋" : "󰈙"
        glyphColor: "#FBBF24"
    }

    LauncherRowText {
        title: rowRoot.entry.name
        titleColor: rowRoot.selected ? Theme.fg : Qt.rgba(1, 1, 1, 0.9)
        titleSize: 13
        subtitle: rowRoot.entry.parent
    }

    Text {
        text: rowRoot.selected ? "↵ Open" : ""
        color: Theme.fgDim
        font.family: Theme.fontFamily
        font.pixelSize: 11
    }
}
