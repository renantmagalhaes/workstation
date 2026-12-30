import QtQuick
import QtQuick.Layouts
import Quickshell.Widgets
import "../../Config"

// Preview card that follows the cursor while a window is dragged; shrinks
// when hovering the workspace strip.
Item {
    id: ghost

    required property real cursorX
    required property real cursorY
    required property bool overWorkspace
    // Scale used over the strip (fits a workspace card).
    required property real shrinkScale
    required property string monName
    required property string shotSource

    readonly property var dragged: OverviewManager.dragged
    readonly property bool fromOtherMonitor: dragged?.sourceMonitor !== monName

    readonly property real rawAspect: {
        const cl = dragged?.client;
        if (cl && cl.width > 0 && cl.height > 0) return cl.width / cl.height;
        return 16 / 9;
    }
    readonly property real clampedAspect: Math.max(0.7, Math.min(2.1, rawAspect))
    readonly property real cardW: 220
    readonly property real cardH: Math.round(cardW / clampedAspect)

    width: cardW
    height: cardH + 32
    x: cursorX - cardW / 2
    y: cursorY - cardH / 2

    // Scale around the cursor point
    transform: Scale {
        origin.x: ghost.cardW / 2
        origin.y: ghost.cardH / 2
        xScale: ghost.overWorkspace ? ghost.shrinkScale : 1.0
        yScale: xScale

        Behavior on xScale {
            NumberAnimation { duration: Theme.durNormal; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.curveSpring }
        }
    }

    // Soft drop shadow
    Rectangle {
        anchors.fill: previewCard
        anchors.margins: -4
        radius: previewCard.radius + 3
        color: Qt.rgba(0, 0, 0, 0.55)
        z: -1
    }

    Rectangle {
        id: previewCard
        width: parent.width
        height: ghost.cardH
        radius: 10
        color: Qt.rgba(0.08, 0.10, 0.15, 0.95)
        border.width: 2
        border.color: ghost.fromOtherMonitor ? "#78FFB4" : "#00E5FF"
        clip: true

        Image {
            id: dragShot
            anchors.fill: parent
            anchors.margins: 2
            source: ghost.shotSource
            sourceSize.width: 480
            sourceSize.height: 270
            cache: false
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            smooth: true
        }

        // Fallback app icon while the screenshot isn't ready
        ColumnLayout {
            anchors.centerIn: parent
            spacing: 6
            visible: dragShot.status !== Image.Ready

            IconImage {
                Layout.alignment: Qt.AlignHCenter
                implicitSize: 42
                source: ghost.dragged?.icon ?? ""
            }

            Text {
                Layout.alignment: Qt.AlignHCenter
                text: ghost.dragged?.client?.appid ?? ""
                font.family: "Inter, sans-serif"
                font.pixelSize: 11
                color: Qt.rgba(1, 1, 1, 0.7)
            }
        }

        // Workspace badge (top-left)
        Rectangle {
            anchors.top: parent.top
            anchors.left: parent.left
            anchors.margins: 6
            height: 20
            width: dragWsBadgeText.implicitWidth + 12
            radius: 10
            color: Qt.rgba(0.06, 0.08, 0.12, 0.90)
            border.color: "#00E5FF"
            border.width: 1
            visible: !!(ghost.dragged?.tagText)

            Text {
                id: dragWsBadgeText
                anchors.centerIn: parent
                text: ghost.dragged?.tagText ?? ""
                font.family: "Inter, sans-serif"
                font.pixelSize: 10
                font.bold: true
                color: "#00E5FF"
            }
        }

        // Destination monitor pill (top-right) when dragged across screens
        Rectangle {
            anchors.top: parent.top
            anchors.right: parent.right
            anchors.margins: 6
            height: 20
            width: toMonBadge.implicitWidth + 12
            radius: 10
            color: Qt.rgba(0.06, 0.12, 0.10, 0.92)
            border.color: "#78FFB4"
            border.width: 1
            visible: ghost.fromOtherMonitor

            RowLayout {
                id: toMonBadge
                anchors.centerIn: parent
                spacing: 4

                Text {
                    text: "➜"
                    font.pixelSize: 10
                    font.bold: true
                    color: "#78FFB4"
                }

                Text {
                    text: ghost.monName
                    font.family: "Inter, sans-serif"
                    font.pixelSize: 10
                    font.bold: true
                    color: "#78FFB4"
                }
            }
        }
    }

    // Title pill below the preview
    Rectangle {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: previewCard.bottom
        anchors.topMargin: 6
        width: Math.min(parent.width + 20, Math.max(140, dragTitleRow.implicitWidth + 20))
        height: 26
        radius: 13
        color: Qt.rgba(0.06, 0.08, 0.12, 0.94)
        border.width: 1
        border.color: ghost.fromOtherMonitor ? "#78FFB4" : Qt.rgba(1, 1, 1, 0.25)
        opacity: ghost.overWorkspace ? 0 : 1

        Behavior on opacity {
            NumberAnimation { duration: Theme.durSnappy }
        }

        RowLayout {
            id: dragTitleRow
            anchors.centerIn: parent
            spacing: 6

            IconImage {
                implicitSize: 14
                source: ghost.dragged?.icon ?? ""
            }

            Text {
                Layout.maximumWidth: ghost.width - 12
                text: ghost.dragged?.title ?? (ghost.dragged?.client?.appid ?? "")
                font.family: "Inter, sans-serif"
                font.pixelSize: 11
                font.bold: true
                color: "#FFFFFF"
                elide: Text.ElideRight
            }
        }
    }
}
