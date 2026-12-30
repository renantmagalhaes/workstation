import QtQuick
import "Config"
import "Modules"
import "Widgets"
import "Services"

// The island: a squircle pill, plus a detached popover panel that points back
// at whichever chip opened it.
//
// Motion model
// ------------
// `page` is what the user asked for; `shownPage` is what the panel is actually
// rendering. They differ only while closing: `shownPage` holds on to the old
// page until the close animation has finished, so the panel shrinks back into
// the same chip it came out of, with its content intact, instead of snapping
// to the pill's centre and going blank.
//
// Open and close are a single `progress` value (0..1). While it animates the
// panel is drawn through a lamp-style shader (shaders/genie.vert) that pours
// it out of the chip and pulls it back in; once settled it is the plain item
// again, so text stays crisp and nothing renders offscreen at rest. Switching page while open is a *morph*: width,
// tail and anchor ease to the new chip while the content crossfades. Height
// changes inside a page (a list opening) ease as long as the panel is visible.
Item {
    id: root

    required property string monitorName

    // Input, owned by PopoutManager. Never assign it from in here.
    property string page: ""
    readonly property bool expanded: page !== ""

    signal requestToggle(string name)
    signal requestClose

    readonly property Item pillItem: pill
    readonly property Item panelItem: panel

    // ---- Page registry -----------------------------------------------------
    // One table instead of a switch per property. `height` is a floor: pages
    // that report a taller implicitHeight (lists opening) grow past it.
    readonly property var pages: ({
        calendar: { width: Theme.calendarWidth, height: Theme.calendarHeight, component: calendarPage, slot: clockSlot },
        volume: { width: Theme.volumePageWidth, height: Theme.volumePageHeight, component: volumePage, slot: volumeSlot },
        media: { width: Theme.mediaPageWidth, height: Theme.mediaPageHeight, component: mediaPage, slot: mediaSlot },
        system: { width: Theme.systemPageWidth, height: Theme.systemPageHeight, component: systemPage, slot: statusSlot },
        control: { width: Theme.controlPageWidth, height: Theme.controlPageHeight, component: controlPage, slot: controlSlot },
        session: { width: Theme.sessionPageWidth, height: Theme.sessionPageHeight, component: sessionPage, slot: powerSlot },
        notifications: { width: Theme.notificationPageWidth, height: Theme.notificationPageHeight, component: notificationPage, slot: notifSlot }
    })

    property string shownPage: ""
    readonly property var shown: pages[shownPage] ?? null
    readonly property bool panelVisible: shownPage !== ""

    // Latched so the panel keeps its size through the close animation.
    property real panelW: Theme.calendarWidth
    property real panelMinH: Theme.calendarHeight

    readonly property real contentHeight: Math.max(panelMinH, pageLoader.item?.implicitHeight ?? 0)

    // True for the length of a page-to-page morph; gates the geometry
    // Behaviors so the panel never visibly travels on a fresh open, and never
    // chases the anchor while the row relayouts under an open panel.
    property bool morphing: false

    Timer {
        id: morphTimer
        interval: Theme.durMorph + 40
        onTriggered: root.morphing = false
    }

    onPageChanged: {
        if (page === "") {
            openAnim.stop();
            closeAnim.start();
            return;
        }

        const entry = pages[page];
        if (!entry) return;

        closeAnim.stop();
        const fresh = panel.progress <= 0;
        if (shownPage !== "" && shownPage !== page && !fresh) {
            morphing = true;
            morphTimer.restart();
        }
        panelW = entry.width;
        panelMinH = entry.height;
        shownPage = page;
        if (fresh) contentIn.restart();
        if (panel.progress < 1) openAnim.start();
    }

    // ---- Hover preload -----------------------------------------------------
    // Resting on a chip builds its page in the background (asynchronously, so
    // the hover itself never stutters). Clicking then reuses that instance:
    // the pour starts with the content already there instead of paying for
    // page construction on the first frame. Dropped again if you move on.
    readonly property string hoverPage: {
        for (const name in pages) {
            if (pages[name].slot?.hovered) return name;
        }
        return "";
    }
    property string preloadPage: ""
    readonly property string loadedPage: shownPage !== "" ? shownPage : preloadPage

    onHoverPageChanged: {
        if (hoverPage !== "") {
            preloadDrop.stop();
            preloadDelay.restart();
        } else {
            preloadDelay.stop();
            preloadDrop.restart();
        }
    }

    Timer {
        id: preloadDelay
        interval: 90
        onTriggered: root.preloadPage = root.hoverPage
    }

    Timer {
        id: preloadDrop
        interval: 1500
        onTriggered: if (root.hoverPage === "") root.preloadPage = ""
    }

    // ---- Content entrance --------------------------------------------------
    // On a fresh open the content rises a few pixels into place just behind
    // the pour, so the shape leads and the content settles into it.
    property real contentShift: 0

    SequentialAnimation {
        id: contentIn

        ScriptAction {
            script: {
                pageLoader.opacity = 0;
                root.contentShift = 8;
            }
        }
        PauseAnimation {
            duration: Theme.durPanelOpen * 0.15
        }
        ParallelAnimation {
            NumberAnimation {
                target: pageLoader
                property: "opacity"
                to: 1
                duration: Theme.durNormal
                easing.type: Easing.OutQuad
            }
            NumberAnimation {
                target: root
                property: "contentShift"
                to: 0
                duration: Theme.durMorph
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Theme.curveMorph
            }
        }
    }

    // Centre of the chip that owns the panel, in island coordinates. Pure
    // bindings on slot geometry, so it follows the row live as chips come and
    // go -- no mapToItem() tracking tricks needed.
    readonly property real anchorCenterX: {
        const slot = shown?.slot;
        if (!slot) return pill.width / 2;
        return pill.x + collapsedRow.x + slot.x + slot.contentCenter;
    }

    implicitWidth: pill.width
    implicitHeight: pill.height

    // ---- The pill ----------------------------------------------------------
    Item {
        id: pill

        // 0 = normal row, 1 = volume OSD. The row's own width is followed
        // exactly; only the swap between the two layouts is animated here.
        property real osdMix: Audio.osdActive && !root.panelVisible ? 1 : 0
        property real heightBounce: 0

        Behavior on osdMix {
            NumberAnimation {
                duration: Theme.durIsland
                easing.type: Theme.easeIsland
            }
        }

        x: 0
        y: 0
        width: collapsedRow.implicitWidth + (osdRow.implicitWidth - collapsedRow.implicitWidth) * osdMix + Theme.islandPadH * 2
        height: Theme.islandHeight + heightBounce
        clip: osdMix > 0 && osdMix < 1

        SequentialAnimation {
            id: pillBounceAnim
            ParallelAnimation {
                NumberAnimation {
                    target: pill
                    property: "heightBounce"
                    to: 4
                    duration: 90
                    easing.type: Easing.OutQuad
                }
                NumberAnimation {
                    target: osdIconText
                    property: "scale"
                    to: 1.25
                    duration: 90
                    easing.type: Easing.OutBack
                }
            }
            ParallelAnimation {
                NumberAnimation {
                    target: pill
                    property: "heightBounce"
                    to: 0
                    duration: 180
                    easing.type: Easing.OutBack
                    easing.overshoot: 1.4
                }
                NumberAnimation {
                    target: osdIconText
                    property: "scale"
                    to: 1.0
                    duration: 180
                    easing.type: Easing.OutCubic
                }
            }
        }

        Connections {
            target: Audio
            function onOsdActiveChanged() {
                if (Audio.osdActive && !root.panelVisible) pillBounceAnim.restart();
            }
            function onOsdValueChanged() {
                if (Audio.osdActive && !root.panelVisible) pillBounceAnim.restart();
            }
        }

        Squircle {
            anchors.fill: parent
            fillColor: Theme.islandBg
            borderColor: Theme.islandBorder
            borderWidth: 1
            radius: Theme.islandRadius
            exponent: Theme.squircleExponent
        }

        // Faint top highlight -- reads as a lit bevel and keeps the pill from
        // looking like a flat black hole on dark wallpapers.
        Rectangle {
            anchors {
                top: parent.top
                left: parent.left
                right: parent.right
                topMargin: 1
                leftMargin: Theme.islandRadius * 0.8
                rightMargin: Theme.islandRadius * 0.8
            }
            height: 1
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop {
                    position: 0.0
                    color: "transparent"
                }
                GradientStop {
                    position: 0.5
                    color: Theme.highlight
                }
                GradientStop {
                    position: 1.0
                    color: "transparent"
                }
            }
        }

        // Volume / mute HUD
        Row {
            id: osdRow

            anchors.centerIn: parent
            visible: opacity > 0
            opacity: pill.osdMix
            spacing: 10

            Text {
                id: osdIconText
                anchors.verticalCenter: parent.verticalCenter
                text: Audio.osdIcon
                color: Audio.osdMuted ? Theme.urgent : Theme.accent
                font.family: Theme.iconFamily
                renderType: Text.QtRendering
                font.pixelSize: Theme.iconSize + 2
            }

            Rectangle {
                anchors.verticalCenter: parent.verticalCenter
                width: 110
                height: 6
                radius: 3
                color: Theme.wsEmpty

                Rectangle {
                    width: Math.max(0, Math.min(parent.width, parent.width * (Audio.osdValue / Audio.maxVolume)))
                    height: parent.height
                    radius: parent.radius
                    color: Audio.osdMuted ? Theme.fgFaint : Theme.accent

                    Behavior on width {
                        NumberAnimation { duration: Theme.durSnappy; easing.type: Easing.OutCubic }
                    }
                }
            }

            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: Audio.osdMuted ? "Muted" : `${Math.round((Audio.osdValue / Audio.maxVolume) * 100)}%`
                color: Theme.fg
                font.family: Theme.fontFamily
                renderType: Text.QtRendering
                font.pixelSize: Theme.fontSizeSmall
                font.weight: Font.DemiBold
            }
        }

        // Every chip lives in an IslandSlot, which owns its width animation,
        // its fade and its leading separator. Row spacing is zero on purpose:
        // the gaps live inside the slots so they animate with them.
        Row {
            id: collapsedRow

            x: Theme.islandPadH
            height: Theme.islandHeight
            spacing: 0
            visible: opacity > 0
            opacity: 1 - pill.osdMix

            IslandSlot {
                leadingGap: false
                OverviewButton {
                    onActivated: {
                        root.requestClose();
                        Mango.dispatch(`focusmon,${root.monitorName}`);
                        OverviewManager.setActiveMonitor(root.monitorName);
                        OverviewManager.toggle();
                    }
                }
            }

            IslandSlot {
                Workspaces {
                    monitorName: root.monitorName
                }
            }

            // Sits with the workspace dots rather than behind a separator:
            // both are about what is on this tag.
            IslandSlot {
                shown: scrollArrows.present
                ScrollArrows {
                    id: scrollArrows
                    monitorName: root.monitorName
                }
            }

            IslandSlot {
                shown: windowTitle.present
                separator: true
                WindowTitle {
                    id: windowTitle
                }
            }

            IslandSlot {
                id: mediaSlot
                separator: mediaChip.present
                MediaChip {
                    id: mediaChip
                    active: root.page === "media"
                    onActivated: root.requestToggle("media")
                }
            }

            IslandSlot {
                id: clockSlot
                separator: true
                Clock {
                    active: root.page === "calendar"
                    onActivated: root.requestToggle("calendar")
                }
            }

            IslandSlot {
                id: volumeSlot
                separator: true
                Volume {
                    active: root.page === "volume"
                    onActivated: root.requestToggle("volume")
                }
            }

            IslandSlot {
                id: statusSlot
                StatusChip {
                    active: root.page === "system"
                    onActivated: root.requestToggle("system")
                }
            }

            IslandSlot {
                shown: budsChip.present
                separator: true
                BudsChip {
                    id: budsChip
                }
            }

            IslandSlot {
                id: notifSlot
                NotifButton {
                    active: root.page === "notifications"
                    onActivated: root.requestToggle("notifications")
                }
            }

            IslandSlot {
                id: controlSlot
                ControlButton {
                    active: root.page === "control"
                    onActivated: root.requestToggle("control")
                }
            }

            IslandSlot {
                shown: tray.hasItems
                separator: true
                Tray {
                    id: tray
                }
            }

            IslandSlot {
                id: powerSlot
                separator: true
                PowerButton {
                    active: root.page === "session"
                    onActivated: root.requestToggle("session")
                }
            }
        }
    }

    // ---- The detached panel ------------------------------------------------
    NumberAnimation {
        id: openAnim
        target: panel
        property: "progress"
        to: 1
        duration: Theme.durPanelOpen
        easing.type: Easing.BezierSpline
        easing.bezierCurve: Theme.curveOpen
    }

    NumberAnimation {
        id: closeAnim
        target: panel
        property: "progress"
        to: 0
        duration: Theme.durPanelClose
        easing.type: Easing.BezierSpline
        easing.bezierCurve: Theme.curveClose
        onFinished: {
            // A real close always destroys the page, even if the pointer is
            // still resting on its chip: otherwise the preload would keep the
            // closed instance alive (and its state, timers and bindings with
            // it) and the next open would resume where it left off.
            preloadDelay.stop();
            root.preloadPage = "";
            root.shownPage = "";
            root.morphing = false;
        }
    }

    Item {
        id: panel

        // 0 = gone, 1 = fully open. Overshoots slightly past 1 on open.
        property real progress: 0
        // The lamp shader only runs while opening or closing.
        readonly property bool genie: openAnim.running || closeAnim.running

        // Absolute x of the tail tip. Follows the chip directly, and eases
        // across only while morphing between two chips.
        property real tailAbsX: root.anchorCenterX
        Behavior on tailAbsX {
            enabled: root.morphing
            NumberAnimation {
                duration: Theme.durMorph
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Theme.curveMorph
            }
        }

        width: root.panelW
        height: Theme.tailHeight + root.contentHeight

        Behavior on width {
            enabled: root.morphing
            NumberAnimation {
                duration: Theme.durMorph
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Theme.curveMorph
            }
        }
        Behavior on height {
            enabled: panel.progress > 0
            NumberAnimation {
                duration: Theme.durMorph
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Theme.curveMorph
            }
        }

        // Centred on the tail, kept within the pill's span. A panel wider than
        // the pill centres on it instead.
        readonly property real minX: Math.min(0, (pill.width - width) / 2)
        readonly property real maxX: Math.max(pill.width - width, (pill.width - width) / 2)
        x: Math.max(minX, Math.min(maxX, tailAbsX - width / 2))
        y: pill.height + Theme.panelGap

        visible: progress > 0.001
        // The shape change carries the motion; the fade only softens the very
        // start of the pour and the last moment of the pull.
        opacity: Math.max(0, Math.min(1, progress * 2.5))

        // Everything the panel draws. Rendered straight to screen at rest,
        // and through the shader below while `genie` is on.
        Item {
            id: panelVisual
            anchors.fill: parent

            Squircle {
                anchors.fill: parent
                fillColor: Theme.islandBg
                borderColor: Theme.islandBorder
                borderWidth: 1
                radius: Theme.panelRadius
                exponent: Theme.squircleExponent
                tailHeight: Theme.tailHeight
                tailWidth: Theme.tailWidth
                tailX: panel.tailAbsX - panel.x
            }

            // Swallow clicks inside the panel so they don't reach the dismiss area.
            MouseArea {
                anchors.fill: parent
                acceptedButtons: Qt.AllButtons
            }

            // The body clips, so while the panel eases to a new size the content
            // is revealed or trimmed at the edges rather than reflowed every frame.
            Item {
                y: Theme.tailHeight
                width: parent.width
                height: parent.height - Theme.tailHeight
                clip: true

                Loader {
                    id: pageLoader

                    y: root.contentShift
                    width: root.panelW
                    height: root.contentHeight
                    active: root.loadedPage !== ""
                    sourceComponent: root.pages[root.loadedPage]?.component ?? null
                    // Preloads build in the background; once the page is
                    // actually shown this flips to false, which forces an
                    // in-flight load to finish immediately.
                    asynchronous: root.shownPage === ""

                    // Page-to-page morphs crossfade the new content in.
                    onLoaded: if (root.morphing) contentFade.restart()

                    NumberAnimation {
                        id: contentFade
                        target: pageLoader
                        property: "opacity"
                        from: 0
                        to: 1
                        duration: Theme.durNormal
                        easing.type: Easing.OutQuad
                    }
                }
            }
        }

        ShaderEffectSource {
            id: panelTexture

            sourceItem: panel.genie ? panelVisual : null
            hideSource: panel.genie
            live: panel.genie
            visible: false
            smooth: true
        }

        ShaderEffect {
            anchors.fill: parent
            visible: panel.genie
            blending: true
            mesh: GridMesh {
                resolution: Qt.size(1, 64)
            }

            property variant source: panelTexture
            property real progress: panel.progress
            property real anchorX: panel.tailAbsX - panel.x
            property real mouth: Math.min(width, Math.max(Theme.genieMinMouth, root.shown?.slot?.itemWidth ?? 0))
            property real lag: Theme.genieLag
            property real itemW: width
            property real itemH: height

            vertexShader: Qt.resolvedUrl("shaders/genie.vert.qsb")
            fragmentShader: Qt.resolvedUrl("shaders/genie.frag.qsb")
        }

        Component {
            id: calendarPage
            CalendarPage {}
        }

        Component {
            id: volumePage
            VolumePage {}
        }

        Component {
            id: mediaPage
            MediaPage {}
        }

        Component {
            id: systemPage
            SystemPage {}
        }

        Component {
            id: controlPage
            ControlPage {}
        }

        Component {
            id: sessionPage
            SessionPage {}
        }

        Component {
            id: notificationPage
            NotificationPage {}
        }
    }
}
