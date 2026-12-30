import QtQuick
import "../Config"
import "../Services"
import "../Widgets"

// Output and input volume plus device selection -- the island equivalent of
// right-clicking waybar's pulseaudio module.
//
// Reports its own implicitHeight so the panel grows and shrinks as the device
// lists open and close.
Item {
    id: root

    // "" | "output" | "input" -- only one list open at a time.
    property string openSection: ""

    implicitHeight: column.implicitHeight + Theme.panelPad * 2

    function toggle(section) {
        openSection = openSection === section ? "" : section;
    }

    Column {
        id: column

        anchors {
            left: parent.left
            right: parent.right
            top: parent.top
            margins: Theme.panelPad
        }
        spacing: 6

        // ---- Output ----------------------------------------------------------
        SectionLabel {
            text: "Output"
        }

        VolumeSlider {
            width: parent.width
            value: Audio.volume / Audio.maxVolume
            muted: Audio.muted
            icon: Audio.icon
            readout: Audio.muted ? "off" : Audio.percent + "%"
            onRequested: value => Audio.setVolume(value * Audio.maxVolume)
            onMuteToggled: Audio.toggleMute()
        }

        AudioDeviceSelector {
            width: parent.width
            devices: Audio.outputs
            current: Audio.sink
            expanded: root.openSection === "output"
            onToggleRequested: root.toggle("output")
            onSelected: node => Audio.setOutput(node)
        }

        Divider {
            width: parent.width
        }

        // ---- Input -----------------------------------------------------------
        SectionLabel {
            text: "Input"
        }

        VolumeSlider {
            width: parent.width
            value: Audio.micVolume / Audio.maxVolume
            muted: Audio.micMuted
            icon: Audio.micIcon
            readout: Audio.micMuted ? "off" : Audio.micPercent + "%"
            onRequested: value => Audio.setMicVolume(value * Audio.maxVolume)
            onMuteToggled: Audio.toggleMicMute()
        }

        AudioDeviceSelector {
            width: parent.width
            devices: Audio.inputs
            current: Audio.source
            expanded: root.openSection === "input"
            onToggleRequested: root.toggle("input")
            onSelected: node => Audio.setInput(node)
        }

        // ---- Per-application mixer ------------------------------------------
        // Only present while something is actually producing audio, so the page
        // stays short when nothing is playing.
        Divider {
            width: parent.width
            visible: Audio.streams.length > 0
        }

        SectionLabel {
            text: "Apps"
            visible: Audio.streams.length > 0
        }

        Repeater {
            model: Audio.streams

            delegate: VolumeSlider {
                required property var modelData

                width: column.width
                label: Audio.streamName(modelData)
                value: (modelData?.audio?.volume ?? 0) / Audio.maxVolume
                muted: modelData?.audio?.muted ?? false
                readout: muted ? "off" : Audio.streamPercent(modelData) + "%"
                onRequested: v => Audio.setStreamVolume(modelData, v * Audio.maxVolume)
                onMuteToggled: Audio.toggleStreamMute(modelData)
            }
        }
    }
}
