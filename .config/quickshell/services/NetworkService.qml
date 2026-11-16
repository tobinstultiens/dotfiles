pragma Singleton
import Quickshell.Io
import QtQuick

// NetworkManager state via nmcli: the current connection (bar pill) and the
// WiFi list + actions (network popup). One instance for all bars.
QtObject {
    id: root

    // Current connection — polled every 15s
    property string connType: "wifi"    // "wifi", "ethernet", "none"
    property string connName: ""        // SSID, or "LAN"
    property string _connBuf: ""


    property var  networks:     []   // [{ssid, signal, secured, active}]
    property bool wifiEnabled:  true
    property bool loading:      false
    property bool scanning:     false
    property bool toggling:     false   // wifi radio on/off in flight
    property string pendingSsid: ""     // network being (dis)connected
    readonly property bool busy: toggling || pendingSsid !== ""
    property string _buf:       ""
    property string _wifiBuf:   ""

    function refresh() {
        loading = true
        wifiStateProc.running = true
    }

    function connect(ssid) {
        if (busy) return
        pendingSsid = ssid
        connectProc.command = ["bash", "-c",
            "nmcli dev wifi connect \"" + ssid.replace(/"/g, '\\"') + "\" 2>/dev/null || true"]
        connectProc.running = true
    }

    function disconnect(ssid) {
        if (busy) return
        pendingSsid = ssid
        disconnectProc.running = true
    }

    function toggleWifi() {
        if (busy) return
        toggling = true
        toggleProc.command = ["nmcli", "radio", "wifi", wifiEnabled ? "off" : "on"]
        toggleProc.running = true
    }

    function rescan() {
        scanning = true
        rescanProc.running = true
    }

    property var _impl: Item {

        // Current connection, for the bar pill
        Timer {
            interval: 15000; running: true; repeat: true; triggeredOnStart: true
            onTriggered: netCheckProc.running = true
        }

        // Uses 'nmcli d' (device state), which is reliable for both ethernet and wifi.
        Process {
            id: netCheckProc
            command: ["bash", "-c",
                "eth=$(nmcli -t -f DEVICE,TYPE,STATE d 2>/dev/null | awk -F: '$2==\"ethernet\"&&$3==\"connected\"{print $1;exit}');" +
                "if [ -n \"$eth\" ]; then echo \"ethernet:LAN\"; exit; fi;" +
                "wdev=$(nmcli -t -f DEVICE,TYPE,STATE d 2>/dev/null | awk -F: '$2==\"wifi\"&&$3==\"connected\"{print $1;exit}');" +
                "if [ -n \"$wdev\" ]; then" +
                "  ssid=$(nmcli -t -f GENERAL.CONNECTION d show \"$wdev\" 2>/dev/null | awk -F: 'NR==1{print $2}');" +
                "  echo \"wifi:$ssid\"; exit; fi;" +
                "echo 'none:'"]
            stdout: SplitParser { onRead: line => root._connBuf += line.trim() }
            onExited: {
                var raw   = root._connBuf.trim()
                var colon = raw.indexOf(":")
                var type  = colon >= 0 ? raw.slice(0, colon) : "none"
                var label = colon >= 0 ? raw.slice(colon + 1) : ""
                root.connType = type
                root.connName = label
                root._connBuf  = ""
            }
        }

        Process {
            id: wifiStateProc
            command: ["bash", "-c", "nmcli radio wifi 2>/dev/null"]
            stdout: SplitParser { onRead: line => { root._wifiBuf += line.trim() } }
            onExited: {
                root.wifiEnabled = root._wifiBuf.trim() === "enabled"
                root._wifiBuf    = ""
                listProc.running = true
            }
        }

        Process {
            id: listProc
            // ssid:signal:security:active — sorted by signal desc
            command: ["bash", "-c",
                "nmcli -t -f SSID,SIGNAL,SECURITY,ACTIVE dev wifi list 2>/dev/null | sort -t: -k2 -rn"]
            stdout: SplitParser { onRead: line => { root._buf += line + "\n" } }
            onExited: {
                var seen = {}
                var nets = []
                var lines = root._buf.trim().split("\n").filter(l => l.length > 0)
                for (var i = 0; i < lines.length; i++) {
                    var parts = lines[i].split(":")
                    if (parts.length < 4) continue
                    var ssid = parts[0]
                    if (!ssid || seen[ssid]) continue
                    seen[ssid] = true
                    nets.push({
                        ssid:    ssid,
                        signal:  parseInt(parts[1]) || 0,
                        secured: parts[2] !== "",
                        active:  parts[3] === "yes"
                    })
                }
                root.networks = nets
                root.loading  = false
                root._buf     = ""
                if (!connectProc.running && !disconnectProc.running)
                    root.pendingSsid = ""
            }
        }

        Process {
            id: connectProc
            onExited: { netCheckProc.running = true; root.refresh() }
        }

        Process {
            id: disconnectProc
            command: ["bash", "-c", "nmcli dev disconnect \"$(nmcli -t -f DEVICE,TYPE dev | awk -F: '$2==\"wifi\"{print $1;exit}')\" 2>/dev/null || true"]
            onExited: { netCheckProc.running = true; root.refresh() }
        }

        Process {
            id: toggleProc
            onExited: (exitCode, exitStatus) => {
                var turnedOn = exitCode === 0 && !root.wifiEnabled
                if (exitCode === 0) root.wifiEnabled = !root.wifiEnabled
                root.toggling = false
                netCheckProc.running = true
                // A freshly enabled radio has nothing listed yet — scan for it
                if (turnedOn) root.rescan()
                else          root.refresh()
            }
        }

        Process {
            id: rescanProc
            command: ["bash", "-c", "nmcli dev wifi rescan 2>/dev/null; sleep 2"]
            onExited: { root.scanning = false; root.refresh() }
        }
    }
}
