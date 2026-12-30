import QtQuick
import "../Config"
import "../Services"
import "../Widgets"

// Opens the control centre. Tints when something is deliberately held in a
// non-default state, so an active do-not-disturb or idle inhibit is visible
// without opening the page.
BarButton {
    readonly property bool holding: Control.keepAwake || Control.dnd

    glyph: "󰒓"
    idleColor: holding ? Theme.good : Theme.fgDim
    hotColor: holding ? Theme.good : Theme.fg
}
