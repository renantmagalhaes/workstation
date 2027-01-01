pragma ComponentBehavior: Bound

import QtQuick
import "../../Config"

// Scrollable launcher results with a sliding selection highlight, a staggered
// entrance on open and an empty state.
Item {
    id: list

    required property var items
    required property var selectableIndices
    required property int currentSelectable
    required property string mode
    required property int maxVisibleHeight

    // A row was clicked; `modelIndex` indexes `items`.
    signal rowClicked(int modelIndex)

    readonly property int currentModelIndex: selectableIndices.length > 0 ? (selectableIndices[currentSelectable] ?? -1) : -1
    onCurrentModelIndexChanged: listView.syncSelection()

    function positionAt(modelIndex: int): void {
        listView.positionViewAtIndex(modelIndex, ListView.Contain);
    }

    // ---- Staggered entrance ------------------------------------------------
    // One clock drives every row, so rows recreated mid-intro (the model
    // refreshes right after opening) pick up where the others are.
    readonly property int introCount: 12
    readonly property int introSpan: introCount * Theme.durStagger + Theme.durNormal
    property real introClock: introSpan

    function playIntro(): void {
        introAnim.stop();
        introClock = 0;
        introAnim.start();
    }

    // Eased 0..1 progress for the row at `index` (quintic ease-out, close to
    // Theme.curveMorph).
    function introProgress(index: int): real {
        if (index >= introCount || Theme.durNormal <= 0) return 1;
        const t = Math.max(0, Math.min(1, (introClock - index * Theme.durStagger) / Theme.durNormal));
        return 1 - Math.pow(1 - t, 5);
    }

    NumberAnimation {
        id: introAnim
        target: list
        property: "introClock"
        from: 0
        to: list.introSpan
        duration: list.introSpan
    }

    height: items.length === 0 ? 120 : Math.min(listView.contentHeight, maxVisibleHeight)
    clip: true

    Behavior on height {
        NumberAnimation { duration: Theme.durNormal; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.curveMorph }
    }

    ListView {
        id: listView
        anchors.fill: parent
        model: list.items
        spacing: 2
        boundsBehavior: Flickable.StopAtBounds
        topMargin: 6
        bottomMargin: 6
        // Replacing the model resets ListView to row zero, often a section header.
        // Restore the selection even when the first selectable index stays the same.
        function syncSelection(): void {
            currentIndex = list.currentModelIndex;
        }
        onModelChanged: syncSelection()

        // Selection highlight slides between rows instead of cross-fading.
        highlightFollowsCurrentItem: false
        highlight: Rectangle {
            id: highlight
            readonly property Item target: listView.currentItem
            x: 8
            width: listView.width - 16
            y: target ? target.y : 0
            height: target ? target.height : 0
            visible: target !== null && list.currentModelIndex >= 0
            opacity: list.introProgress(list.currentModelIndex)
            radius: 12
            color: Qt.rgba(255, 255, 255, 0.12)
            border.width: 1
            border.color: Qt.rgba(255, 255, 255, 0.25)

            Behavior on y {
                NumberAnimation { duration: Theme.durNormal; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.curveMorph }
            }
            Behavior on height {
                NumberAnimation { duration: Theme.durNormal; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.curveMorph }
            }

            // Accent indicator pill
            Rectangle {
                anchors.left: parent.left
                anchors.leftMargin: 3
                anchors.verticalCenter: parent.verticalCenter
                width: 3
                height: 22
                radius: 1.5
                color: Theme.accent
            }
        }

        delegate: LauncherResultDelegate {
            width: listView.width
            isSelected: !isHeader && index === list.currentModelIndex
            intro: list.introProgress(index)
            onClicked: list.rowClicked(index)
        }
    }

    // Empty state
    Item {
        anchors.centerIn: parent
        visible: list.items.length === 0
        width: parent.width
        height: 80

        Column {
            anchors.centerIn: parent
            spacing: 8

            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: "󰅖"
                font.family: Theme.iconFamily
                renderType: Text.QtRendering
                font.pixelSize: 26
                color: Qt.rgba(255, 255, 255, 0.25)
            }

            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: {
                    if (list.mode === "shortcuts") return "No matching shortcuts found";
                    if (list.mode === "windows") return "No open windows matching query";
                    return "No results found for \"" + LauncherManager.searchQuery + "\"";
                }
                color: Theme.fgDim
                font.family: Theme.fontFamily
                font.pixelSize: 13
            }
        }
    }
}
