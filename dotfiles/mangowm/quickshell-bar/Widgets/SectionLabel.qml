import QtQuick
import "../Config"

// Small uppercase heading used to group rows inside a popover.
Text {
    color: Theme.fgFaint
    font.family: Theme.fontFamily
    renderType: Text.QtRendering
    font.pixelSize: Theme.fontSizeSmall - 2
    font.weight: Font.DemiBold
    font.letterSpacing: 1
    font.capitalization: Font.AllUppercase
}
