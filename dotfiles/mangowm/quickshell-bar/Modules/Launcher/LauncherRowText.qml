import QtQuick
import QtQuick.Layouts
import "../../Config"

// Title + dim subtitle column used by every launcher result row.
ColumnLayout {
    id: textCol

    property string title: ""
    property string subtitle: ""
    property color titleColor: Theme.fg
    property int titleSize: 14
    property int titleWeight: Font.DemiBold
    property string titleFamily: Theme.fontFamily
    property int subtitleSize: 11

    Layout.fillWidth: true
    spacing: 2

    Text {
        text: textCol.title
        color: textCol.titleColor
        font.family: textCol.titleFamily
        font.pixelSize: textCol.titleSize
        font.weight: textCol.titleWeight
        Layout.fillWidth: true
        elide: Text.ElideRight
    }

    Text {
        text: textCol.subtitle
        color: Theme.fgDim
        font.family: Theme.fontFamily
        font.pixelSize: textCol.subtitleSize
        Layout.fillWidth: true
        elide: Text.ElideRight
    }
}
