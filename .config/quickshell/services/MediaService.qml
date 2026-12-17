pragma Singleton
import Quickshell
import Quickshell.Services.Mpris
import QtQuick

// The media sources the bar knows about, and which one it is showing.
//
// A source is either pinned (always listed, and startable while it isn't
// running) or any other player that is on the session bus right now. The pill
// and the popup both follow `current`, so they can never disagree about which
// player the controls belong to.
QtObject {
    id: root

    // Always offered, in this order. `key` is matched against the player's bus
    // name, desktop entry and identity; `command` starts the app.
    readonly property var pinned: [
        { key: "spotify", name: "Spotify", icon: "spotify-client", glyph: "󰓇",
          color: "#1DB954", command: ["spotify"] },
        { key: "feishin", name: "Feishin", icon: "feishin",        glyph: "󰝚",
          color: "#89b4fa", command: ["feishin"] }
    ]

    // [{ key, name, icon, glyph, color, pinned, player }] — pinned first, then
    // the other running players. `player` is null while the app isn't running,
    // `icon` is a file path or "", `color` is "" for players without their own.
    readonly property var sources: {
        const players = Mpris.players.values.filter(p => !root._isProxy(p))
        const taken = []
        const out = []
        for (const def of root.pinned) {
            const p = players.find(pl => taken.indexOf(pl) < 0 && root._matches(pl, def.key))
            if (p) taken.push(p)
            out.push({
                key: def.key, name: def.name, glyph: def.glyph, color: def.color,
                icon: Quickshell.iconPath(def.icon, true),
                pinned: true, player: p ?? null
            })
        }
        for (const p of players) {
            if (taken.indexOf(p) >= 0) continue
            const entry = (p.desktopEntry ? DesktopEntries.byId(p.desktopEntry) : null)
                       ?? (p.identity ? DesktopEntries.heuristicLookup(p.identity) : null)
            out.push({
                key: root.keyOf(p), name: p.identity || (entry ? entry.name : "") || "Player",
                glyph: "󰝚", color: "",
                icon: entry && entry.icon ? Quickshell.iconPath(entry.icon, true) : "",
                pinned: false, player: p
            })
        }
        return out
    }

    // The source the bar shows: the one that was last started or picked, as
    // long as it is still running; otherwise whatever is playing, then
    // whatever is running. null when no player is on the bus.
    readonly property var current: {
        const running = root.sources.filter(s => s.player !== null)
        return running.find(s => s.key === root.activeKey)
            ?? running.find(s => s.player.isPlaying)
            ?? (running.length > 0 ? running[0] : null)
    }
    readonly property MprisPlayer player: current ? current.player : null
    readonly property bool playing: player !== null && player.isPlaying

    property string activeKey: ""
    property var    starting:  []       // keys of sources that were launched and aren't on the bus yet

    function isStarting(key) { return starting.indexOf(key) >= 0 }

    function select(key) { root.activeKey = key }

    // Start a pinned source. Once its player shows up it becomes the current one.
    function launch(key) {
        const src = root.sources.find(s => s.key === key)
        if (src && src.player) { root.select(key); return }
        const def = root.pinned.find(d => d.key === key)
        if (!def || root.isStarting(key)) return
        root.starting = root.starting.concat([key])
        startTimeout.restart()
        Quickshell.execDetached(def.command)
    }

    function keyOf(player) {
        const def = root.pinned.find(d => root._matches(player, d.key))
        return def ? def.key : "mpris:" + player.dbusName
    }

    function _matches(player, key) {
        return [player.dbusName, player.desktopEntry, player.identity]
            .join(" ").toLowerCase().includes(key)
    }

    // playerctld re-exports whichever player was active last; listing it would
    // show that player twice.
    function _isProxy(player) {
        return (player.dbusName || "").toLowerCase().includes("playerctld")
    }

    function _isPinned(key) { return root.pinned.some(d => d.key === key) }

    function _playerAdded(player) {
        if (root._isProxy(player)) return
        const key = root.keyOf(player)
        if (!root.isStarting(key)) return
        root.starting = root.starting.filter(k => k !== key)
        root.activeKey = key
    }

    // Follow the music: a player that starts playing takes over, and when the
    // current one stops while another still plays, that one takes over. A
    // pinned source that is playing keeps the bar when something else (a
    // browser tab, say) starts — pick that one in the popup to switch to it.
    function _playingChanged(player) {
        if (root._isProxy(player)) return
        const key = root.keyOf(player)
        if (player.isPlaying) {
            const cur = root.current
            if (cur && cur.key !== key && cur.pinned && cur.player.isPlaying && !root._isPinned(key)) return
            root.activeKey = key
        } else if (root.current && root.current.key === key) {
            const other = root.sources.find(s => s.player !== null && s.player.isPlaying)
            if (other) root.activeKey = other.key
        }
    }

    property var _impl: Item {
        Instantiator {
            model: Mpris.players
            delegate: QtObject {
                id: watch
                required property MprisPlayer modelData
                property var conn: Connections {
                    target: watch.modelData
                    function onIsPlayingChanged() { root._playingChanged(watch.modelData) }
                }
                Component.onCompleted: root._playerAdded(modelData)
            }
        }

        // Give up on a launch that never produced a player (app missing, crashed, …)
        Timer {
            id: startTimeout
            interval: 30000
            onTriggered: root.starting = []
        }
    }
}
