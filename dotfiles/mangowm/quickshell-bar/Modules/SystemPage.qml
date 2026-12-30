import QtQuick
import "../Config"
import "System"

// System popover: a tab switcher over three tabs (performance, weather,
// system info). Only the active tab is visible, so the page's implicitHeight
// -- which the island panel sizes itself from -- follows the active tab.
Item {
    id: root

    property string tab: "perf"   // "perf" | "weather" | "info"

    implicitHeight: column.implicitHeight + Theme.panelPad * 2

    Column {
        id: column

        anchors {
            left: parent.left
            right: parent.right
            top: parent.top
            margins: Theme.panelPad
        }
        spacing: 10

        TabSwitcher {
            anchors.horizontalCenter: parent.horizontalCenter
            tabs: [
                { id: "perf", label: "Performance", icon: "󰓅" },
                { id: "weather", label: "Weather", icon: "󰖐" },
                { id: "info", label: "System", icon: "󰋼" }
            ]
            current: root.tab
            onSelected: id => root.tab = id
        }

        PerfTab {
            width: parent.width
            visible: root.tab === "perf"
        }

        WeatherTab {
            width: parent.width
            visible: root.tab === "weather"
        }

        InfoTab {
            width: parent.width
            visible: root.tab === "info"
        }
    }
}
