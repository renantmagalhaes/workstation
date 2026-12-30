import QtQuick
import "../Config"

// One selectable audio device.
Item {
    id: root

    property string label: ""
    property bool selected: false
    property string icon: ""
    property string badge: ""
    property string rightIcon: ""
    property bool busy: false
    // false: a status line, not a button.
    property bool interactive: true

    signal activated

    implicitHeight: 26

    Rectangle {
        anchors.fill: parent
        radius: Theme.chipRadius
        color: root.selected ? Theme.pressed : area.containsMouse && root.interactive ? Theme.hover : "transparent"

        Behavior on color {
            ColorAnimation {
                duration: Theme.durSnappy
            }
        }
    }

    Text {
        id: mark

        anchors.left: parent.left
        anchors.leftMargin: 8
        anchors.verticalCenter: parent.verticalCenter
        text: root.selected ? "󰄬" : (root.icon !== "" ? root.icon : "󰧞")
        color: root.selected ? Theme.good : (root.icon !== "" ? Theme.fgDim : Theme.fgFaint)
        font.family: Theme.iconFamily; renderType: Text.QtRendering
        font.pixelSize: root.icon !== "" ? Theme.iconSize : Theme.fontSizeSmall
    }

    Text {
        anchors.left: mark.right
        anchors.leftMargin: 8
        anchors.right: rightMeta.left
        anchors.rightMargin: rightMeta.width > 0 ? 8 : 0
        anchors.verticalCenter: parent.verticalCenter
        elide: Text.ElideRight
        text: root.label
        color: root.selected ? Theme.fg : Theme.fgDim
        font.family: Theme.fontFamily; renderType: Text.QtRendering
        font.pixelSize: Theme.fontSizeSmall
        font.weight: root.selected ? Font.DemiBold : Font.Normal
    }

    Row {
        id: rightMeta

        anchors.right: parent.right
        anchors.rightMargin: 8
        anchors.verticalCenter: parent.verticalCenter
        spacing: 6

        Text {
            anchors.verticalCenter: parent.verticalCenter
            visible: root.busy || root.badge !== ""
            text: root.busy ? "Connecting…" : root.badge
            color: root.busy ? Theme.accent : (root.selected ? Theme.good : Theme.fgFaint)
            font.family: Theme.fontFamily; renderType: Text.QtRendering
            font.pixelSize: Theme.fontSizeSmall - 2
            font.weight: root.busy || root.selected ? Font.Medium : Font.Normal
        }

        Text {
            anchors.verticalCenter: parent.verticalCenter
            visible: root.rightIcon !== ""
            text: root.rightIcon
            color: Theme.fgFaint
            font.family: Theme.iconFamily; renderType: Text.QtRendering
            font.pixelSize: Theme.fontSizeSmall
        }
    }

    MouseArea {
        id: area

        anchors.fill: parent
        enabled: root.interactive
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.activated()
    }
}
