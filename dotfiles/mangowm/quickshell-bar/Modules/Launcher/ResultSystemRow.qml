import QtQuick
import QtQuick.Layouts
import "../../Config"

// System / power action row (lock, reboot, ...).
RowLayout {
    id: rowRoot

    required property var entry
    required property bool selected

    readonly property color tint: entry.color || "#EF4444"

    anchors.fill: parent
    anchors.leftMargin: 14
    anchors.rightMargin: 14
    spacing: 12

    LauncherIconBadge {
        size: 36
        radius: 10
        color: Qt.alpha(rowRoot.tint, 0.15)
        border.width: 1
        border.color: Qt.alpha(rowRoot.tint, 0.35)
        glyph: rowRoot.entry.icon
        glyphColor: rowRoot.tint
    }

    LauncherRowText {
        title: rowRoot.entry.title
        titleColor: rowRoot.entry.color || Theme.fg
        titleWeight: Font.Bold
        subtitle: rowRoot.entry.subtitle
    }

    LauncherTag {
        text: rowRoot.entry.confirm ? "↵ Confirm..." : "↵ Execute"
        textColor: Theme.fg
        bold: true
        color: Qt.rgba(255, 255, 255, 0.1)
    }
}
