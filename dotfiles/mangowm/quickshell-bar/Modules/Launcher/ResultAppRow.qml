import QtQuick
import QtQuick.Layouts
import Quickshell
import "../../Config"

// Desktop application row.
RowLayout {
    id: rowRoot

    required property var entry
    required property bool selected

    anchors.fill: parent
    anchors.leftMargin: 14
    anchors.rightMargin: 14
    spacing: 12

    Item {
        Layout.preferredWidth: 34
        Layout.preferredHeight: 34

        Image {
            id: appIconImg
            anchors.fill: parent
            source: Quickshell.iconPath(rowRoot.entry.icon, true)
            sourceSize: Qt.size(34, 34)
            fillMode: Image.PreserveAspectFit
            smooth: true
            visible: status === Image.Ready
        }

        Text {
            anchors.centerIn: parent
            visible: !appIconImg.visible
            text: "󰀻"
            font.family: Theme.iconFamily
            renderType: Text.QtRendering
            font.pixelSize: 20
            color: Theme.accent
        }
    }

    LauncherRowText {
        title: rowRoot.entry.name || ""
        titleColor: rowRoot.selected ? Theme.fg : Qt.rgba(1, 1, 1, 0.9)
        subtitle: rowRoot.entry.genericName || rowRoot.entry.comment || "Application"
    }

    LauncherTag {
        visible: rowRoot.entry.runInTerminal === true
        Layout.preferredHeight: 20
        radius: 5
        padding: 10
        pixelSize: 10
        text: "Terminal"
        color: Qt.rgba(255, 255, 255, 0.08)
    }

    LauncherTag {
        text: rowRoot.selected ? "↵ Launch" : "Launch"
        textColor: rowRoot.selected ? Theme.fg : Theme.fgDim
        bold: rowRoot.selected
        color: rowRoot.selected ? Qt.rgba(255, 255, 255, 0.18) : Qt.rgba(255, 255, 255, 0.06)
    }
}
