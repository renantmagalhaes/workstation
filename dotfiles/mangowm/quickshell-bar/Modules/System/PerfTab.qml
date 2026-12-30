import QtQuick
import "../../Config"
import "../../Services"
import "../../Widgets"

// Performance tab: CPU/GPU hero cards, memory and disk bars, network history
// and the secondary sensors.
Column {
    id: root

    spacing: 10

    Row {
        width: parent.width
        spacing: 8

        HeroCard {
            width: (parent.width - parent.spacing) / 2
            title: "CPU"
            subtitle: SystemInfo.cpuModel.replace(/Processor|8-Core|Core.*$/g, "").trim() || "Ryzen"
            usage: SystemInfo.cpuRatio
            temp: SystemInfo.cpuTemp
            tone: Theme.accent
        }

        HeroCard {
            width: (parent.width - parent.spacing) / 2
            title: "GPU"
            subtitle: SystemInfo.gpuModel.replace(/PowerColor|Red Devil/g, "").trim() || "Radeon"
            usage: SystemInfo.gpuUsage
            temp: SystemInfo.gpuTemp
            tone: Theme.good
        }
    }

    Column {
        width: parent.width
        spacing: 6

        StatBar {
            width: parent.width
            label: "Memory"
            ratio: SystemInfo.memRatio
            value: SystemInfo.gib(SystemInfo.memUsedMib) + " / " + SystemInfo.gib(SystemInfo.memTotalMib) + " G"
            barColor: SystemInfo.memRatio > 0.9 ? Theme.urgent : Theme.accent
        }

        StatBar {
            width: parent.width
            label: "Disk /"
            ratio: SystemInfo.diskRatio
            value: SystemInfo.gibFromBytes(SystemInfo.diskUsed) + " / " + SystemInfo.gibFromBytes(SystemInfo.diskTotal) + " G"
            barColor: SystemInfo.diskRatio > 0.9 ? Theme.urgent : Theme.fg
        }
    }

    NetworkCard {
        width: parent.width
    }

    // Secondary sensors (NVMe + buds)
    Row {
        width: parent.width
        spacing: 12
        visible: SystemInfo.nvmeTemp !== null || InzoneBuds.present

        Row {
            spacing: 4
            visible: SystemInfo.nvmeTemp !== null

            Text {
                text: "NVMe:"
                color: Theme.fgFaint
                font.family: Theme.fontFamily; renderType: Text.QtRendering
                font.pixelSize: Theme.fontSizeSmall - 1
            }
            TempReadout {
                celsius: SystemInfo.nvmeTemp
                showIcon: false
            }
        }

        Row {
            spacing: 4
            visible: InzoneBuds.present

            Text {
                text: InzoneBuds.iconFor(InzoneBuds.worst)
                color: InzoneBuds.low ? Theme.urgent : Theme.fgDim
                font.family: Theme.iconFamily; renderType: Text.QtRendering
                font.pixelSize: Theme.iconSize - 2
            }
            Text {
                text: `Buds ${InzoneBuds.summary}`
                color: InzoneBuds.low ? Theme.urgent : Theme.fgDim
                font.family: Theme.fontFamily; renderType: Text.QtRendering
                font.pixelSize: Theme.fontSizeSmall - 1
            }
        }
    }
}
