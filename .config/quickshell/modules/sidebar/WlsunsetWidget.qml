import Quickshell
import Quickshell.Io
import QtQuick
import Qs
import "../.." 1.0
import "../common"

// Night light (wlsunset): on/off and the two colour temperatures.
Item {
    id: root
    implicitHeight: card.height

    required property bool active

    property bool running:       false
    property real dayTemp:       5700
    property real nightTemp:     3000
    property real latitude:      51.2
    property real longitude:     5.7
    property bool _restarting:   false

    onActiveChanged: if (active) pgrepProc.running = true

    // ── Managed wlsunset process ──────────────────────────────────────────────
    // Running wlsunset directly so Process tracks its lifetime — no pgrep race.

    Process {
        id: wlsunsetProc
        command: [
            "wlsunset",
            "-l", root.latitude.toString(),
            "-L", root.longitude.toString(),
            "-T", Math.round(root.dayTemp).toString(),
            "-t", Math.round(root.nightTemp).toString()
        ]
        // Suppress flicker during restart; let onExited restore running=true
        onRunningChanged: if (!root._restarting) root.running = running
        onExited: {
            if (root._restarting) {
                root._restarting = false
                wlsunsetProc.running = true
            }
        }
    }

    // Kill any external wlsunset (e.g. Hyprland autostart)
    Process {
        id: killProc
        property bool andStart: false
        command: ["pkill", "wlsunset"]
        onExited: {
            if (andStart) {
                andStart = false
                wlsunsetProc.running = true
            } else {
                root.running = false
            }
        }
    }

    // ── Polling — detects externally started instances ────────────────────────

    Timer {
        interval: 5000
        running: root.active
        repeat: true
        onTriggered: pgrepProc.running = true
    }

    Process {
        id: pgrepProc
        command: ["bash", "-c", "pgrep wlsunset >/dev/null && echo 1 || echo 0"]
        stdout: SplitParser {
            // Don't override state while we're managing the process directly
            onRead: line => { if (!wlsunsetProc.running) root.running = line.trim() === "1" }
        }
    }

    // ── Config persistence ────────────────────────────────────────────────────

    DataFile {
        id: store
        name: "wlsunset.json"
        onLoaded: text => {
            try {
                const cfg = JSON.parse(text.trim() || "{}")
                if (cfg.dayTemp)   root.dayTemp   = cfg.dayTemp
                if (cfg.nightTemp) root.nightTemp = cfg.nightTemp
                if (cfg.latitude)  root.latitude  = cfg.latitude
                if (cfg.longitude) root.longitude = cfg.longitude
            } catch (e) {}
            pgrepProc.running = true
        }
    }

    function saveConfig() {
        store.write(JSON.stringify({
            dayTemp:   Math.round(root.dayTemp),
            nightTemp: Math.round(root.nightTemp),
            latitude:  root.latitude,
            longitude: root.longitude
        }))
    }

    function toggle() {
        saveConfig()
        if (root.running) {
            if (wlsunsetProc.running) {
                wlsunsetProc.running = false
            } else {
                // External instance (e.g. from Hyprland autostart) — kill it
                root.running = false
                killProc.andStart = false
                killProc.running = true
            }
        } else {
            wlsunsetProc.running = true
        }
    }

    function saveAndRestart() {
        saveConfig()
        if (root._restarting) return
        if (wlsunsetProc.running) {
            root._restarting = true
            wlsunsetProc.running = false
        } else if (root.running) {
            // External instance — kill and restart as managed
            killProc.andStart = true
            killProc.running = true
        }
    }

    // ── UI ───────────────────────────────────────────────────────────────────

    Rectangle {
        id: card
        width: parent.width
        height: cardCol.implicitHeight + 20
        color: Colors.surface0
        radius: 8

        Column {
            id: cardCol
            anchors {
                left: parent.left; right: parent.right
                leftMargin: 12; rightMargin: 12
                top: parent.top; topMargin: 10
            }
            spacing: 10

            // Status + switch
            Item {
                width: parent.width
                height: 28

                Row {
                    anchors { left: parent.left; verticalCenter: parent.verticalCenter }
                    spacing: 8

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: root.running ? "󰖙" : "󰖔"
                        font.pixelSize: 16
                        font.family: Colors.fontFamily
                        color: root.running ? Colors.peach : Colors.overlay0
                    }

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: "Night light"
                        font.pixelSize: 12
                        color: root.running ? Colors.text : Colors.overlay1
                    }
                }

                ToggleSwitch {
                    anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                    checked: root.running
                    accent: Colors.peach
                    trackColor: Colors.surface1
                    onToggled: root.toggle()
                }
            }

            Rectangle {
                width: parent.width; height: 1
                color: Colors.surface1
            }

            // Day temperature
            Item {
                width: parent.width; height: 16

                Text {
                    anchors { left: parent.left; verticalCenter: parent.verticalCenter }
                    text: "󰖨  Day"
                    font.pixelSize: 12
                    font.family: Colors.fontFamily
                    color: Colors.text
                }

                Text {
                    anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                    text: Math.round(root.dayTemp) + "K"
                    font.pixelSize: 12
                    color: Colors.subtext0
                }
            }

            ValueSlider {
                width: parent.width
                from: 4000; to: 6500
                value: root.dayTemp
                accent: Colors.peach
                onMoved: v => root.dayTemp = v
                onReleased: root.saveAndRestart()
            }

            // Night temperature
            Item {
                width: parent.width; height: 16

                Text {
                    anchors { left: parent.left; verticalCenter: parent.verticalCenter }
                    text: "󰖔  Night"
                    font.pixelSize: 12
                    font.family: Colors.fontFamily
                    color: Colors.text
                }

                Text {
                    anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                    text: Math.round(root.nightTemp) + "K"
                    font.pixelSize: 12
                    color: Colors.subtext0
                }
            }

            ValueSlider {
                width: parent.width
                from: 2000; to: 5000
                value: root.nightTemp
                accent: Colors.peach
                onMoved: v => root.nightTemp = v
                onReleased: root.saveAndRestart()
            }
        }
    }
}
