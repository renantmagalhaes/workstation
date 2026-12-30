import QtQuick
import "../../Config"

// Bottom key-hint bar of the launcher.
Item {
    id: footer

    required property string mode
    required property string kind
    required property int windowCount
    required property int shortcutCount

    height: 36

    Row {
        anchors.left: parent.left
        anchors.leftMargin: 18
        anchors.verticalCenter: parent.verticalCenter
        spacing: 14

        LauncherKeyHint { keys: "↑↓"; label: "Navigate" }
        LauncherKeyHint { keys: "↵"; capPixelSize: 11; label: "Open / Focus" }
        LauncherKeyHint {
            visible: footer.mode === "windows" || footer.mode === "all" || footer.kind === "cmd"
            keys: "⇧+↵"
            capWidth: 36
            label: footer.kind === "cmd" ? "Terminal" : "New App"
        }
        LauncherKeyHint { keys: "Tab"; capWidth: 26; label: "Mode" }
        LauncherKeyHint {
            visible: footer.mode === "windows"
            keys: "⇧+Del"
            capWidth: 44
            label: "Close Window"
        }
        LauncherKeyHint { keys: "Esc"; capWidth: 24; label: "Dismiss" }
    }

    // Right side mode badge
    Text {
        anchors.right: parent.right
        anchors.rightMargin: 18
        anchors.verticalCenter: parent.verticalCenter
        text: {
            if (footer.mode === "shortcuts") return footer.shortcutCount + " shortcuts";
            if (footer.mode === "windows") return footer.windowCount + " windows";
            return "Spotlight Launcher";
        }
        color: Theme.fgFaint
        font.family: Theme.fontFamily
        font.pixelSize: 11
    }
}
