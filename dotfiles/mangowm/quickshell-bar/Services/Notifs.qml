pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Services.Notifications
import "../Config"

// Native freedesktop notification server using Quickshell.Services.Notifications.
// Replaces Mako with full in-process notification dispatching, rich card details,
// toast popups, actions, and real-time state tracking.
Singleton {
    id: root

    property var list: []
    readonly property int count: list.length
    readonly property bool hasUnread: count > 0

    property int popupVersion: 0
    readonly property var popups: {
        popupVersion;
        return list.filter(n => n && n.popup);
    }

    readonly property int defaultTimeoutMs: 8000
    readonly property int minTimeoutMs: 6000

    property bool dnd: false
    readonly property string icon: dnd ? "󰂛" : count > 0 ? "󰂚" : "󰂜"

    property var latestNotif: null
    property bool notifyAlertActive: false

    Timer {
        id: alertTimer
        interval: 4000
        onTriggered: {
            root.notifyAlertActive = false;
            root.latestNotif = null;
        }
    }

    function removeItem(item) {
        if (!item || root.list.indexOf(item) === -1) return;
        item.popup = false;
        root.list = root.list.filter(n => n !== item);
        root.popupVersion++;
        if (root.latestNotif === item) {
            root.notifyAlertActive = false;
            root.latestNotif = null;
        }
        item.destroy();
    }

    function dismissAll() {
        for (const item of root.list.slice()) {
            item.popup = false;
            item.dismiss();
        }
        root.list = [];
        root.popupVersion++;
        root.notifyAlertActive = false;
        root.latestNotif = null;
    }

    function toggleDnd() {
        root.dnd = !root.dnd;
        if (root.dnd) {
            for (const item of root.list) {
                item.hide();
            }
            root.popupVersion++;
            root.notifyAlertActive = false;
            root.latestNotif = null;
        }
    }

    NotificationServer {
        id: server

        keepOnReload: false
        actionsSupported: true
        bodyHyperlinksSupported: true
        bodyImagesSupported: true
        bodyMarkupSupported: true
        imageSupported: true
        persistenceSupported: true

        onNotification: notif => {
            notif.tracked = true;

            const nId = notif.id ? String(notif.id) : ("n_" + Date.now() + "_" + Math.floor(Math.random() * 1000));

            // Replace existing notification with the same ID if already in list
            const existing = root.list.find(n => n.notifId === nId);
            if (existing) {
                root.list = root.list.filter(n => n !== existing);
                existing.destroy();
            }

            // Popup duration: default when the app doesn't ask, never shorter than
            // the floor (apps often request 3-5s, too quick to read and click),
            // and critical notifications stay until dismissed (0 = no auto-hide).
            const requested = (notif.expireTimeout && notif.expireTimeout > 0) ? notif.expireTimeout : root.defaultTimeoutMs;
            const timeout = (notif.urgency === NotificationUrgency.Critical) ? 0 : Math.max(requested, root.minTimeoutMs);

            const item = notifComp.createObject(root, {
                rawNotif: notif,
                notifId: nId,
                summary: notif.summary ?? "",
                body: notif.body ?? "",
                appName: notif.appName && notif.appName.length > 0 ? notif.appName : "System",
                desktopEntry: notif.desktopEntry ?? "",
                appIcon: notif.appIcon ?? "",
                image: notif.image ?? "",
                urgency: notif.urgency ?? 1,
                timeoutMs: timeout,
                popup: !root.dnd,
                time: new Date(),
                actions: (notif.actions ?? []).map(a => ({
                    identifier: a.identifier,
                    text: a.text,
                    invoke: () => a.invoke()
                }))
            });

            root.list = [item, ...root.list];
            root.popupVersion++;

            if (!root.dnd) {
                root.latestNotif = item;
                root.notifyAlertActive = true;
                alertTimer.restart();
            }
        }
    }

    Component {
        id: notifComp

        QtObject {
            id: item

            property var rawNotif
            property string notifId: ""
            property string summary: ""
            property string body: ""
            property string appName: ""
            property string appIcon: ""
            property string desktopEntry: ""
            property string image: ""
            property int urgency: 1
            property var actions: []
            property date time: new Date()
            property string timeStr: "Just now"

            property bool popup: false
            property bool hovered: false
            property int timeoutMs: 8000

            // True once the underlying server notification has been closed --
            // by us, by the app (CloseNotification), or by Quickshell itself
            // when a non-resident notification's action is invoked. Quickshell
            // keeps a closed Notification alive (retained) for a moment, and
            // any further dismiss()/expire()/invoke() on it logs "Cannot close
            // destroyed notification", so every call into rawNotif checks this.
            property bool rawClosed: false

            // A toast is animating out. `popup` stays true until the exit
            // animation has finished so the toast is not yanked mid-motion;
            // the toast binds its collapse to this flag and both use the same
            // Theme.durNormal timing (0 under reduced motion).
            property bool leaving: false
            property bool leaveRemoves: false

            onPopupChanged: root.popupVersion++

            readonly property Timer popupTimer: Timer {
                interval: item.timeoutMs > 0 ? item.timeoutMs : 8000
                running: item.popup && !item.leaving && !item.hovered && item.timeoutMs > 0
                onTriggered: item.hide()
            }

            readonly property Timer leaveTimer: Timer {
                interval: Theme.durNormal
                onTriggered: {
                    if (item.leaveRemoves) {
                        item.dismiss();
                    } else {
                        item.popup = false;
                        item.leaving = false;
                    }
                }
            }

            // Animate the toast away but keep the notification in the centre.
            function hide() {
                if (!item.popup || item.leaving) return;
                item.leaving = true;
                item.leaveRemoves = false;
                leaveTimer.restart();
            }

            // Animate the toast away (if one is showing), then remove the
            // notification entirely.
            function requestDismiss() {
                if (!item.popup) {
                    item.dismiss();
                    return;
                }
                item.leaveRemoves = true;
                if (item.leaving) return;   // already collapsing; it will now remove
                item.leaving = true;
                leaveTimer.restart();
            }

            // Kept for compatibility with older callers.
            function dismissPopup() {
                item.hide();
            }

            readonly property Timer ageTimer: Timer {
                interval: 20000
                running: true
                repeat: true
                onTriggered: item.updateAge()
            }

            function updateAge() {
                const diff = Date.now() - item.time.getTime();
                const mins = Math.floor(diff / 60000);
                if (mins < 1) {
                    item.timeStr = "Just now";
                } else if (mins < 60) {
                    item.timeStr = mins + "m ago";
                } else {
                    const hrs = Math.floor(mins / 60);
                    if (hrs < 24) {
                        item.timeStr = hrs + "h ago";
                    } else {
                        const days = Math.floor(hrs / 24);
                        item.timeStr = days + "d ago";
                    }
                }
            }

            function dismiss() {
                item.popup = false;
                leaveTimer.stop();
                const raw = item.rawNotif;
                if (raw && !item.rawClosed) {
                    // Mark first: dismiss() emits closed() synchronously.
                    item.rawClosed = true;
                    try {
                        raw.dismiss();
                    } catch (e) {}
                }
                root.removeItem(item);
            }

            function invokeAction(identifier) {
                if (!item.rawClosed && actions) {
                    for (let i = 0; i < actions.length; i++) {
                        if (actions[i].identifier === identifier) {
                            // Quickshell closes a non-resident notification
                            // itself when one of its actions is invoked.
                            const resident = item.rawNotif?.resident ?? false;
                            try {
                                actions[i].invoke();
                            } catch (e) {}
                            if (!resident) item.rawClosed = true;
                            break;
                        }
                    }
                }
                requestDismiss();
            }

            readonly property Connections _conn: Connections {
                target: item.rawNotif
                function onClosed() {
                    item.rawClosed = true;
                    // Closed by the app or by an invoked action: let a visible
                    // toast animate out before the entry goes away.
                    if (item.popup) item.requestDismiss();
                    else root.removeItem(item);
                }
            }
        }
    }
}
