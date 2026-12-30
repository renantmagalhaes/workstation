import QtQuick
import "../Config"

// One row in a device/network list: status mark, label, badge, and optional
// action buttons (children) that appear on hover -- or always, while
// `actionsPinned` is set.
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
    property bool actionsPinned: false

    // Passive, so it stays true while the pointer is over an action button
    // (whose own MouseArea takes the hover from the row's).
    readonly property bool hovered: hoverWatch.hovered
    readonly property bool showActions: actionRow.children.length > 0 && (hovered || actionsPinned)

    default property alias actions: actionRow.data

    signal activated

    implicitHeight: 26

    Rectangle {
        anchors.fill: parent
        radius: Theme.chipRadius
        color: root.selected ? Theme.pressed : root.hovered && root.interactive ? Theme.hover : "transparent"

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

    HoverHandler {
        id: hoverWatch
    }

    Row {
        id: rightMeta

        anchors.right: root.showActions ? actionRow.left : parent.right
        anchors.rightMargin: root.showActions ? 6 : 8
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

    // Above the row's MouseArea so the buttons take their own clicks.
    Row {
        id: actionRow

        anchors.right: parent.right
        anchors.rightMargin: 3
        anchors.verticalCenter: parent.verticalCenter
        spacing: 2
        visible: root.showActions
    }
}
