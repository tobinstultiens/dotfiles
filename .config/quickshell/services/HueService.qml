pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick

// Philips Hue via the bridge's local API (v1 over HTTPS, self-signed cert → curl -k).
// Credentials live in data/hue.json ({ip, key}) — runtime data, never `config add`ed.
QtObject {
    id: root

    // "loading" | "unconfigured" | "searching" | "needsLink" | "pairing" | "ready"
    property string status:    "loading"
    property string error:     ""
    property string bridgeIp:  ""
    property string apiKey:    ""
    property bool   reachable: true     // did the last poll get an answer?

    // Stable lists — only reassigned when membership changes, so Repeaters
    // built on them keep their delegates (and slider drags) across polls.
    property var roomInfo: []           // [{id, name, lightIds: [id]}]
    // Volatile state — reassigned on every poll / optimistic update.
    property var roomState: ({})        // id → {on, onCount, count, reachable, bri, dimmable}
    property var lights:    ({})        // id → {id, name, on, bri (0..1), reachable, dimmable}

    property var scenes:    ({})        // roomId → [{id, name}], stable like roomInfo
    // Last scene recalled from here, per room. The v1 API can't say which
    // scene is active, so this is cleared again on any manual change.
    property var lastScene: ({})        // roomId → sceneId

    readonly property int roomsOn: {
        var n = 0
        for (var i = 0; i < roomInfo.length; i++)
            if (roomState[roomInfo[i].id] && roomState[roomInfo[i].id].on) n++
        return n
    }
    readonly property bool anyOn: roomsOn > 0

    // Number of visible UIs (bar popup, sidebar). Polls fast while > 0.
    property int activeUsers: 0
    onActiveUsersChanged: if (activeUsers > 0) { refresh(); refreshScenes() }
    onStatusChanged: if (status === "ready") refreshScenes()

    property string _sceneBuf:   ""
    property string _sceneStBuf: ""
    property var    _sceneStates: ({})  // sceneId → {lightId: {on, bri (0..1)}}
    property var    _sceneStamps: ({})  // sceneId → lastupdated of the cached states
    property var    _sceneWanted: []    // [{id, stamp}] being fetched right now
    property var    _sceneAgain: null   // {roomId, sceneId} waiting for its repeat

    property string _cfgBuf:    ""
    property string _fetchBuf:  ""
    property string _findBuf:   ""
    property string _pairBuf:   ""
    property int    _pairTries: 0
    property var    _queue:     []      // pending [{path, body}]
    property double _holdUntil: 0       // ignore poll results until then (ms epoch)

    // ── Public API ───────────────────────────────────────────────────────

    function refresh() {
        if (status === "ready" && !fetchProc.running) fetchProc.running = true
    }

    function refreshScenes() {
        if (status === "ready" && !sceneProc.running) sceneProc.running = true
    }

    function recallScene(roomId, sceneId) {
        // Show what the scene will do right away instead of waiting for the
        // bridge to report it back a few seconds later.
        var target = _sceneStates[sceneId]
        if (target) {
            var L = Object.assign({}, lights)
            for (var lid in target)
                if (L[lid] && L[lid].reachable) L[lid] = Object.assign({}, L[lid], target[lid])
            lights = L
            _rebuild()
        } else {
            _patchRoom(roomId, { on: true })
        }
        var m = Object.assign({}, lastScene)
        m[roomId] = sceneId
        lastScene = m
        _send("groups/" + roomId + "/action", { scene: sceneId })
        // A scene recall is one unacknowledged broadcast, so a light with a
        // weak link can miss it. Repeating it is harmless and catches most misses.
        _sceneAgain = { roomId: roomId, sceneId: sceneId }
        sceneRepeatTimer.restart()
    }

    function _forgetScene(roomId) {
        if (lastScene[roomId] === undefined) return
        var m = Object.assign({}, lastScene)
        delete m[roomId]
        lastScene = m
        if (_sceneAgain && _sceneAgain.roomId === roomId) _sceneAgain = null
    }

    function discover() {
        if (findProc.running) return
        error  = ""
        status = "searching"
        findProc.running = true
    }

    // Keeps retrying for ~30s so there is time to walk over and press the button.
    function pair() {
        if (status !== "needsLink") return
        error      = ""
        _pairTries = 0
        status     = "pairing"
        pairProc.running = true
    }

    function cancelPair() {
        if (status === "pairing") status = "needsLink"
    }

    function setAllOn(on) {
        var L = Object.assign({}, lights)
        for (var id in L) if (L[id].reachable) L[id] = Object.assign({}, L[id], { on: on })
        lights = L
        _rebuild()
        lastScene   = ({})
        _sceneAgain = null
        _sendMany(Object.keys(lights), "groups/0/action", { on: on })
    }

    function setRoomOn(roomId, on) {
        _forgetScene(roomId)
        _patchRoom(roomId, { on: on })
        _sendMany(_roomLights(roomId), "groups/" + roomId + "/action", { on: on })
    }

    // v: 0..1
    function setRoomBri(roomId, v) {
        _forgetScene(roomId)
        _patchRoom(roomId, { on: true, bri: v })
        _sendMany(_roomLights(roomId), "groups/" + roomId + "/action", { on: true, bri: _toBri(v) })
    }

    function setLightOn(lightId, on) {
        _forgetLightScene(lightId)
        _patchLight(lightId, { on: on })
        _send("lights/" + lightId + "/state", { on: on })
    }

    function setLightBri(lightId, v) {
        _forgetLightScene(lightId)
        _patchLight(lightId, { on: true, bri: v })
        _send("lights/" + lightId + "/state", { on: true, bri: _toBri(v) })
    }

    // ── Internals ────────────────────────────────────────────────────────

    function _forgetLightScene(lightId) {
        for (var i = 0; i < roomInfo.length; i++)
            if (roomInfo[i].lightIds.indexOf(lightId) !== -1) _forgetScene(roomInfo[i].id)
    }

    function _roomLights(roomId) {
        for (var i = 0; i < roomInfo.length; i++)
            if (roomInfo[i].id === roomId) return roomInfo[i].lightIds
        return []
    }

    // Group commands go out as a single unacknowledged Zigbee broadcast, which a
    // light with a weak link can simply miss. Commands to one light are
    // acknowledged and retried by the bridge, so for a handful of lights address
    // each one directly and only fall back to the group for bigger sets.
    function _sendMany(lightIds, groupPath, body) {
        if (lightIds.length === 0 || lightIds.length > 4) { _send(groupPath, body); return }
        for (var i = 0; i < lightIds.length; i++) {
            var l = lights[lightIds[i]]
            var b = (body.bri !== undefined && l && !l.dimmable) ? { on: body.on } : body
            _send("lights/" + lightIds[i] + "/state", b)
        }
    }

    function _toBri(v) { return Math.max(1, Math.min(254, Math.round(v * 254))) }

    function _patchLight(lightId, patch) {
        if (!lights[lightId]) return
        var L = Object.assign({}, lights)
        L[lightId] = Object.assign({}, L[lightId], patch)
        lights = L
        _rebuild()
    }

    function _patchRoom(roomId, patch) {
        var L = Object.assign({}, lights)
        for (var i = 0; i < roomInfo.length; i++) {
            if (roomInfo[i].id !== roomId) continue
            var ids = roomInfo[i].lightIds
            for (var j = 0; j < ids.length; j++) {
                var l = L[ids[j]]
                if (!l || !l.reachable) continue
                // Brightness only applies to dimmable lights
                var p = (patch.bri !== undefined && !l.dimmable) ? { on: patch.on } : patch
                L[ids[j]] = Object.assign({}, l, p)
            }
        }
        lights = L
        _rebuild()
    }

    // Derive per-room state from the individual lights.
    function _rebuild() {
        var S = {}
        for (var i = 0; i < roomInfo.length; i++) {
            var r = roomInfo[i]
            var count = 0, avail = 0, onCount = 0, briSum = 0, briN = 0, dimmable = false
            for (var j = 0; j < r.lightIds.length; j++) {
                var l = lights[r.lightIds[j]]
                if (!l) continue
                count++
                if (l.dimmable) dimmable = true
                if (!l.reachable) continue
                avail++
                if (!l.on) continue
                onCount++
                if (l.dimmable) { briSum += l.bri; briN++ }
            }
            S[r.id] = {
                on: onCount > 0, onCount: onCount, count: count,
                reachable: avail > 0, dimmable: dimmable,
                bri: briN > 0 ? briSum / briN : (onCount > 0 ? 1 : 0)
            }
        }
        roomState = S
    }

    // Queue a PUT. A newer command for the same target replaces a waiting one,
    // so dragging a slider never builds up a backlog.
    function _send(path, body) {
        if (status !== "ready") return
        var q = _queue.slice()
        var item = { path: path, body: JSON.stringify(body) }
        var replaced = false
        for (var i = 0; i < q.length; i++)
            if (q[i].path === path) { q[i] = item; replaced = true; break }
        if (!replaced) q.push(item)
        _queue = q
        // The bridge needs a moment before it reports the new state; until
        // then keep showing the optimistic one.
        _holdUntil = Date.now() + 2000
        settleTimer.restart()
        _pump()
    }

    function _pump() {
        if (cmdProc.running || _queue.length === 0) return
        var q = _queue.slice()
        var item = q.shift()
        _queue = q
        cmdProc.command = ["curl", "-sk", "--max-time", "4", "-o", "/dev/null",
                           "-X", "PUT", "-d", item.body,
                           "https://" + bridgeIp + "/api/" + apiKey + "/" + item.path]
        cmdProc.running = true
    }

    function _applyFetch(raw) {
        var lines = raw.split("\n").filter(l => l.trim().length > 0)
        if (lines.length < 2) { reachable = false; return }

        var g, l
        try { g = JSON.parse(lines[0]); l = JSON.parse(lines[1]) }
        catch (e) { reachable = false; return }
        reachable = true

        // The bridge answers errors as [{error: {type, description}}]
        if (Array.isArray(g) || Array.isArray(l)) {
            var err = (Array.isArray(g) ? g : l)[0]
            if (err && err.error && err.error.type === 1) {   // unauthorized user
                apiKey = ""
                status = "needsLink"
                error  = "The bridge no longer accepts this key — pair again"
                _save()
            }
            return
        }

        // A command went out while this poll was in flight — its data is stale
        if (Date.now() < _holdUntil || cmdProc.running || _queue.length > 0) return

        var L = {}
        for (var id in l) {
            var st = l[id].state || {}
            L[id] = {
                id: id,
                name: l[id].name || ("Light " + id),
                on: st.on === true,
                bri: st.bri !== undefined ? st.bri / 254 : 1,
                reachable: st.reachable !== false,
                dimmable: st.bri !== undefined
            }
        }

        var pick = type => {
            var out = []
            for (var gid in g) {
                if (g[gid].type !== type) continue
                var ids = (g[gid].lights || []).filter(x => L[x] !== undefined)
                if (ids.length > 0) out.push({ id: gid, name: g[gid].name || type, lightIds: ids })
            }
            return out.sort((a, b) => a.name.localeCompare(b.name))
        }
        var info = pick("Room")
        if (info.length === 0) info = pick("Zone")
        if (info.length === 0 && Object.keys(L).length > 0)   // no rooms set up at all
            info = [{ id: "0", name: "Lights", lightIds: Object.keys(L) }]

        if (JSON.stringify(info) !== JSON.stringify(roomInfo)) roomInfo = info
        lights = L
        _rebuild()
    }

    function _save() {
        saveProc.command = ["python3", "-c",
            "import sys,os,pathlib; p=pathlib.Path.home()/'.config/quickshell/data/hue.json'; " +
            "p.parent.mkdir(parents=True,exist_ok=True); p.write_text(sys.argv[1]); os.chmod(p,0o600)",
            JSON.stringify({ ip: bridgeIp, key: apiKey })]
        saveProc.running = true
    }

    property var _impl: Item {

        // Fast while a Hue UI is on screen, slow otherwise (bar pill only)
        Timer {
            interval: root.activeUsers > 0 ? 3000 : 30000
            running: root.status === "ready"
            repeat: true
            triggeredOnStart: true
            onTriggered: root.refresh()
        }

        // Re-read real state once the bridge has settled after a command
        Timer {
            id: settleTimer
            interval: 2200
            onTriggered: root.refresh()
        }

        Timer {
            id: sceneRepeatTimer
            interval: 1500
            onTriggered: {
                var s = root._sceneAgain
                root._sceneAgain = null
                if (s) root._send("groups/" + s.roomId + "/action", { scene: s.sceneId })
            }
        }

        Timer {
            id: pairRetryTimer
            interval: 2000
            onTriggered: if (root.status === "pairing") pairProc.running = true
        }

        Process {
            id: loadProc
            command: ["bash", "-c", "cat ~/.config/quickshell/data/hue.json 2>/dev/null || echo '{}'"]
            stdout: SplitParser { onRead: line => { root._cfgBuf += line } }
            onExited: {
                var c = {}
                try { c = JSON.parse(root._cfgBuf.trim() || "{}") } catch (e) {}
                root._cfgBuf  = ""
                root.bridgeIp = c.ip  || ""
                root.apiKey   = c.key || ""
                root.status   = root.bridgeIp === "" ? "unconfigured"
                              : root.apiKey   === "" ? "needsLink"
                              : "ready"
            }
        }

        Process { id: saveProc }

        // Groups and lights in one go: two JSON documents, one per line.
        Process {
            id: fetchProc
            command: ["bash", "-c",
                "curl -sk --max-time 4 \"https://$1/api/$2/groups\"; echo; " +
                "curl -sk --max-time 4 \"https://$1/api/$2/lights\"; echo",
                "_", root.bridgeIp, root.apiKey]
            stdout: SplitParser { onRead: line => { root._fetchBuf += line + "\n" } }
            onExited: {
                var raw = root._fetchBuf
                root._fetchBuf = ""
                if (root.status === "ready") root._applyFetch(raw)
            }
        }

        // Scenes rarely change: fetched when a Hue UI opens, not on every poll.
        Process {
            id: sceneProc
            command: ["bash", "-c", "curl -sk --max-time 4 \"https://$1/api/$2/scenes\"",
                      "_", root.bridgeIp, root.apiKey]
            stdout: SplitParser { onRead: line => { root._sceneBuf += line } }
            onExited: {
                var raw = root._sceneBuf
                root._sceneBuf = ""
                var s
                try { s = JSON.parse(raw) } catch (e) { return }
                if (!s || Array.isArray(s)) return
                var M = {}
                for (var id in s) {
                    // Room scenes only; recycle:true ones are app-internal helpers
                    if (s[id].type !== "GroupScene" || !s[id].group || s[id].recycle === true) continue
                    if (!M[s[id].group]) M[s[id].group] = []
                    M[s[id].group].push({ id: id, name: s[id].name || "Scene" })
                }
                for (var gid in M) M[gid].sort((a, b) => a.name.localeCompare(b.name))
                if (JSON.stringify(M) !== JSON.stringify(root.scenes)) root.scenes = M

                // The list doesn't say what a scene does to each light; fetch
                // that per scene, but only for new or edited ones.
                var want = []
                for (var g2 in M)
                    for (var i = 0; i < M[g2].length; i++) {
                        var sid = M[g2][i].id
                        var stamp = s[sid].lastupdated || ""
                        if (root._sceneStamps[sid] !== stamp) want.push({ id: sid, stamp: stamp })
                    }
                if (want.length === 0 || sceneStateProc.running) return
                root._sceneWanted = want
                sceneStateProc.command = ["bash", "-c",
                    "ip=$1; key=$2; shift 2; for id in \"$@\"; do " +
                    "curl -sk --max-time 3 \"https://$ip/api/$key/scenes/$id\"; echo; done",
                    "_", root.bridgeIp, root.apiKey].concat(want.map(w => w.id))
                sceneStateProc.running = true
            }
        }

        // One JSON document per line, in the order of _sceneWanted.
        Process {
            id: sceneStateProc
            stdout: SplitParser { onRead: line => { root._sceneStBuf += line + "\n" } }
            onExited: {
                var lines = root._sceneStBuf.split("\n")
                root._sceneStBuf = ""
                var want   = root._sceneWanted
                var states = Object.assign({}, root._sceneStates)
                var stamps = Object.assign({}, root._sceneStamps)
                for (var i = 0; i < want.length && i < lines.length; i++) {
                    var d
                    try { d = JSON.parse(lines[i]) } catch (e) { continue }
                    if (!d || !d.lightstates) continue
                    var t = {}
                    for (var lid in d.lightstates) {
                        var ls = d.lightstates[lid]
                        t[lid] = { on: ls.on !== false }
                        if (ls.bri !== undefined) t[lid].bri = ls.bri / 254
                    }
                    states[want[i].id] = t
                    stamps[want[i].id] = want[i].stamp
                }
                root._sceneStates = states
                root._sceneStamps = stamps
            }
        }

        Process {
            id: cmdProc
            onExited: root._pump()
        }

        // Find the bridge: ask every known LAN neighbour for the unauthenticated
        // /config document; fall back to Philips' discovery endpoint.
        Process {
            id: findProc
            command: ["bash", "-c",
                "for ip in $(ip -4 neigh 2>/dev/null | awk '{print $1}'); do " +
                "  ( curl -sk --max-time 2 \"https://$ip/api/0/config\" 2>/dev/null | grep -q bridgeid && echo \"$ip\" ) & " +
                "done; wait; " +
                "curl -s --max-time 5 https://discovery.meethue.com 2>/dev/null " +
                "  | grep -o '\"internalipaddress\":\"[0-9.]*\"' | grep -o '[0-9][0-9.]*' || true"]
            stdout: SplitParser { onRead: line => { root._findBuf += line.trim() + "\n" } }
            onExited: {
                var ips = root._findBuf.split("\n").filter(l => /^[0-9.]+$/.test(l))
                root._findBuf = ""
                if (ips.length === 0) {
                    root.status = root.bridgeIp === "" ? "unconfigured"
                                : root.apiKey   === "" ? "needsLink" : "ready"
                    root.error  = "No Hue Bridge found on this network"
                    return
                }
                root.bridgeIp = ips[0]
                root.status   = root.apiKey === "" ? "needsLink" : "ready"
                root._save()
            }
        }

        Process {
            id: pairProc
            command: ["curl", "-sk", "--max-time", "5", "-X", "POST",
                      "-d", "{\"devicetype\":\"quickshell#desktop\"}",
                      "https://" + root.bridgeIp + "/api"]
            stdout: SplitParser { onRead: line => { root._pairBuf += line } }
            onExited: {
                var res = null
                try { res = JSON.parse(root._pairBuf)[0] } catch (e) {}
                root._pairBuf = ""
                if (root.status !== "pairing") return        // cancelled meanwhile

                if (res && res.success && res.success.username) {
                    root.apiKey = res.success.username
                    root.error  = ""
                    root.status = "ready"
                    root._save()
                    return
                }
                // type 101 = link button not pressed yet → keep waiting
                if (++root._pairTries < 15) { pairRetryTimer.restart(); return }
                root.status = "needsLink"
                root.error  = res && res.error && res.error.type === 101
                              ? "Link button wasn't pressed in time"
                              : "Couldn't reach the bridge"
            }
        }
    }

    Component.onCompleted: loadProc.running = true
}
