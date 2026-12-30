pragma ComponentBehavior: Bound

import QtQuick
import "../../Config"

// Mode pills (All / Windows / Apps / Shortcuts) in the search row.
Row {
    id: tabs

    required property string mode
    required property int windowCount

    signal picked(string modeId)

    spacing: 4

    Repeater {
        model: LauncherManager.availableModes

        Rectangle {
            id: tabItem
            required property var modelData
            readonly property bool isActive: tabs.mode === modelData.id
            height: 28
            width: tabRow.implicitWidth + 14
            radius: 14
            color: isActive ? Qt.rgba(255, 255, 255, 0.14) : (tabMouse.containsMouse ? Theme.hover : "transparent")
            border.width: 1
            border.color: isActive ? Qt.rgba(255, 255, 255, 0.22) : "transparent"

            Behavior on color {
                ColorAnimation { duration: Theme.durSnappy }
            }

            Row {
                id: tabRow
                anchors.centerIn: parent
                spacing: 4

                Text {
                    text: tabItem.modelData.icon
                    color: {
                        if (!tabItem.isActive) return Theme.fgDim;
                        if (tabItem.modelData.id === "windows") return "#A78BFA";
                        if (tabItem.modelData.id === "shortcuts") return "#FBBF24";
                        return Theme.accent;
                    }
                    font.family: Theme.iconFamily
                    renderType: Text.QtRendering
                    font.pixelSize: 12
                    anchors.verticalCenter: parent.verticalCenter
                }

                Text {
                    text: {
                        if (tabItem.isActive) {
                            if (tabItem.modelData.id === "windows")
                                return "Windows (" + tabs.windowCount + ")";
                            return tabItem.modelData.label;
                        }
                        // Compact labels for inactive tabs
                        if (tabItem.modelData.id === "all") return "All";
                        if (tabItem.modelData.id === "windows") return "Win";
                        if (tabItem.modelData.id === "apps") return "Apps";
                        if (tabItem.modelData.id === "shortcuts") return "Keys";
                        return tabItem.modelData.label;
                    }
                    color: tabItem.isActive ? Theme.fg : Theme.fgDim
                    font.family: Theme.fontFamily
                    font.pixelSize: 11
                    font.weight: tabItem.isActive ? Font.Bold : Font.Normal
                    anchors.verticalCenter: parent.verticalCenter
                }
            }

            MouseArea {
                id: tabMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: tabs.picked(tabItem.modelData.id)
            }
        }
    }
}
