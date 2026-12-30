import QtQuick
import QtQuick.Layouts
import "../../Config"

// Small rounded label (e.g. "↵ Launch", "Terminal", "Active") at the end of a row.
Rectangle {
    id: tag

    property string text: ""
    property color textColor: Theme.fgDim
    property int pixelSize: 11
    property bool bold: false
    property int padding: 14

    Layout.preferredHeight: 24
    Layout.preferredWidth: label.implicitWidth + padding
    radius: 6

    Text {
        id: label
        anchors.centerIn: parent
        text: tag.text
        color: tag.textColor
        font.family: Theme.fontFamily
        font.pixelSize: tag.pixelSize
        font.bold: tag.bold
    }
}
