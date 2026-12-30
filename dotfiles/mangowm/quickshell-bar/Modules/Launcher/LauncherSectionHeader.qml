import QtQuick
import "../../Config"

// "APPLICATIONS  (12)" style section header in the result list.
Item {
    id: header

    required property string title
    required property int count

    Row {
        anchors.left: parent.left
        anchors.leftMargin: 20
        anchors.verticalCenter: parent.verticalCenter
        spacing: 8

        Text {
            text: header.title
            color: {
                if (header.title.indexOf("WINDOWS") !== -1) return "#A78BFA";
                if (header.title.indexOf("SYSTEM") !== -1) return "#EF4444";
                if (header.title.indexOf("SHORTCUTS") !== -1) return "#FBBF24";
                return Theme.accent;
            }
            font.family: Theme.fontFamily
            font.pixelSize: 11
            font.bold: true
            font.letterSpacing: 1.2
            anchors.verticalCenter: parent.verticalCenter
        }

        Rectangle {
            height: 16
            width: countText.implicitWidth + 10
            radius: 8
            color: Qt.rgba(255, 255, 255, 0.08)
            anchors.verticalCenter: parent.verticalCenter

            Text {
                id: countText
                anchors.centerIn: parent
                text: String(header.count)
                color: Theme.fgDim
                font.family: Theme.fontFamily
                font.pixelSize: 10
                font.bold: true
            }
        }
    }
}
