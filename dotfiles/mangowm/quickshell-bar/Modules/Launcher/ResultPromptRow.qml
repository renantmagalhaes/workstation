import QtQuick
import QtQuick.Layouts
import "../../Config"

// Single-row prompt results: shell command (">"/"$") and web search ("?").
RowLayout {
    id: rowRoot

    required property var entry
    required property bool selected
    // "cmd" or "web"
    required property string kind

    readonly property bool isCmd: kind === "cmd"
    readonly property color tint: isCmd ? "#34D399" : "#60A5FA"

    anchors.fill: parent
    anchors.leftMargin: 14
    anchors.rightMargin: 14
    spacing: 12

    LauncherIconBadge {
        size: 36
        color: rowRoot.isCmd ? Qt.rgba(0.204, 0.827, 0.600, 0.15) : Qt.rgba(0.376, 0.647, 0.980, 0.15)
        border.width: 1
        border.color: rowRoot.isCmd ? Qt.rgba(0.204, 0.827, 0.600, 0.3) : Qt.rgba(0.376, 0.647, 0.980, 0.3)
        glyph: rowRoot.isCmd ? "󰞌" : "󰍉"
        glyphColor: rowRoot.tint
    }

    LauncherRowText {
        title: rowRoot.isCmd
            ? (rowRoot.entry.cmd ? "$ " + rowRoot.entry.cmd : "Type command to run...")
            : (rowRoot.entry.query ? "Search web for \"" + rowRoot.entry.query + "\"" : "Search the web...")
        titleColor: rowRoot.tint
        titleFamily: rowRoot.isCmd ? "monospace" : Theme.fontFamily
        titleSize: rowRoot.isCmd ? 15 : 14
        titleWeight: Font.Bold
        subtitle: rowRoot.isCmd
            ? "↵ Enter to run detached  •  ⇧+↵ in Kitty terminal"
            : "Open with DuckDuckGo in default browser"
    }
}
