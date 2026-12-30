import QtQuick
import QtQuick.Layouts
import "../../Config"

// Shown in file mode ("/query") while there are no results yet: says what to
// type instead of leaving an empty row.
RowLayout {
    id: rowRoot

    required property var entry
    required property bool selected

    anchors.fill: parent
    anchors.leftMargin: 14
    anchors.rightMargin: 14
    spacing: 12

    LauncherIconBadge {
        size: 34
        color: Qt.rgba(0.984, 0.749, 0.141, 0.12)
        glyph: "󰍉"
        glyphColor: "#FBBF24"
    }

    LauncherRowText {
        title: (rowRoot.entry.query ?? "").trim() === "" ? "Search files and folders" : "No matching files"
        titleColor: Theme.fgDim
        titleSize: 13
        subtitle: (rowRoot.entry.query ?? "").trim() === "" ? "Type after / to search your home folder" : rowRoot.entry.query
    }
}
