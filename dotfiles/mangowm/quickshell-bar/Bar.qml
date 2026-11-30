import QtQuick
import Quickshell
import Quickshell.Wayland
import "Config"
import "Services"
import "Modules"

// One island per monitor.
//
// The surface covers the whole output and is fully transparent; `mask` narrows
// input down to just the visible pill, so everything else stays click-through.
// When a page opens the mask widens to the entire output, and the dismiss area
// underneath the island picks up any click that misses the panel.
//
// This used to be two surfaces, with a separate full-screen catcher. That
// cannot work here: the island has to sit on the Top layer (mango draws a
// fullscreen client above Top but below Overlay, which is what lets a
// maximised window cover the bar), and two surfaces on the *same* layer cannot
// be reliably ordered -- the catcher maps later than the island, so it always
// ended up on top and swallowed clicks meant for the panel. Inside one window,
// declaration order settles it for good.
Scope {
    id: root

    required property var modelData
    readonly property var _notifInit: Notifs

    // "" when collapsed, otherwise the name of the open page.
    property string page: ""
    readonly property bool expanded: page !== ""

    onPageChanged: {
        if (page !== "control" && Control.wifiPromptOpen) {
            Control.closeWifiPrompt();
        }
    }

    Connections {
        target: LauncherManager
        function onOpenChanged() { if (LauncherManager.open) root.page = ""; }
    }
    Connections {
        target: OverviewManager
        function onOpenChanged() { if (OverviewManager.open) root.page = ""; }
    }
    Connections {
        target: WallpaperManager
        function onOpenChanged() { if (WallpaperManager.open) root.page = ""; }
    }
    Connections {
        target: DeadKeysManager
        function onOpenChanged() { if (DeadKeysManager.open) root.page = ""; }
    }

    PanelWindow {
        id: barWindow

        screen: root.modelData
        color: "transparent"

        WlrLayershell.layer: WlrLayer.Top
        WlrLayershell.namespace: "quickshell-island"
        WlrLayershell.keyboardFocus: (root.page === "control" && Control.wifiPromptOpen)
            ? WlrKeyboardFocus.Exclusive
            : WlrKeyboardFocus.None

        anchors {
            top: true
            left: true
            right: true
        }

        implicitHeight: root.modelData.height

        // Reserve only the collapsed pill's strip. The surface being full
        // height does not widen the reservation, so windows keep their
        // geometry whether or not a page is open.
        exclusionMode: ExclusionMode.Normal
        // Reserve exactly as far as the pill actually reaches. Adding padding
        // here double-counts: mango applies its own outer gap (gappov) on top
        // of the reserved strip, so any extra made the gap under the bar wider
        // than the gap at every other screen edge.
        exclusiveZone: Theme.topMargin + Theme.islandHeight

        // Protocol-level idle inhibit (zwp_idle_inhibit_manager_v1). It must be
        // attached to a real mapped window, which is why it lives here rather
        // than in the service that owns the flag.
        IdleInhibitor {
            window: barWindow
            enabled: Control.keepAwake
        }

        mask: Region {
            // Collapsed: only the pill is clickable. Expanded: the whole
            // output, so a click anywhere lands either on the panel or on the
            // dismiss area below it.
            item: root.expanded ? null : island.pillItem
            width: root.expanded ? barWindow.width : 0
            height: root.expanded ? barWindow.height : 0
        }

        // Declared before the island, so the island and its panel sit above it
        // and take their own clicks first.
        MouseArea {
            anchors.fill: parent
            enabled: root.expanded
            acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
            onPressed: root.page = ""
        }

        Island {
            id: island

            monitorName: root.modelData.name
            page: root.page
            onRequestToggle: name => root.page = root.page === name ? "" : name

            anchors.horizontalCenter: parent.horizontalCenter
            y: Theme.topMargin
        }
    }

    NotificationToasts {
        screen: root.modelData
    }

    EdgeTriggers {
        screen: root.modelData
    }
}
