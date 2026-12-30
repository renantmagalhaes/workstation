import QtQuick
import "../../Config"
import "../../Services"
import "../../Widgets"

// Interface name, live rates and the rx/tx history sparkline.
Card {
    height: 94

    Column {
        anchors.fill: parent
        anchors.margins: 8
        spacing: 4

        Item {
            width: parent.width
            height: 18

            Row {
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                spacing: 6

                Text {
                    text: "󰛳"
                    color: Theme.accent
                    font.family: Theme.iconFamily; renderType: Text.QtRendering
                    font.pixelSize: Theme.iconSize
                }
                Text {
                    text: SystemInfo.iface || "Network"
                    color: Theme.fg
                    font.family: Theme.fontFamily; renderType: Text.QtRendering
                    font.pixelSize: Theme.fontSizeSmall
                    font.weight: Font.DemiBold
                }
            }

            Row {
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                spacing: 12

                Text {
                    text: `↓ ${SystemInfo.formatRate(SystemInfo.rxRate)}`
                    color: Theme.accent
                    font.family: Theme.fontFamily; renderType: Text.QtRendering
                    font.pixelSize: Theme.fontSizeSmall - 1
                    font.weight: Font.Medium
                }
                Text {
                    text: `↑ ${SystemInfo.formatRate(SystemInfo.txRate)}`
                    color: Theme.good
                    font.family: Theme.fontFamily; renderType: Text.QtRendering
                    font.pixelSize: Theme.fontSizeSmall - 1
                    font.weight: Font.Medium
                }
            }
        }

        Sparkline {
            width: parent.width
            height: 52
            rxHistory: SystemInfo.rxHistory
            txHistory: SystemInfo.txHistory
            rxColor: Theme.accent
            txColor: Theme.good
        }
    }
}
