import QtQuick
import "../Config"

// A quick-settings tile.
//
// The body toggles. Tiles with more to show get a visible chevron zone on the
// right that drills into their detail view -- the old tile hid that split
// behind an invisible "icon toggles, the rest expands" rule.
Item {
    id: root

    property string title: ""
    property string detail: ""
    property string glyph: ""
    property bool checked: false
    property bool available: true
    property bool expandable: false
    // false: the tile has nothing to switch, and the whole of it opens the
    // detail view instead.
    property bool toggleable: true

    signal toggled
    signal activated

    implicitHeight: 52
    opacity: available ? 1 : 0.4

    Rectangle {
        anchors.fill: parent
        radius: Theme.chipRadius + 4
        color: root.checked
            ? Qt.alpha(Theme.accent, body.containsMouse ? 0.26 : 0.18)
            : body.containsMouse ? Theme.hover : Theme.tint
        border.width: 1
        border.color: root.checked ? Qt.alpha(Theme.accent, 0.35) : "transparent"

        Behavior on color {
            ColorAnimation {
                duration: Theme.durSnappy
            }
        }
    }

    Rectangle {
        id: iconBadge

        anchors.left: parent.left
        anchors.leftMargin: 8
        anchors.verticalCenter: parent.verticalCenter
        width: 34
        height: 34
        radius: 17
        color: root.checked ? Theme.accent : Theme.hover

        Behavior on color {
            ColorAnimation {
                duration: Theme.durSnappy
            }
        }

        Text {
            anchors.centerIn: parent
            text: root.glyph
            color: root.checked ? Theme.onAccent : Theme.fgDim
            font.family: Theme.iconFamily
            renderType: Text.QtRendering
            font.pixelSize: Theme.iconSize + 1

            Behavior on color {
                ColorAnimation {
                    duration: Theme.durSnappy
                }
            }
        }
    }

    Column {
        anchors.left: iconBadge.right
        anchors.leftMargin: 9
        anchors.right: root.expandable ? chevron.left : parent.right
        anchors.rightMargin: 6
        anchors.verticalCenter: parent.verticalCenter
        spacing: 1

        Text {
            width: parent.width
            elide: Text.ElideRight
            text: root.title
            color: Theme.fg
            font.family: Theme.fontFamily
            renderType: Text.QtRendering
            font.pixelSize: Theme.fontSizeSmall + 1
            font.weight: Font.DemiBold
        }

        Text {
            width: parent.width
            elide: Text.ElideRight
            text: root.detail
            color: root.checked ? Theme.fgDim : Theme.fgFaint
            font.family: Theme.fontFamily
            renderType: Text.QtRendering
            font.pixelSize: Theme.fontSizeSmall - 1
            visible: text !== ""
        }
    }

    MouseArea {
        id: body

        anchors.fill: parent
        anchors.rightMargin: root.expandable && root.toggleable ? chevron.width : 0
        hoverEnabled: true
        enabled: root.available
        cursorShape: Qt.PointingHandCursor
        onClicked: root.toggleable ? root.toggled() : root.activated()
    }

    Item {
        id: chevron

        visible: root.expandable
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        width: 30

        Rectangle {
            visible: root.toggleable
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            width: 1
            height: parent.height - 22
            color: Qt.alpha(Theme.fg, 0.10)
        }

        Rectangle {
            anchors.fill: parent
            anchors.margins: 4
            anchors.leftMargin: 3
            radius: Theme.chipRadius
            color: chevArea.containsMouse && root.toggleable ? Theme.hover : "transparent"

            Behavior on color {
                ColorAnimation {
                    duration: Theme.durSnappy
                }
            }
        }

        Text {
            anchors.centerIn: parent
            text: "󰅂"
            color: chevArea.containsMouse || (!root.toggleable && body.containsMouse) ? Theme.fg : Theme.fgDim
            font.family: Theme.iconFamily
            renderType: Text.QtRendering
            font.pixelSize: Theme.iconSize
        }

        MouseArea {
            id: chevArea

            anchors.fill: parent
            hoverEnabled: true
            enabled: root.available
            cursorShape: Qt.PointingHandCursor
            onClicked: root.activated()
        }
    }
}
