import QtQuick
import "../Config"
import "../Widgets"

// One row: a swatch per palette, then the blur switch.
//
// Each swatch previews its scheme -- its own background, its accent as the
// dot -- so the choice is visible before applying it. Hovering shows the
// scheme's name where the label sits. Selecting writes Settings, which
// persists and applies live.
Item {
    id: root

    property string hoverName: ""

    implicitHeight: 28

    Row {
        id: swatches

        anchors.left: parent.left
        anchors.verticalCenter: parent.verticalCenter
        spacing: 5

        Repeater {
            model: Palettes.list

            delegate: Rectangle {
                id: swatch

                required property var modelData
                readonly property bool current: Settings.theme === modelData.id

                width: 26
                height: 26
                radius: 13
                color: modelData.bg
                border.width: current ? 2 : 1
                border.color: current ? modelData.accent : Qt.alpha(modelData.fg, area.containsMouse ? 0.5 : 0.2)
                scale: area.pressed ? 0.9 : area.containsMouse ? 1.08 : 1

                Behavior on scale {
                    NumberAnimation {
                        duration: Theme.durSnappy
                        easing.type: Easing.OutCubic
                    }
                }
                Behavior on border.color {
                    ColorAnimation {
                        duration: Theme.durSnappy
                    }
                }

                Rectangle {
                    anchors.centerIn: parent
                    width: swatch.current ? 12 : 8
                    height: width
                    radius: width / 2
                    color: swatch.modelData.accent

                    Behavior on width {
                        NumberAnimation {
                            duration: Theme.durSnappy
                            easing.type: Easing.OutBack
                        }
                    }
                }

                MouseArea {
                    id: area

                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onContainsMouseChanged: {
                        if (containsMouse) root.hoverName = swatch.modelData.name;
                        else if (root.hoverName === swatch.modelData.name) root.hoverName = "";
                    }
                    onClicked: Settings.theme = swatch.modelData.id
                }
            }
        }
    }

    Text {
        anchors.left: swatches.right
        anchors.leftMargin: 10
        anchors.right: blur.left
        anchors.rightMargin: 8
        anchors.verticalCenter: parent.verticalCenter
        text: root.hoverName !== "" ? root.hoverName : Theme.palette.name
        color: root.hoverName !== "" ? Theme.fg : Theme.fgDim
        font.family: Theme.fontFamily
        renderType: Text.QtRendering
        font.pixelSize: Theme.fontSizeSmall - 1
        elide: Text.ElideRight
    }

    // Blur belongs to the look rather than to a palette, so any scheme can run
    // solid or translucent.
    Row {
        id: blur

        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        spacing: 6

        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: "Blur"
            color: Theme.fgDim
            font.family: Theme.fontFamily
            renderType: Text.QtRendering
            font.pixelSize: Theme.fontSizeSmall - 1
        }

        ToggleSwitch {
            anchors.verticalCenter: parent.verticalCenter
            checked: Settings.blur
            onToggled: Settings.blur = !Settings.blur
        }
    }
}
