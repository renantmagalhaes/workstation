pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Wayland
import "../Config"

PanelWindow {
    id: win

    required property var modelData
    screen: modelData

    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    // Stay mapped until the exit animation has finished; input passes
    // through while closing so the fading card never eats a click.
    visible: LauncherManager.open || cardContainer.opacity > 0
    mask: LauncherManager.open ? null : passThrough

    Region { id: passThrough }

    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "quickshell-launcher"
    WlrLayershell.keyboardFocus: (LauncherManager.open && (LauncherManager.activeMonitorName === monName)) ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    readonly property string monName: win.screen?.name ?? "DP-1"
    readonly property bool isTargetMonitor: LauncherManager.activeMonitorName === monName

    // Transparent backdrop for click-to-dismiss.
    // Kept fully transparent (no fill color) so compositor blur is ONLY sampled
    // and applied directly under the launcher card, leaving surrounding desktop windows crisp.
    MouseArea {
        anchors.fill: parent
        enabled: LauncherManager.open
        onClicked: LauncherManager.closeLauncher()
    }

    // Centered Spotlight card on active monitor
    Item {
        id: cardContainer
        anchors.horizontalCenter: parent.horizontalCenter
        y: Math.round(parent.height * 0.18)
        width: panel.width
        height: panel.implicitHeight
        visible: win.isTargetMonitor

        // Entrance: scale up from 95 % with a slight overshoot while fading in.
        // Exit: quicker, accelerating shrink + fade back to the same spot.
        readonly property bool shown: LauncherManager.open
        scale: shown ? 1.0 : 0.95
        opacity: shown ? 1.0 : 0.0

        Behavior on scale {
            NumberAnimation {
                duration: cardContainer.shown ? Theme.durSlow : Theme.durSnappy
                easing.type: Easing.BezierSpline
                easing.bezierCurve: cardContainer.shown ? Theme.curveOpen : Theme.curveClose
            }
        }

        Behavior on opacity {
            NumberAnimation {
                duration: cardContainer.shown ? Theme.durNormal : Theme.durSnappy
                easing.type: Easing.BezierSpline
                easing.bezierCurve: cardContainer.shown ? Theme.curveMorph : Theme.curveClose
            }
        }

        MouseArea {
            anchors.fill: parent
            // Swallows clicks on card background so backdrop dismiss is not triggered
        }

        LauncherPanel {
            id: panel
        }
    }
}
