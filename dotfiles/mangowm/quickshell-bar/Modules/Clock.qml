import QtQuick
import Quickshell
import "../Config"
import "../Widgets"

ChipBase {
    id: root


    implicitWidth: row.implicitWidth + Theme.capsulePadH * 2
    implicitHeight: Theme.islandHeight

    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }


    Row {
        id: row

        anchors.centerIn: parent
        spacing: 7

        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: Qt.formatDateTime(clock.date, "HH:mm")
            color: Theme.fg
            font.family: Theme.fontFamily; renderType: Text.QtRendering
            font.pixelSize: Theme.fontSize
            font.weight: Font.DemiBold
        }

        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: Qt.formatDateTime(clock.date, "ddd d MMM")
            color: Theme.fgDim
            font.family: Theme.fontFamily; renderType: Text.QtRendering
            font.pixelSize: Theme.fontSizeSmall
            font.weight: Font.Medium
        }
    }

}
