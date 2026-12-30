import QtQuick
import QtQuick.Layouts
import Quickshell.Widgets
import "../../Config"

// One window in the overview grid: thumbnail card, title pill, close button,
// hover lift and drag source. Flies from the window's real position into the
// grid on open, and back again on close.
Item {
    id: tile

    required property var modelData
    required property int index

    // Overview state
    required property bool open
    required property bool mapped
    required property string monName
    required property real monX
    required property real monY
    required property real viewWidth
    required property real viewHeight
    // Grid slot (rect) for this tile, or undefined before layout.
    required property var layoutRect
    required property bool keyboardSelected
    required property bool isDragged
    required property bool dragging

    // Presentation
    required property string shotSource
    required property string iconSource
    required property string tagText

    signal hovered()
    signal activated()
    signal killRequested()
    signal dropped()

    readonly property bool wasJustMovedHere: OverviewManager.lastMovedClient !== null &&
        OverviewManager.lastMovedClient.id === modelData.id &&
        OverviewManager.lastMovedClient.targetMonitor === tile.monName

    // Where the tile starts (and returns to): the real window, or off-screen
    // on the side it came from when it was just dropped from another monitor.
    readonly property rect from: {
        if (wasJustMovedHere) {
            const moveInfo = OverviewManager.lastMovedClient;
            const deltaX = moveInfo.sourceScreenX - moveInfo.targetScreenX;
            const deltaY = moveInfo.sourceScreenY - moveInfo.targetScreenY;

            let startX;
            if (deltaX > 0) startX = tile.viewWidth + 120;
            else if (deltaX < 0) startX = -modelData.width - 120;
            else startX = (tile.viewWidth - modelData.width) / 2;

            let startY;
            if (deltaY > 0) startY = tile.viewHeight + 120;
            else if (deltaY < 0) startY = -modelData.height - 120;
            else startY = layoutRect ? layoutRect.y : (tile.viewHeight - modelData.height) / 2;

            return Qt.rect(startX, startY, modelData.width, modelData.height);
        }
        return Qt.rect(modelData.x - monX, modelData.y - monY, modelData.width, modelData.height);
    }
    readonly property rect to: layoutRect ?? from
    readonly property rect targetRect: open ? to : from

    readonly property bool isSelected: tileMouse.containsMouse || keyboardSelected
    readonly property bool lifted: isSelected && !isDragged

    x: targetRect.x
    y: targetRect.y
    width: targetRect.width
    height: targetRect.height

    opacity: !open ? 0 : (isDragged ? 0.35 : 1.0)
    z: isSelected ? 25 : 1

    // Open + reflow: emphasised decelerate. Close: shorter, so it lands with
    // the veil fading out.
    component MoveAnim: NumberAnimation {
        duration: tile.open ? Theme.durMorph : Theme.durNormal
        easing.type: Easing.BezierSpline
        easing.bezierCurve: Theme.curveMorph
    }
    Behavior on x { MoveAnim {} }
    Behavior on y { MoveAnim {} }
    Behavior on width { MoveAnim {} }
    Behavior on height { MoveAnim {} }
    Behavior on opacity {
        NumberAnimation {
            duration: tile.open ? Theme.durSnappy : Theme.durNormal
            easing.type: Easing.BezierSpline
            easing.bezierCurve: tile.open ? Theme.curveMorph : Theme.curveClose
        }
    }

    Component.onCompleted: {
        if (tile.wasJustMovedHere) {
            tile.x = tile.from.x;
            tile.y = tile.from.y;
            Qt.callLater(() => {
                tile.x = Qt.binding(() => tile.targetRect.x);
                tile.y = Qt.binding(() => tile.targetRect.y);
            });
        }
    }

    component HoverAnim: NumberAnimation {
        duration: Theme.durSnappy
        easing.type: Easing.BezierSpline
        easing.bezierCurve: Theme.curveMorph
    }

    // Ambient glow behind the lifted card
    Rectangle {
        anchors.fill: parent
        anchors.margins: -4
        radius: 14
        color: "transparent"
        border.width: tile.lifted ? 3 : 0
        border.color: Qt.rgba(0.47, 1.0, 0.70, 0.35)
        opacity: tile.lifted ? 1 : 0
        scale: tile.lifted ? 1.03 : 1.0
        z: -1

        Behavior on opacity { HoverAnim {} }
        Behavior on scale { HoverAnim {} }
    }

    // Thumbnail card with hover lift
    Rectangle {
        anchors.fill: parent
        radius: 10
        color: Qt.rgba(0.08, 0.10, 0.15, 0.92)
        border.width: tile.isSelected ? 2.5 : 1.5
        border.color: tile.isSelected ? "#78FFB4" : Qt.rgba(1, 1, 1, 0.18)
        clip: true
        scale: tile.lifted ? 1.03 : 1.0

        Behavior on border.color { ColorAnimation { duration: Theme.durSnappy } }
        Behavior on scale { HoverAnim {} }

        Image {
            id: tileShot
            anchors.fill: parent
            anchors.margins: 2
            source: tile.mapped ? tile.shotSource : ""
            sourceSize.width: 720
            sourceSize.height: 405
            cache: false
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            smooth: true

            // Once a shot has loaded, keep the fallback hidden across reloads.
            property bool everReady: false
            onStatusChanged: if (status === Image.Ready) everReady = true
        }

        // Workspace tag badge (top-left)
        Rectangle {
            anchors.top: parent.top
            anchors.left: parent.left
            anchors.margins: 7
            height: 22
            width: wsBadgeText.implicitWidth + 14
            radius: 11
            color: Qt.rgba(0.06, 0.08, 0.12, 0.90)
            border.color: "#00E5FF"
            border.width: 1
            z: 15

            Text {
                id: wsBadgeText
                anchors.centerIn: parent
                text: tile.tagText
                font.family: "Inter, sans-serif"
                font.pixelSize: 11
                font.bold: true
                color: "#00E5FF"
            }
        }

        // Fallback app icon while no screenshot is available
        ColumnLayout {
            anchors.centerIn: parent
            spacing: 8
            visible: !tileShot.everReady

            IconImage {
                Layout.alignment: Qt.AlignHCenter
                implicitSize: 52
                source: tile.iconSource
            }

            Text {
                Layout.alignment: Qt.AlignHCenter
                text: tile.modelData.appid ?? ""
                font.family: "Inter, sans-serif"
                font.pixelSize: 13
                color: Qt.rgba(1, 1, 1, 0.7)
            }
        }
    }

    // Title + app pill below the card
    Rectangle {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.bottom
        anchors.topMargin: 8
        width: Math.min(titleRow.implicitWidth + 24, Math.max(parent.width, 180))
        height: 30
        radius: 15
        color: Qt.rgba(0.06, 0.08, 0.12, 0.90)
        border.width: 1
        border.color: tile.isSelected ? "#78FFB4" : Qt.rgba(1, 1, 1, 0.18)

        RowLayout {
            id: titleRow
            anchors.centerIn: parent
            spacing: 6

            IconImage {
                implicitSize: 18
                source: tile.iconSource
            }

            Text {
                Layout.maximumWidth: 260
                text: tile.modelData.title ?? tile.modelData.appid
                font.family: "Inter, sans-serif"
                font.pixelSize: 12
                font.bold: tile.isSelected
                color: tile.isSelected ? "#FFFFFF" : Qt.rgba(1, 1, 1, 0.8)
                elide: Text.ElideRight
            }
        }
    }

    MouseArea {
        id: tileMouse
        anchors.fill: parent
        enabled: tile.open
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.MiddleButton
        cursorShape: tile.dragging ? Qt.ClosedHandCursor : Qt.PointingHandCursor
        property point pressStart

        onEntered: tile.hovered()
        onPressed: mouse => pressStart = Qt.point(mouse.x, mouse.y)

        onPositionChanged: mouse => {
            if (!pressed || !(pressedButtons & Qt.LeftButton)) return;
            if (!OverviewManager.dragged && Math.hypot(mouse.x - pressStart.x, mouse.y - pressStart.y) > 8) {
                OverviewManager.startDrag(tile.modelData, tile.iconSource, tile.modelData.title, tile.monName, tile.tagText);
            }
            if (OverviewManager.dragged) {
                const localPt = tile.mapToItem(null, mouse.x, mouse.y);
                OverviewManager.updateDragPos(tile.monX + localPt.x, tile.monY + localPt.y);
            }
        }

        onReleased: mouse => {
            if (mouse.button === Qt.MiddleButton) tile.killRequested();
            else if (OverviewManager.dragged) tile.dropped();
            else tile.activated();
        }
    }

    // Close button (top-right); above tileMouse so it gets hover and clicks
    Rectangle {
        anchors.top: parent.top
        anchors.right: parent.right
        anchors.margins: 7
        width: 24
        height: 24
        radius: 12
        z: 30
        color: closeBtnMouse.containsMouse ? "#FF3B30" : Qt.rgba(0.08, 0.10, 0.16, 0.85)
        border.width: 1
        border.color: closeBtnMouse.containsMouse ? "#FF5F56" : Qt.rgba(1, 1, 1, 0.25)
        scale: closeBtnMouse.containsMouse ? 1.15 : 1.0

        Behavior on color { ColorAnimation { duration: Theme.durSnappy } }
        Behavior on scale {
            NumberAnimation { duration: Theme.durSnappy; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.curveSpring }
        }

        Text {
            anchors.centerIn: parent
            text: "✕"
            font.family: Theme.fontFamily
            font.pixelSize: 11
            font.bold: true
            color: "#FFFFFF"
        }

        MouseArea {
            id: closeBtnMouse
            anchors.fill: parent
            enabled: tile.open
            hoverEnabled: true
            preventStealing: true
            cursorShape: Qt.PointingHandCursor
            acceptedButtons: Qt.LeftButton
            onPressed: mouse => mouse.accepted = true
            onClicked: mouse => {
                mouse.accepted = true;
                tile.killRequested();
            }
        }
    }
}
