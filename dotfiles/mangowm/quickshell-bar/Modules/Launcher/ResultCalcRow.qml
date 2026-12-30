import QtQuick
import QtQuick.Layouts
import "../../Config"

// "= result" row for calculator queries.
RowLayout {
    id: rowRoot

    required property var entry
    required property bool selected

    anchors.fill: parent
    anchors.leftMargin: 14
    anchors.rightMargin: 14
    spacing: 14

    LauncherIconBadge {
        size: 38
        radius: 10
        color: Qt.rgba(0, 0.898, 1, 0.15)
        border.width: 1
        border.color: Qt.rgba(0, 0.898, 1, 0.3)
        glyph: "󰃬"
        glyphSize: 20
        glyphColor: "#00E5FF"
    }

    LauncherRowText {
        title: "= " + rowRoot.entry.result
        titleColor: "#00E5FF"
        titleSize: 18
        titleWeight: Font.Bold
        subtitle: rowRoot.entry.expression
        subtitleSize: 12
    }

    LauncherTag {
        text: "↵ Enter to Copy"
        textColor: "#00E5FF"
        bold: true
        color: Qt.rgba(0, 0.898, 1, 0.2)
    }
}
