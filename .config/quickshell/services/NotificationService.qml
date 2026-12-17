pragma Singleton
import Quickshell.Services.Notifications
import QtQuick
import "../modules/common"

// Wraps QuickShell's NotificationServer — becomes the system notification daemon.
// Make sure no other daemon (mako, dunst) is running alongside qs.
//
// `model` is what is on screen as a toast right now. `history` is everything
// received since boot, as plain snapshots that outlive their toast. It is kept
// in $XDG_RUNTIME_DIR, so it survives a shell reload or restart and starts
// empty after a reboot.
QtObject {
    id: root

    // Live notifications (NotificationServer.trackedNotifications)
    readonly property var model: server.trackedNotifications

    // Newest first: [{key, id, app, summary, body, urgency, time}]
    //   urgency: "low" | "normal" | "critical"     time: ms since epoch
    property var history: []
    readonly property int historyLimit: 500

    // History entries that arrived since it was last looked at
    readonly property int unread: {
        let n = 0
        for (const e of history) {
            if (e.time <= _seen) break
            n++
        }
        return n
    }

    property double _seen:   0          // time of the last markRead()
    property bool   _loaded: false      // history file has been read

    function markRead() {
        if (unread === 0) return
        _seen = Date.now()
        _save()
    }

    // Empty the history and dismiss whatever is still on screen
    function clearAll() {
        for (const notif of server.trackedNotifications.values.slice())
            notif.dismiss()
        history = []
        _save()
    }

    // Drop one history entry
    function forget(key) {
        history = history.filter(e => e.key !== key)
        _save()
    }

    function _same(a, b) {
        return a.id === b.id && a.app === b.app && a.summary === b.summary && a.body === b.body
    }

    function _record(notif) {
        const now = Date.now()
        const entry = {
            key:     now + "-" + notif.id,
            id:      notif.id,
            app:     notif.appName || "",
            summary: notif.summary || "",
            body:    notif.body    || "",
            urgency: notif.urgency === NotificationUrgency.Critical ? "critical"
                   : notif.urgency === NotificationUrgency.Low      ? "low" : "normal",
            time:    now
        }
        // Notifications still on screen are announced again after a reload
        if (history.some(e => _same(e, entry))) return
        history = [entry].concat(history).slice(0, historyLimit)
        _save()
    }

    function _save() { if (_loaded) saveTimer.restart() }

    property var _impl: Item {

        NotificationServer {
            id: server
            keepOnReload: true
            actionsSupported: true

            onNotification: (notif) => {
                notif.tracked = true
                root._record(notif)
            }
        }

        DataFile {
            id: store
            name: "notifications.json"
            ephemeral: true
            onLoaded: text => {
                let saved = {}
                try {
                    saved = JSON.parse(text.trim() || "{}")
                } catch (e) {
                    console.warn("NotificationService: failed to parse the history file:", e)
                }
                const old = Array.isArray(saved.entries) ? saved.entries : []
                // Anything that arrived before the file was read goes on top
                const fresh = root.history.filter(e => !old.some(o => root._same(o, e)))
                root._seen   = saved.seen || 0
                root.history = fresh.concat(old).slice(0, root.historyLimit)
                root._loaded = true
                if (fresh.length > 0) root._save()
            }
        }

        // Several notifications in a row become one write
        Timer {
            id: saveTimer
            interval: 400
            onTriggered: store.write(JSON.stringify({ seen: root._seen, entries: root.history }))
        }
    }
}
