pragma ComponentBehavior: Bound

import QtQuick
import "../../Config"

// One entry of the launcher result list: a section header or a selectable
// row whose content is chosen by `modelData.kind`.
Item {
    id: delegateRoot

    required property var modelData
    required property int index
    required property bool isSelected
    // 0..1 entrance progress (staggered intro on open); 1 when idle.
    property real intro: 1

    // Row clicked (generic rows and the window row body).
    signal clicked()

    readonly property bool isHeader: modelData.isHeader
    readonly property string kind: modelData.kind

    height: {
        if (isHeader) return 32;
        if (kind === "calc") return 64;
        if (kind === "cmd" || kind === "web") return 58;
        return 54;
    }

    opacity: intro
    transform: Translate { y: (1 - delegateRoot.intro) * 8 }

    Loader {
        active: delegateRoot.isHeader
        anchors.fill: parent
        sourceComponent: LauncherSectionHeader {
            title: delegateRoot.modelData.title
            count: delegateRoot.modelData.count
        }
    }

    Loader {
        active: !delegateRoot.isHeader
        anchors.fill: parent
        anchors.leftMargin: 8
        anchors.rightMargin: 8

        sourceComponent: Rectangle {
            id: rowBg
            radius: 12
            // The selected look is drawn by the list's sliding highlight.
            color: (!delegateRoot.isSelected && rowMouse.containsMouse) ? Theme.hover : "transparent"

            Behavior on color {
                ColorAnimation { duration: Theme.durSnappy }
            }

            MouseArea {
                id: rowMouse
                anchors.fill: parent
                enabled: delegateRoot.kind !== "window"
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: delegateRoot.clicked()
            }

            Loader {
                anchors.fill: parent
                z: delegateRoot.kind === "window" ? 2 : 0
                sourceComponent: {
                    switch (delegateRoot.kind) {
                    case "calc": return calcRow;
                    case "window": return windowRow;
                    case "app": return appRow;
                    case "cmd":
                    case "web": return promptRow;
                    case "file": return fileRow;
                    case "file_hint": return fileHintRow;
                    case "shortcut": return shortcutRow;
                    case "system": return systemRow;
                    case "theme": return themeRow;
                    default: return null;
                    }
                }
            }
        }
    }

    Component {
        id: calcRow
        ResultCalcRow { entry: delegateRoot.modelData.data; selected: delegateRoot.isSelected }
    }
    Component {
        id: windowRow
        ResultWindowRow {
            entry: delegateRoot.modelData.data
            selected: delegateRoot.isSelected
            onClicked: delegateRoot.clicked()
        }
    }
    Component {
        id: appRow
        ResultAppRow { entry: delegateRoot.modelData.data; selected: delegateRoot.isSelected }
    }
    Component {
        id: promptRow
        ResultPromptRow { entry: delegateRoot.modelData.data; selected: delegateRoot.isSelected; kind: delegateRoot.kind }
    }
    Component {
        id: fileRow
        ResultFileRow { entry: delegateRoot.modelData.data; selected: delegateRoot.isSelected }
    }
    Component {
        id: fileHintRow
        ResultFileHintRow { entry: delegateRoot.modelData.data; selected: delegateRoot.isSelected }
    }
    Component {
        id: shortcutRow
        ResultShortcutRow { entry: delegateRoot.modelData.data; selected: delegateRoot.isSelected }
    }
    Component {
        id: systemRow
        ResultSystemRow { entry: delegateRoot.modelData.data; selected: delegateRoot.isSelected }
    }
    Component {
        id: themeRow
        ResultThemeRow { entry: delegateRoot.modelData.data; selected: delegateRoot.isSelected }
    }
}
