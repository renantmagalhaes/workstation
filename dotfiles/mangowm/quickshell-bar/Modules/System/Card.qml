import QtQuick
import "../../Config"

// Tinted, hairline-bordered surface used for every block on the system page.
Rectangle {
    radius: Theme.chipRadius + 2
    color: Theme.tint
    border.width: 1
    border.color: Theme.islandBorder
}
