import QtQuick
import QtQuick.Layouts
import "../../Config"

// Window search pill below the workspace strip. Text is two-way bound to
// OverviewManager.searchQuery; navigation keys are forwarded as signals.
Rectangle {
    id: bar

    // Number of windows currently shown (for the badge and Enter).
    required property int matchCount

    signal queryEdited()
    signal cleared()
    signal step(int delta)
    signal activateRequested()

    readonly property bool engaged: searchInput.activeFocus || OverviewManager.isSearching

    function focusEnd(): void {
        searchInput.forceActiveFocus();
        searchInput.cursorPosition = searchInput.text.length;
    }
    function appendText(t: string): void {
        searchInput.forceActiveFocus();
        // Write the query, not the field: assigning `text` would break the
        // field's binding to searchQuery, and later query changes made by
        // the overview's own key handling (Esc, Backspace) would stop showing.
        OverviewManager.searchQuery += t;
        bar.queryEdited();
        searchInput.cursorPosition = searchInput.text.length;
    }
    function clear(): void { OverviewManager.searchQuery = ""; }

    height: 44
    radius: 22

    color: engaged ? Qt.rgba(0.06, 0.08, 0.14, 0.96) : Qt.rgba(0.06, 0.08, 0.14, 0.75)
    border.width: engaged ? 1.5 : 1
    border.color: engaged ? "#00E5FF" : Qt.rgba(1, 1, 1, 0.18)

    Behavior on border.color { ColorAnimation { duration: Theme.durSnappy } }
    Behavior on color { ColorAnimation { duration: Theme.durSnappy } }

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: 16
        anchors.rightMargin: 14
        spacing: 10

        Text {
            text: "🔍"
            font.pixelSize: 14
            color: bar.engaged ? "#00E5FF" : Qt.rgba(1, 1, 1, 0.45)
        }

        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true

            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: "Search open windows..."
                font.family: "Inter, sans-serif"
                font.pixelSize: 14
                color: Qt.rgba(1, 1, 1, 0.35)
                visible: searchInput.text.length === 0
            }

            TextInput {
                id: searchInput
                anchors.fill: parent
                verticalAlignment: TextInput.AlignVCenter
                font.family: "Inter, sans-serif"
                font.pixelSize: 14
                font.weight: Font.Medium
                color: "#FFFFFF"
                selectionColor: "#00E5FF"
                selectedTextColor: "#000000"
                selectByMouse: true
                clip: true

                text: OverviewManager.searchQuery
                onTextChanged: {
                    if (OverviewManager.searchQuery !== text) {
                        OverviewManager.searchQuery = text;
                        bar.queryEdited();
                    }
                }

                Keys.onPressed: event => {
                    const k = event.key;

                    if (k === Qt.Key_Escape) {
                        if (OverviewManager.dragged !== null) {
                            OverviewManager.clearDrag();
                        } else if (text.length > 0) {
                            // Through the query, never `text = ...`: that
                            // would break the field's binding to it.
                            OverviewManager.searchQuery = "";
                            bar.queryEdited();
                        } else {
                            OverviewManager.closeOverview();
                        }
                        event.accepted = true;
                    } else if ((k === Qt.Key_Return || k === Qt.Key_Enter) && bar.matchCount > 0) {
                        bar.activateRequested();
                        event.accepted = true;
                    } else if (k === Qt.Key_Up) {
                        bar.step(-1);
                        event.accepted = true;
                    } else if (k === Qt.Key_Down || k === Qt.Key_Tab) {
                        bar.step(1);
                        event.accepted = true;
                    } else if (k === Qt.Key_Right && cursorPosition >= text.length) {
                        bar.step(1);
                        event.accepted = true;
                    } else if (k === Qt.Key_Left && cursorPosition <= 0) {
                        bar.step(-1);
                        event.accepted = true;
                    }
                }
            }
        }

        // Results count badge (when searching)
        Rectangle {
            visible: OverviewManager.isSearching
            height: 22
            width: matchText.implicitWidth + 14
            radius: 11
            color: bar.matchCount > 0 ? Qt.rgba(0, 0.9, 1, 0.15) : Qt.rgba(1, 0.4, 0.4, 0.18)
            border.width: 1
            border.color: bar.matchCount > 0 ? Qt.rgba(0, 0.9, 1, 0.4) : Qt.rgba(1, 0.4, 0.4, 0.5)

            Text {
                id: matchText
                anchors.centerIn: parent
                text: bar.matchCount + (bar.matchCount === 1 ? " match" : " matches")
                font.family: "Inter, sans-serif"
                font.pixelSize: 11
                font.bold: true
                color: bar.matchCount > 0 ? "#78FFB4" : "#FF7878"
            }
        }

        // Clear button
        Rectangle {
            visible: OverviewManager.isSearching
            width: 22
            height: 22
            radius: 11
            color: clearMouse.containsMouse ? Qt.rgba(1, 1, 1, 0.20) : Qt.rgba(1, 1, 1, 0.08)

            Text {
                anchors.centerIn: parent
                text: "✕"
                font.pixelSize: 11
                font.bold: true
                color: clearMouse.containsMouse ? "#FFFFFF" : Qt.rgba(1, 1, 1, 0.6)
            }

            MouseArea {
                id: clearMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    OverviewManager.searchQuery = "";
                    bar.cleared();
                }
            }
        }
    }
}
