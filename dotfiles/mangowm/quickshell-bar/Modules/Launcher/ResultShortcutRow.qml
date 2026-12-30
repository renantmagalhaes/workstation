import QtQuick
import QtQuick.Layouts
import "../../Config"

// MangoWM keybinding reference row.
RowLayout {
    id: rowRoot

    required property var entry
    required property bool selected

    anchors.fill: parent
    anchors.leftMargin: 14
    anchors.rightMargin: 14
    spacing: 12

    Rectangle {
        Layout.preferredHeight: 28
        Layout.preferredWidth: keyBadgeText.implicitWidth + 16
        radius: 6
        color: Qt.rgba(0.984, 0.749, 0.141, 0.15)
        border.width: 1
        border.color: Qt.rgba(0.984, 0.749, 0.141, 0.3)

        Text {
            id: keyBadgeText
            anchors.centerIn: parent
            text: rowRoot.entry.key
            font.family: "monospace"
            font.bold: true
            font.pixelSize: 11
            color: "#FBBF24"
        }
    }

    LauncherRowText {
        title: rowRoot.entry.title
        titleColor: rowRoot.selected ? Theme.fg : Qt.rgba(1, 1, 1, 0.9)
        titleSize: 13
        subtitle: rowRoot.entry.desc
    }

    LauncherTag {
        Layout.preferredHeight: 20
        radius: 5
        padding: 10
        pixelSize: 10
        text: rowRoot.entry.category
        color: Qt.rgba(255, 255, 255, 0.08)
    }
}
