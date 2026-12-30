import QtQuick
import "../../Config"
import "../../Services"
import "../../Widgets"

// System tab: identity rows (uptime, OS, kernel, hardware, load, LAN).
Column {
    spacing: 6

    InfoRow {
        width: parent.width
        label: "UPTIME"
        value: SystemInfo.uptimeText
    }

    InfoRow {
        width: parent.width
        label: "OS"
        value: SystemInfo.osName === "" ? "Linux" : SystemInfo.osName
        valueColor: Theme.fg
    }

    InfoRow {
        width: parent.width
        label: "KERNEL"
        value: SystemInfo.kernel
        valueColor: Theme.fgDim
    }

    InfoRow {
        width: parent.width
        label: "CPU"
        value: SystemInfo.cpuModel
        valueColor: Theme.fgDim
    }

    InfoRow {
        width: parent.width
        label: "GPU"
        value: SystemInfo.gpuModel
        valueColor: Theme.fgDim
    }

    InfoRow {
        width: parent.width
        label: "LOAD"
        value: `${SystemInfo.load1.toFixed(2)} (${SystemInfo.cores} cores)`
        valueColor: Theme.fgDim
    }

    InfoRow {
        width: parent.width
        label: "LAN"
        value: {
            if (Control.ethConnected) {
                const speed = Control.ethSpeedText !== "" ? ` (${Control.ethSpeedText})` : "";
                return `${Control.ethDevice} · ${Control.ethIp || "connected"}${speed}`;
            }
            return Control.ethDevice !== "" ? `${Control.ethDevice} (disconnected)` : "--";
        }
        valueColor: Control.ethConnected ? Theme.fg : Theme.fgDim
    }
}
