import QtQuick
import "../../Config"

// Open window row: icon, title, and inline Switch / New / Close actions.
// Handles its own clicks (the generic row MouseArea is disabled for windows).
Item {
    id: rowRoot

    required property var entry
    required property bool selected

    // Click on the row body (not on an action button).
    signal clicked()

    anchors.fill: parent

    component ActionButton: Rectangle {
        id: btn
        property alias label: btnLabel.text
        property alias labelColor: btnLabel.color
        property alias labelSize: btnLabel.font.pixelSize
        property alias labelBold: btnLabel.font.bold
        property alias labelFamily: btnLabel.font.family
        readonly property alias hovered: btnMouse.containsMouse
        signal triggered()

        height: 26
        width: btnLabel.implicitWidth + 14
        radius: 6
        anchors.verticalCenter: parent.verticalCenter

        Text {
            id: btnLabel
            anchors.centerIn: parent
            font.family: Theme.fontFamily
            font.pixelSize: 11
        }

        MouseArea {
            id: btnMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: mouse => {
                mouse.accepted = true;
                btn.triggered();
            }
        }
    }

    Row {
        id: winActions
        anchors.right: parent.right
        anchors.rightMargin: 12
        anchors.verticalCenter: parent.verticalCenter
        spacing: 6
        z: 10

        Rectangle {
            height: 24
            width: tagLabel.implicitWidth + 12
            radius: 6
            anchors.verticalCenter: parent.verticalCenter
            color: Qt.rgba(0.655, 0.545, 0.980, 0.15)
            border.width: 1
            border.color: Qt.rgba(0.655, 0.545, 0.980, 0.3)

            Text {
                id: tagLabel
                anchors.centerIn: parent
                text: "Tag " + (rowRoot.entry.tags?.[0] ?? 1)
                color: "#C4B5FD"
                font.family: Theme.fontFamily
                font.pixelSize: 10
                font.bold: true
            }
        }

        ActionButton {
            id: switchBtn
            label: rowRoot.selected ? "↵ Switch" : "Switch"
            labelColor: rowRoot.selected ? Theme.fg : Theme.fgDim
            labelBold: rowRoot.selected
            color: hovered ? Qt.rgba(255, 255, 255, 0.25) : (rowRoot.selected ? Qt.rgba(255, 255, 255, 0.18) : Qt.rgba(255, 255, 255, 0.08))
            onTriggered: LauncherManager.focusWindow(rowRoot.entry)
        }

        ActionButton {
            id: newBtn
            label: "⇧+↵ New"
            labelSize: 10
            labelColor: rowRoot.selected ? "#00E5FF" : Theme.fgDim
            labelBold: rowRoot.selected
            color: hovered ? Qt.rgba(0, 0.898, 1, 0.25) : (rowRoot.selected ? Qt.rgba(255, 255, 255, 0.12) : "transparent")
            border.width: 1
            border.color: rowRoot.selected ? Qt.rgba(255, 255, 255, 0.2) : "transparent"
            onTriggered: LauncherManager.launchWindowApp(rowRoot.entry)
        }

        ActionButton {
            id: closeBtn
            width: 28
            label: "󰅖"
            labelFamily: Theme.iconFamily
            labelSize: 13
            labelColor: hovered ? "#EF4444" : Theme.fgDim
            color: hovered ? Qt.rgba(0.937, 0.267, 0.267, 0.35) : Qt.rgba(255, 255, 255, 0.08)
            border.width: 1
            border.color: hovered ? Qt.rgba(0.937, 0.267, 0.267, 0.7) : Qt.rgba(255, 255, 255, 0.12)
            onTriggered: LauncherManager.killWindow(rowRoot.entry)

            Behavior on color {
                ColorAnimation { duration: Theme.durSnappy }
            }
        }
    }

    MouseArea {
        id: rowClickArea
        anchors.left: parent.left
        anchors.leftMargin: 12
        anchors.right: winActions.left
        anchors.rightMargin: 8
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: rowRoot.clicked()

        Item {
            id: winIconContainer
            width: 34
            height: 34
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter

            Image {
                id: winIconImg
                anchors.fill: parent
                source: LauncherManager.getWindowIcon(rowRoot.entry)
                sourceSize: Qt.size(34, 34)
                fillMode: Image.PreserveAspectFit
                smooth: true
                visible: status === Image.Ready
            }

            Text {
                anchors.centerIn: parent
                visible: !winIconImg.visible
                text: "󱂬"
                font.family: Theme.iconFamily
                renderType: Text.QtRendering
                font.pixelSize: 20
                color: "#A78BFA"
            }
        }

        Column {
            anchors.left: winIconContainer.right
            anchors.leftMargin: 12
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            spacing: 2

            Text {
                width: parent.width
                text: rowRoot.entry.title || "Window"
                color: rowRoot.selected ? Theme.fg : Qt.rgba(1, 1, 1, 0.9)
                font.family: Theme.fontFamily
                font.pixelSize: 14
                font.weight: Font.DemiBold
                elide: Text.ElideRight
            }

            Text {
                width: parent.width
                text: (rowRoot.entry.appid || "app") + " • " + (rowRoot.entry.monitor || "")
                color: Theme.fgDim
                font.family: Theme.fontFamily
                font.pixelSize: 11
                elide: Text.ElideRight
            }
        }
    }
}
