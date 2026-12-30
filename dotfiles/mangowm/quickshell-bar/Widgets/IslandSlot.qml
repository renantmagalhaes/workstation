import QtQuick
import "../Config"

// One position in the island's row: an optional leading separator plus a
// single chip.
//
// This is the only place the row animates. Each slot eases its own width
// toward [gap][separator][chip] and fades as it appears or goes away; the pill
// simply adds the slots up, so its outline tracks the content exactly with no
// animation of its own. (Animating both -- chips *and* the pill -- made the
// pill's Behavior retarget every frame while chasing the chips, which is what
// read as stutter.)
//
// The chip is the slot's only child. Its implicitWidth is the target, so a chip
// reports its natural size and never animates its own width.
Item {
    id: root

    default property alias content: holder.data

    // false: collapses to nothing, fading out on the way.
    property bool shown: true
    // Draws a hairline divider before the chip.
    property bool separator: false
    // The first slot sits flush against the pill's padding.
    property bool leadingGap: true

    // Passive, so it sees the pointer even over the chip's own MouseArea.
    readonly property bool hovered: hoverWatch.hovered

    readonly property Item item: holder.children.length > 0 ? holder.children[0] : null
    readonly property real itemWidth: item ? item.implicitWidth : 0
    // Last non-zero width, so a chip that reports 0 as it goes away keeps its
    // layout while the slot shrinks and fades around it instead of collapsing
    // its content to a point first.
    property real _heldWidth: 0
    onItemWidthChanged: if (itemWidth > 0) _heldWidth = itemWidth
    Component.onCompleted: if (itemWidth > 0) _heldWidth = itemWidth

    readonly property real _gap: leadingGap ? Theme.sectionSpacing : 0
    readonly property real _sep: separator ? 1 + Theme.sectionSpacing : 0
    readonly property real _lead: _gap + _sep
    readonly property real targetWidth: shown && itemWidth > 0 ? _lead + itemWidth : 0

    // Animated position of the chip's centre inside the slot, for popovers
    // that point back at it.
    readonly property real contentCenter: holder.x + holder.width / 2

    implicitWidth: targetWidth
    implicitHeight: Theme.islandHeight
    visible: implicitWidth > 0.5
    // Only clip while the slot is narrower than what it holds.
    clip: implicitWidth + 0.5 < holder.x + holder.width

    opacity: root.shown ? 1 : 0

    Behavior on implicitWidth {
        NumberAnimation {
            duration: Theme.durIsland
            easing.type: Theme.easeIsland
        }
    }
    Behavior on opacity {
        NumberAnimation {
            duration: Theme.durSnappy
        }
    }

    HoverHandler {
        id: hoverWatch
    }

    Rectangle {
        x: root._gap
        anchors.verticalCenter: parent.verticalCenter
        width: 1
        height: 13
        color: Theme.fgFaint
        opacity: root.separator ? 0.7 : 0
        visible: opacity > 0

        Behavior on opacity {
            NumberAnimation {
                duration: Theme.durSnappy
            }
        }
    }

    Item {
        id: holder

        x: root._lead
        width: root._heldWidth
        height: parent.height

        Binding {
            target: root.item
            property: "width"
            value: root._heldWidth
            when: root.item !== null
        }
        Binding {
            target: root.item
            property: "y"
            value: Math.round((holder.height - (root.item?.height ?? 0)) / 2)
            when: root.item !== null
        }

        Behavior on x {
            NumberAnimation {
                duration: Theme.durIsland
                easing.type: Theme.easeIsland
            }
        }
    }
}
