import QtQuick
import QtQuick.Layouts
import "../../Config"

// Colour theme switcher row with a two-swatch preview.
RowLayout {
    id: rowRoot

    required property var entry
    required property bool selected

    anchors.fill: parent
    anchors.leftMargin: 14
    anchors.rightMargin: 14
    spacing: 12

    Row {
        Layout.preferredWidth: 36
        Layout.preferredHeight: 20
        Layout.alignment: Qt.AlignVCenter
        spacing: -6

        Rectangle {
            width: 18; height: 18; radius: 9
            color: rowRoot.entry.bg
            border.width: 1; border.color: "#FFFFFF"
        }
        Rectangle {
            width: 18; height: 18; radius: 9
            color: rowRoot.entry.accent
            border.width: 1; border.color: "#FFFFFF"
        }
    }

    LauncherRowText {
        title: rowRoot.entry.name
        titleWeight: Font.Bold
        subtitle: rowRoot.entry.note || "Color Theme"
    }

    LauncherTag {
        visible: Settings.theme === rowRoot.entry.id
        Layout.preferredHeight: 22
        padding: 12
        pixelSize: 10
        bold: true
        text: "Active"
        textColor: "#34D399"
        color: Qt.rgba(0.204, 0.827, 0.600, 0.2)
    }
}
