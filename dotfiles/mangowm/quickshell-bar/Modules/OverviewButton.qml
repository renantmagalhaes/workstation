import QtQuick
import "../Config"
import "../Widgets"

// Overview (task view) button. Lit while the overview is open.
BarButton {
    glyph: "󱂬"
    active: OverviewManager.open
    hotColor: OverviewManager.open ? Theme.accent : Theme.fg
}
