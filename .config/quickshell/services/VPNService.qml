pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick

QtObject {
    id: root

    // PIA (via piactl daemon)
    property bool   piaConnected: false
    property string piaState:     "Disconnected"  // raw piactl connectionstate
    property string piaRegion:    ""
    property string piaIp:        ""

    // Tailscale (user-space, no sudo)
    property bool   tsConnected: false
    property string tsIp:        ""

    property bool anyConnected: piaConnected || tsConnected

    // In-flight toggles. While busy, `*Target` is the state we are moving
    // towards, so the UI can flip the switch immediately and show a spinner
    // instead of waiting for the next status poll.
    property bool   piaBusy:   false
    property bool   piaTarget: false
    property string piaError:  ""
    property bool   tsBusy:    false
    property bool   tsTarget:  false
    property string tsError:   ""

    readonly property bool anyBusy: piaBusy || tsBusy

    // What a switch should display right now (optimistic while busy)
    readonly property bool piaShown: piaBusy ? piaTarget : piaConnected
    readonly property bool tsShown:  tsBusy  ? tsTarget  : tsConnected

    // Human-readable transition label, "" when settled
    readonly property string piaTransition: {
        if (piaBusy)                       return piaTarget ? "Connecting…" : "Disconnecting…"
        if (piaState === "Connecting")     return "Connecting…"
        if (piaState === "Reconnecting")   return "Reconnecting…"
        if (piaState === "Disconnecting")  return "Disconnecting…"
        return ""
    }
    readonly property string tsTransition:
        tsBusy ? (tsTarget ? "Connecting…" : "Disconnecting…") : ""

    property int _piaTries: 0
    property int _tsTries:  0

    property string _piaBuf:    ""
    property string _piaRgnBuf: ""
    property string _piaIpBuf:  ""
    property string _tsBuf:     ""
    property string _tsErrBuf:  ""

    function piaToggle() {
        if (root.piaBusy) return
        root.piaError  = ""
        root._piaTries = 0
        root.piaTarget = !root.piaConnected
        root.piaBusy   = true
        if (root.piaTarget) piaConnectProc.running = true
        else                piaDisconnectProc.running = true
    }

    function tsToggle() {
        if (root.tsBusy) return
        root.tsError  = ""
        root._tsTries = 0
        root.tsTarget = !root.tsConnected
        root.tsBusy   = true
        if (root.tsTarget) tsUpProc.running = true
        else               tsDownProc.running = true
    }

    // Called after every status poll: ends the busy state once the target is
    // reached, or gives up with an error after `maxTries` polls.
    function _piaSettle() {
        if (!root.piaBusy || piaConnectProc.running || piaDisconnectProc.running) return
        var reached = root.piaTarget ? root.piaState === "Connected"
                                     : root.piaState === "Disconnected"
        if (!reached && ++root._piaTries < 30) return
        if (!reached && root.piaError === "")
            root.piaError = root.piaTarget ? "Couldn't connect" : "Couldn't disconnect"
        root.piaBusy = false
    }

    // Turn a failed `tailscale up/down` into something the user can act on.
    function _tsFail(fallback) {
        var denied = root._tsErrBuf.indexOf("Access denied") !== -1
        root.tsError  = denied ? "Permission denied" : fallback
        root._tsTries = 99
        if (denied)
            Quickshell.execDetached(["notify-send", "-a", "Tailscale", "Tailscale: permission denied",
                "Allow toggling without root by running once:\nsudo tailscale set --operator=$USER"])
        root._tsErrBuf = ""
    }

    function _tsSettle() {
        if (!root.tsBusy || tsUpProc.running || tsDownProc.running) return
        var reached = root.tsConnected === root.tsTarget
        if (!reached && ++root._tsTries < 5) return
        if (!reached && root.tsError === "")
            root.tsError = root.tsTarget ? "Couldn't connect" : "Couldn't disconnect"
        root.tsBusy = false
    }

    property var _impl: Item {

        Timer {
            interval: 10000
            running: true
            repeat: true
            triggeredOnStart: true
            onTriggered: {
                piaCheckProc.running = true
                tsCheckProc.running  = true
            }
        }

        // Poll quickly while a toggle is in flight so the UI settles fast
        Timer {
            interval: 1000
            running: root.anyBusy
            repeat: true
            onTriggered: {
                if (root.piaBusy) piaCheckProc.running = true
                if (root.tsBusy)  tsCheckProc.running  = true
            }
        }

        // Errors are shown in the popup for a moment, then cleared
        Timer {
            interval: 6000
            running: !root.anyBusy && (root.piaError !== "" || root.tsError !== "")
            onTriggered: { root.piaError = ""; root.tsError = "" }
        }

        // PIA: connection state
        Process {
            id: piaCheckProc
            command: ["bash", "-c", "piactl get connectionstate 2>/dev/null || echo Disconnected"]
            stdout: SplitParser { onRead: line => { root._piaBuf += line.trim() } }
            onExited: {
                var state = root._piaBuf.trim()
                root.piaState     = state
                root.piaConnected = state === "Connected"
                root._piaBuf      = ""
                // Fetch region + IP only when connected
                if (root.piaConnected) {
                    piaRegionProc.running = true
                    piaIpProc.running     = true
                } else {
                    root.piaRegion = ""
                    root.piaIp     = ""
                }
                root._piaSettle()
            }
        }

        Process {
            id: piaRegionProc
            command: ["bash", "-c", "piactl get region 2>/dev/null || true"]
            stdout: SplitParser { onRead: line => { root._piaRgnBuf += line.trim() } }
            onExited: { root.piaRegion = root._piaRgnBuf.trim(); root._piaRgnBuf = "" }
        }

        Process {
            id: piaIpProc
            command: ["bash", "-c", "piactl get vpnip 2>/dev/null || true"]
            stdout: SplitParser { onRead: line => { root._piaIpBuf += line.trim() } }
            onExited: { root.piaIp = root._piaIpBuf.trim(); root._piaIpBuf = "" }
        }

        Process {
            id: piaConnectProc
            command: ["piactl", "connect"]
            onExited: (exitCode, exitStatus) => {
                if (exitCode !== 0) { root.piaError = "Couldn't connect"; root._piaTries = 99 }
                piaCheckProc.running = true
            }
        }

        Process {
            id: piaDisconnectProc
            command: ["piactl", "disconnect"]
            onExited: (exitCode, exitStatus) => {
                if (exitCode !== 0) { root.piaError = "Couldn't disconnect"; root._piaTries = 99 }
                else { root.piaConnected = false; root.piaRegion = ""; root.piaIp = "" }
                piaCheckProc.running = true
            }
        }

        // Tailscale
        Process {
            id: tsCheckProc
            command: ["bash", "-c", "tailscale status --json 2>/dev/null || echo '{}'"]
            stdout: SplitParser { onRead: line => { root._tsBuf += line } }
            onExited: {
                try {
                    var s = JSON.parse(root._tsBuf.trim() || "{}")
                    root.tsConnected = s.BackendState === "Running"
                    var self = s.Self
                    root.tsIp = (self && self.TailscaleIPs && self.TailscaleIPs.length > 0)
                                ? self.TailscaleIPs[0] : ""
                } catch(e) {
                    root.tsConnected = false
                    root.tsIp = ""
                }
                root._tsBuf = ""
                root._tsSettle()
            }
        }

        Process {
            id: tsUpProc
            // --timeout: without it `tailscale up` blocks forever when the
            // node needs (re)authentication, leaving the spinner stuck.
            command: ["tailscale", "up", "--timeout=20s"]
            stderr: SplitParser { onRead: line => { root._tsErrBuf += line + "\n" } }
            onExited: (exitCode, exitStatus) => {
                if (exitCode !== 0) root._tsFail("Couldn't connect")
                else root._tsErrBuf = ""
                tsCheckProc.running = true
            }
        }

        Process {
            id: tsDownProc
            command: ["tailscale", "down"]
            stderr: SplitParser { onRead: line => { root._tsErrBuf += line + "\n" } }
            onExited: (exitCode, exitStatus) => {
                if (exitCode !== 0) root._tsFail("Couldn't disconnect")
                else { root.tsConnected = false; root._tsErrBuf = "" }
                tsCheckProc.running = true
            }
        }
    }

    Component.onCompleted: {
        piaCheckProc.running = true
        tsCheckProc.running  = true
    }
}
