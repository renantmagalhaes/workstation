import QtQuick
import "../../Config"
import "../../Widgets"

// CPU / GPU summary: usage ring, name, model and temperature.
Card {
    id: root

    property string title: ""
    property string subtitle: ""
    property real usage: 0
    property var temp: null
    property color tone: Theme.accent

    height: 82

    Row {
        anchors.fill: parent
        anchors.margins: 8
        spacing: 10

        CircularProgress {
            anchors.verticalCenter: parent.verticalCenter
            value: root.usage
            fgColor: root.usage > 0.85 ? Theme.urgent : root.tone
            strokeWidth: 4
            implicitWidth: 44
            implicitHeight: 44

            Text {
                anchors.centerIn: parent
                text: Math.round(root.usage * 100) + "%"
                color: Theme.fg
                font.family: Theme.fontFamily; renderType: Text.QtRendering
                font.pixelSize: 10
                font.weight: Font.Bold
            }
        }

        Column {
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width - 44 - 10
            spacing: 2

            Text {
                text: root.title
                color: root.tone
                font.family: Theme.fontFamily; renderType: Text.QtRendering
                font.pixelSize: Theme.fontSizeSmall
                font.weight: Font.Bold
            }

            Text {
                width: parent.width
                text: root.subtitle
                color: Theme.fgDim
                font.family: Theme.fontFamily; renderType: Text.QtRendering
                font.pixelSize: Theme.fontSizeSmall - 2
                elide: Text.ElideRight
            }

            TempReadout {
                celsius: root.temp
            }
        }
    }
}
