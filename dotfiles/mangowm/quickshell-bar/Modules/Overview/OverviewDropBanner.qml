import QtQuick
import QtQuick.Layouts
import "../../Config"

// Centre banner shown while a window from another monitor is dragged over
// this screen (outside the workspace strip).
Rectangle {
    id: banner

    required property string monName
    required property int activeTag

    width: 540
    height: 110
    radius: 16
    color: Qt.rgba(0.04, 0.14, 0.20, 0.92)
    border.width: 2
    border.color: "#00E5FF"

    ColumnLayout {
        anchors.centerIn: parent
        spacing: 6

        Text {
            Layout.alignment: Qt.AlignHCenter
            text: "󰍹 Move to " + banner.monName
            font.family: Theme.iconFamily
            font.pixelSize: 20
            font.bold: true
            color: "#00E5FF"
        }

        Text {
            Layout.alignment: Qt.AlignHCenter
            text: "Release to place on Workspace " + banner.activeTag + " of this monitor"
            font.family: "Inter, sans-serif"
            font.pixelSize: 13
            color: "#FFFFFF"
        }

        Text {
            Layout.alignment: Qt.AlignHCenter
            text: "Or drag up to a preview card above for a specific workspace"
            font.family: "Inter, sans-serif"
            font.pixelSize: 11
            color: Qt.rgba(1, 1, 1, 0.6)
        }
    }
}
