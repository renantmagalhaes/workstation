import QtQuick
import "../Config"

// A small text button. `primary` fills it with the accent.
Rectangle {
    id: root

    property string text: ""
    property string glyph: ""
    property bool primary: false
    property bool enabled: true

    signal activated

    implicitHeight: 26
    implicitWidth: content.implicitWidth + 20
    radius: Theme.chipRadius
    opacity: enabled ? 1 : 0.5
    color: primary
        ? (area.containsMouse && enabled ? Qt.lighter(Theme.accent, 1.12) : Theme.accent)
        : (area.containsMouse && enabled ? Theme.hover : Theme.tint)

    Behavior on color {
        ColorAnimation {
            duration: Theme.durSnappy
        }
    }

    Row {
        id: content

        anchors.centerIn: parent
        spacing: 6

        Text {
            anchors.verticalCenter: parent.verticalCenter
            visible: root.glyph !== ""
            text: root.glyph
            color: label.color
            font.family: Theme.iconFamily
            renderType: Text.QtRendering
            font.pixelSize: Theme.fontSizeSmall + 1
        }

        Text {
            id: label

            anchors.verticalCenter: parent.verticalCenter
            text: root.text
            color: root.primary ? Theme.onAccent : area.containsMouse ? Theme.fg : Theme.fgDim
            font.family: Theme.fontFamily
            renderType: Text.QtRendering
            font.pixelSize: Theme.fontSizeSmall - 1
            font.weight: root.primary ? Font.DemiBold : Font.Medium
        }
    }

    MouseArea {
        id: area

        anchors.fill: parent
        hoverEnabled: true
        enabled: root.enabled
        cursorShape: Qt.PointingHandCursor
        onClicked: root.activated()
    }
}
