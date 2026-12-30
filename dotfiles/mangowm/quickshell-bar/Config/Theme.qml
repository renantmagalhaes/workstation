pragma Singleton

import QtQuick
import Quickshell

Singleton {
    id: root

    // ---- Palette -----------------------------------------------------------
    // Composed from the selected entry in Palettes plus the blur preference.
    // Nothing here is hardcoded so a new scheme needs no changes outside
    // Palettes.qml.
    readonly property var palette: Palettes.byId(Settings.theme)

    // Palette entries are hex strings. Assigning them to a `color` property is
    // what converts them; Qt.alpha() needs a real colour, not a string.
    readonly property color baseBg: palette.bg
    readonly property color baseBorder: palette.border

    readonly property color fg: palette.fg
    readonly property color fgDim: palette.fgDim
    readonly property color fgFaint: palette.fgFaint
    readonly property color accent: palette.accent

    // Background alpha is the whole difference between the solid and blurred
    // looks: with blur on, the compositor's backdrop blur shows through the
    // translucency; with it off the pill reads as a solid cutout.
    readonly property color islandBg: Qt.alpha(baseBg, Settings.blur ? palette.blurAlpha : palette.solidAlpha)
    readonly property color islandBorder: Qt.alpha(baseBorder, palette.borderAlpha)

    // Interaction states are derived from the foreground so they land correctly
    // on every scheme instead of assuming a black background.
    readonly property color hover: Qt.alpha(fg, 0.10)
    readonly property color pressed: Qt.alpha(fg, 0.18)
    readonly property color tint: Qt.alpha(fg, 0.07)
    readonly property color highlight: Qt.alpha(fg, 0.15)

    readonly property color urgent: palette.urgent
    readonly property color good: palette.good
    readonly property color warn: palette.warn

    // Workspace dot states
    readonly property color wsEmpty: palette.wsEmpty
    readonly property color wsOccupied: palette.wsOccupied
    readonly property color wsActive: palette.accent

    // Readable ink for text sitting on an accent-filled shape.
    readonly property color onAccent: foregroundFor(accent)

    function foregroundFor(candidate) {
        const luminance = 0.2126 * candidate.r + 0.7152 * candidate.g + 0.0722 * candidate.b;
        return luminance > 0.53 ? "#12121A" : "#FFFFFF";
    }

    // ---- Metrics -----------------------------------------------------------
    readonly property int islandHeight: 34

    // Squircle corners, not a pill: well short of islandHeight/2 so the shape
    // reads as "between a square and a rounded corner". `squircleExponent` is
    // the superellipse power -- 2 would be a plain circular round-rect.
    readonly property int islandRadius: 12
    readonly property real squircleExponent: 4.0

    // Radius for small inner chips (hover backgrounds, tray slots), kept in the
    // same family rather than fully round.
    readonly property int chipRadius: 9
    readonly property int islandPadH: 8      // inner padding, left/right
    readonly property int topMargin: 6       // gap between screen edge and pill
    readonly property int sectionSpacing: 4

    readonly property int capsulePadH: 10


    readonly property int panelRadius: 20
    readonly property int panelPad: 14

    // The panel is detached from the pill and points back at whichever chip
    // opened it, so it reads as a popover rather than part of the bar.
    readonly property int panelGap: 8
    readonly property int tailHeight: 8
    readonly property int tailWidth: 24

    // Popover sizes. Heights are floors: pages that report their own
    // implicitHeight (volume, media, system, control) size the panel
    // themselves, so their floor is 0; the rest are fixed-size pages.
    readonly property int calendarWidth: 316
    readonly property int calendarHeight: 340
    readonly property int volumePageWidth: 384
    readonly property int volumePageHeight: 0
    readonly property int mediaPageWidth: 390
    readonly property int mediaPageHeight: 0
    readonly property int systemPageWidth: 410
    readonly property int systemPageHeight: 0
    readonly property int controlPageWidth: 384
    readonly property int controlPageHeight: 0
    readonly property int sessionPageWidth: 286
    readonly property int sessionPageHeight: 86
    readonly property int notificationPageWidth: 380
    readonly property int notificationPageHeight: 380

    // ---- Type --------------------------------------------------------------
    // Two families on purpose. Text is set in a UI sans -- a monospace coding
    // face is hard to read at bar sizes -- while every icon in the bar is a
    // Nerd Font glyph and has to stay on a font that actually contains them.
    readonly property string fontFamily: "Adwaita Sans"
    readonly property string iconFamily: "CaskaydiaCove Nerd Font"

    readonly property int fontSize: 13
    readonly property int fontSizeSmall: 11
    readonly property int iconSize: 14

    // ---- Motion ------------------------------------------------------------
    // One vocabulary for every animation in the bar. Entering motion decelerates
    // (Out*) and leaving motion accelerates (In*). Using a decelerating curve
    // to dismiss something, or overshooting on the way out, is most of what
    // makes UI motion feel "off".
    //
    // Reduced motion (Appearance > Motion) scales every duration to zero, so
    // anything built on these tokens respects it for free. Ambient loops
    // (equalisers, pulses) should check `reduceMotion` and stop.
    readonly property bool reduceMotion: Settings.reduceMotion
    readonly property real motionScale: reduceMotion ? 0 : 1

    readonly property int durSnappy: 160 * motionScale     // hovers, colours, small fades
    readonly property int durNormal: 260 * motionScale     // in-place resizes and morphs
    readonly property int durIsland: 380 * motionScale     // pill width changes
    readonly property int durSlow: 420 * motionScale       // full-screen surfaces fading in

    readonly property int durPanelOpen: 520 * motionScale
    readonly property int durPanelClose: 280 * motionScale
    readonly property int durMorph: 400 * motionScale
    // Delay between consecutive items arriving in a list or grid.
    readonly property int durStagger: 22 * motionScale

    // Pill width: a long, soft deceleration. It used to overshoot, which made
    // the pill wobble every time the window title changed length.
    readonly property int easeIsland: Easing.OutQuint

    // Cubic-bezier curves, used as
    //   easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.curveX
    // Open: a brisk but not abrupt start (initial slope ~3, so the first
    // frames don't jump), a ~2% overshoot and a long, soft settle.
    readonly property var curveOpen: [0.3, 0.9, 0.35, 1.05, 1.0, 1.0]
    // Small press feedback keeps the old, springier curve -- it's tiny and
    // short enough that the snap reads as tactile.
    readonly property var curveSpring: [0.22, 1.18, 0.36, 1.0, 1.0, 1.0]
    // Close: an accelerating pull, starting gently enough to read as
    // deliberate and finishing fast into the chip.
    readonly property var curveClose: [0.3, 0.0, 0.8, 0.15, 1.0, 1.0]
    // Morphs (switching page, a list opening inside a page): emphasised
    // deceleration -- most of the travel happens in the first third.
    readonly property var curveMorph: [0.05, 0.7, 0.1, 1.0, 1.0, 1.0]

    // The lamp effect: how far the bottom of the panel leads the top as it
    // pours out of the chip (0 = a plain vertical grow, ~0.7 = very liquid).
    readonly property real genieLag: 0.55
    // Mouth never narrower than this, so it reads as pouring from the chip
    // rather than squeezing through a pinhole.
    readonly property int genieMinMouth: 44
}
