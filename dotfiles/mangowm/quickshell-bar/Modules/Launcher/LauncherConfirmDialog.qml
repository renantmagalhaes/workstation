import QtQuick
import "../../Config"

// Modal confirmation for critical system actions (suspend, reboot, ...),
// drawn over the whole launcher card.
Item {
    id: dialog

    // The system action awaiting confirmation, or null when hidden.
    required property var action

    signal cancelled()
    signal confirmed()

    readonly property bool shown: action !== null && action !== undefined
    // Last non-null action, so the card keeps its content while fading out.
    property var held: null
    onActionChanged: if (shown) held = action

    readonly property color tint: held?.color ?? Theme.accent
    readonly property color dangerTint: held?.color ?? "#EF4444"

    z: 99
    visible: opacity > 0
    opacity: shown ? 1.0 : 0.0

    Behavior on opacity {
        NumberAnimation {
            duration: dialog.shown ? Theme.durNormal : Theme.durSnappy
            easing.type: Easing.BezierSpline
            easing.bezierCurve: dialog.shown ? Theme.curveMorph : Theme.curveClose
        }
    }

    // Dark frosted backdrop dimming the search/results
    Rectangle {
        anchors.fill: parent
        radius: 18
        color: Qt.rgba(0.05, 0.06, 0.09, 0.90)
        border.width: 1
        border.color: dialog.shown ? Qt.alpha(dialog.tint, 0.35) : Qt.rgba(255, 255, 255, 0.18)

        Behavior on border.color {
            ColorAnimation { duration: Theme.durSnappy }
        }

        // Clicking outside the modal card cancels
        MouseArea {
            anchors.fill: parent
            onClicked: dialog.cancelled()
        }
    }

    Item {
        id: modalBox
        anchors.centerIn: parent
        width: Math.min(parent.width - 48, 480)
        height: modalCol.implicitHeight + 36

        scale: dialog.shown ? 1.0 : 0.94
        Behavior on scale {
            NumberAnimation {
                duration: dialog.shown ? Theme.durNormal : Theme.durSnappy
                easing.type: Easing.BezierSpline
                easing.bezierCurve: dialog.shown ? Theme.curveOpen : Theme.curveClose
            }
        }

        Rectangle {
            anchors.fill: parent
            radius: 14
            color: Qt.rgba(0.10, 0.11, 0.16, 0.96)
            border.width: 1
            border.color: dialog.shown ? Qt.alpha(dialog.tint, 0.45) : Qt.rgba(255, 255, 255, 0.15)

            // Swallow clicks so the backdrop doesn't cancel
            MouseArea {
                anchors.fill: parent
            }
        }

        Column {
            id: modalCol
            anchors.centerIn: parent
            width: parent.width - 40
            spacing: 16

            // Action icon + title
            Row {
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: 14

                Rectangle {
                    width: 48
                    height: 48
                    radius: 14
                    anchors.verticalCenter: parent.verticalCenter
                    color: dialog.held ? Qt.alpha(dialog.dangerTint, 0.18) : "transparent"
                    border.width: 1
                    border.color: dialog.held ? Qt.alpha(dialog.dangerTint, 0.45) : "transparent"

                    Text {
                        anchors.centerIn: parent
                        text: dialog.held?.icon ?? "󰐥"
                        font.family: Theme.iconFamily
                        renderType: Text.QtRendering
                        font.pixelSize: 24
                        color: dialog.held?.color ?? Theme.fg
                    }
                }

                Column {
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 3

                    Text {
                        text: "Confirm " + (dialog.held?.title ?? "Action")
                        color: Theme.fg
                        font.family: Theme.fontFamily
                        font.pixelSize: 16
                        font.bold: true
                    }

                    Text {
                        text: dialog.held?.confirmPrompt ?? "Are you sure you want to proceed?"
                        color: Theme.fgDim
                        font.family: Theme.fontFamily
                        font.pixelSize: 12
                    }
                }
            }

            // Cancel / Confirm
            Row {
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: 12

                Rectangle {
                    width: 130
                    height: 36
                    radius: 8
                    color: cancelMouse.containsMouse ? Qt.rgba(255, 255, 255, 0.16) : Qt.rgba(255, 255, 255, 0.08)
                    border.width: 1
                    border.color: cancelMouse.containsMouse ? Qt.rgba(255, 255, 255, 0.28) : Qt.rgba(255, 255, 255, 0.15)

                    Behavior on color {
                        ColorAnimation { duration: Theme.durSnappy }
                    }

                    Row {
                        anchors.centerIn: parent
                        spacing: 6
                        Text {
                            text: "Esc"
                            color: Theme.fgDim
                            font.family: Theme.fontFamily
                            font.pixelSize: 10
                            font.bold: true
                            anchors.verticalCenter: parent.verticalCenter
                        }
                        Text {
                            text: "Cancel"
                            color: Theme.fg
                            font.family: Theme.fontFamily
                            font.pixelSize: 12
                            font.weight: Font.Medium
                            anchors.verticalCenter: parent.verticalCenter
                        }
                    }

                    MouseArea {
                        id: cancelMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: dialog.cancelled()
                    }
                }

                Rectangle {
                    width: 150
                    height: 36
                    radius: 8
                    color: confirmMouse.containsMouse ? dialog.tint : Qt.alpha(dialog.tint, 0.85)
                    border.width: 1
                    border.color: Qt.alpha(dialog.tint, 0.6)

                    Behavior on color {
                        ColorAnimation { duration: Theme.durSnappy }
                    }

                    Row {
                        anchors.centerIn: parent
                        spacing: 6
                        Text {
                            text: "↵"
                            color: "#FFFFFF"
                            font.family: Theme.fontFamily
                            font.pixelSize: 13
                            font.bold: true
                            anchors.verticalCenter: parent.verticalCenter
                        }
                        Text {
                            text: "Confirm"
                            color: "#FFFFFF"
                            font.family: Theme.fontFamily
                            font.pixelSize: 12
                            font.bold: true
                            anchors.verticalCenter: parent.verticalCenter
                        }
                    }

                    MouseArea {
                        id: confirmMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: dialog.confirmed()
                    }
                }
            }
        }
    }
}
