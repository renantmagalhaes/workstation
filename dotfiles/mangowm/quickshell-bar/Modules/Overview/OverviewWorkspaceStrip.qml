pragma ComponentBehavior: Bound

import QtQuick
import "../../Config"
import "OverviewLayout.js" as Layout

// Top band with one preview card per workspace. Slides down on open and
// back up on close. Fills its parent; only the band itself takes input.
Item {
    id: strip

    required property bool open
    // True while open or playing the exit animation (keeps thumbnails loaded).
    required property bool mapped
    required property int bandH
    required property int stripTop
    required property int cardCount
    required property int cardGap
    required property real cardW
    required property real cardH
    required property int activeTag
    required property string monName
    required property var clients
    required property real monW
    required property real monOffX
    required property real monOffY
    required property int stamp

    signal workspaceClicked(int wsId)

    // Workspace id (1-based) under scene point `p`, or 0. Generous margins so
    // a dragged window doesn't have to hit the card exactly.
    function wsAt(p): int {
        if (!p) return 0;
        for (let i = 0; i < cardsRepeater.count; i++) {
            const c = cardsRepeater.itemAt(i);
            if (!c) continue;
            const q = c.mapFromItem(null, p.x, p.y);
            if (q.x >= -12 && q.x <= c.width + 12 && q.y >= -20 && q.y <= c.height + 25)
                return i + 1;
        }
        return 0;
    }

    component SlideBehavior: NumberAnimation {
        duration: strip.open ? Theme.durSlow : Theme.durNormal
        easing.type: Easing.BezierSpline
        easing.bezierCurve: strip.open ? Theme.curveMorph : Theme.curveClose
    }

    Rectangle {
        width: parent.width
        height: strip.bandH
        y: strip.open ? 0 : -height
        Behavior on y { SlideBehavior {} }
        color: Qt.rgba(0.08, 0.09, 0.14, 0.88)
        border.color: Qt.rgba(1, 1, 1, 0.12)
        border.width: 1

        MouseArea {
            anchors.fill: parent
        }
    }

    Row {
        anchors.horizontalCenter: parent.horizontalCenter
        y: strip.open ? strip.stripTop : -strip.cardH - 40
        spacing: strip.cardGap
        Behavior on y { SlideBehavior {} }

        Repeater {
            id: cardsRepeater
            model: strip.cardCount

            OverviewWorkspaceCard {
                required property int index
                wsId: index + 1
                isActive: wsId === strip.activeTag
                isDropTarget: OverviewManager.dragged !== null &&
                    OverviewManager.hoverMonitor === strip.monName && OverviewManager.hoverWorkspace === wsId
                cardW: strip.cardW
                cardH: strip.cardH
                clients: strip.clients.filter(c => c.monitor === strip.monName && Layout.clientHasTag(c, wsId) && c.width > 50)
                monW: strip.monW
                monOffX: strip.monOffX
                monOffY: strip.monOffY
                mapped: strip.mapped
                stamp: strip.stamp
                onClicked: strip.workspaceClicked(wsId)
            }
        }
    }
}
