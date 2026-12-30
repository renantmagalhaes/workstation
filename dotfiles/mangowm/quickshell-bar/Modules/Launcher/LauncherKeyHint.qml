import QtQuick
import "../../Config"

// Keycap + label, used in the launcher footer.
Row {
    id: hint

    required property string keys
    required property string label
    property int capWidth: 18
    property int capPixelSize: 9

    spacing: 5

    Rectangle {
        width: hint.capWidth
        height: 16
        radius: 3
        color: Qt.rgba(255, 255, 255, 0.1)
        anchors.verticalCenter: parent.verticalCenter

        Text {
            anchors.centerIn: parent
            text: hint.keys
            font.pixelSize: hint.capPixelSize
            color: Theme.fgDim
        }
    }

    Text {
        text: hint.label
        color: Theme.fgDim
        font.pixelSize: 11
        font.family: Theme.fontFamily
        anchors.verticalCenter: parent.verticalCenter
    }
}
