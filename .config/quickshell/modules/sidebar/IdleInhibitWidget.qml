import Quickshell
import Quickshell.Io
import Quickshell.Widgets
import QtQuick
import Qs
import "../.." 1.0

// What is keeping the screensaver (hypridle) from firing: one row per
// application and kind of inhibitor. scripts/idle-inhibitors.py collects them
// and explains the three kinds.
Item {
    id: root
    implicitHeight: col.implicitHeight

    required property bool active

    property bool loaded:   false
    property bool hypridle: true        // false: the daemon isn't running at all
    property var  items:    []          // [{ kind, app, detail, count }]
    property string _raw:   ""

    readonly property bool blocked: items.length > 0
    readonly property var  apps: {
        const names = []
        for (const item of items) {
            const name = item.app || "unknown"
            if (!names.some(n => n.toLowerCase() === name.toLowerCase())) names.push(name)
        }
        return names
    }
    readonly property string summary: !loaded ? ""
        : !hypridle ? "hypridle not running"
        : !blocked ? "Not blocked"
        : apps.length === 1 ? "Blocked by " + apps[0]
        : "Blocked by " + apps.length + " apps"

    function iconFor(app) {
        if (!app) return ""
        let path = Quickshell.iconPath(app, true)
        if (path === "") path = Quickshell.iconPath(app.toLowerCase(), true)
        if (path === "") {
            const entry = DesktopEntries.heuristicLookup(app)
            if (entry && entry.icon) path = Quickshell.iconPath(entry.icon, true)
        }
        return path
    }

    onActiveChanged: if (active) poll.running = true

    Timer {
        interval: 5000
        running: root.active
        repeat: true
        onTriggered: poll.running = true
    }

    Process {
        id: poll
        command: [Quickshell.shellPath("scripts/idle-inhibitors.py")]
        stdout: SplitParser {
            onRead: line => {
                // Unchanged output keeps the rows as they are
                if (line === root._raw) return
                try {
                    const data = JSON.parse(line)
                    root.hypridle = data.hypridle
                    root.items    = data.items
                    root.loaded   = true
                    root._raw     = line
                } catch (e) {
                    console.warn("IdleInhibitWidget: unexpected output:", line)
                }
            }
        }
    }

    Column {
        id: col
        width: parent.width
        spacing: 6

        // Nothing to list, or nothing that could act on the list
        Rectangle {
            visible: root.loaded && (!root.blocked || !root.hypridle)
            width: parent.width
            height: 38
            radius: 8
            color: Colors.surface0

            Text {
                id: stateIcon
                anchors { left: parent.left; leftMargin: 12; verticalCenter: parent.verticalCenter }
                text: root.hypridle ? "󰒲" : "󰗖"
                font.pixelSize: 16
                font.family: Colors.fontFamily
                color: root.hypridle ? Colors.green : Colors.red
            }

            Text {
                anchors {
                    left: stateIcon.right; leftMargin: 10
                    right: parent.right; rightMargin: 12
                    verticalCenter: parent.verticalCenter
                }
                text: root.hypridle ? "Nothing is keeping the screen awake"
                                    : "hypridle is not running, the screen stays on"
                font.pixelSize: 12
                font.family: Colors.fontFamily
                color: Colors.text
                elide: Text.ElideRight
            }
        }

        Repeater {
            model: root.items

            delegate: Rectangle {
                id: row
                required property var modelData
                readonly property string iconPath: root.iconFor(modelData.app)

                width: col.width
                height: 44
                radius: 8
                color: Colors.surface0

                Item {
                    id: iconBox
                    anchors { left: parent.left; leftMargin: 12; verticalCenter: parent.verticalCenter }
                    width: 20; height: 20

                    IconImage {
                        id: appIcon
                        anchors.fill: parent
                        implicitSize: 20
                        source: row.iconPath
                        visible: row.iconPath !== "" && status === Image.Ready
                    }

                    Text {
                        anchors.centerIn: parent
                        visible: !appIcon.visible
                        text: "󰅶"
                        font.pixelSize: 17
                        font.family: Colors.fontFamily
                        color: Colors.yellow
                    }
                }

                Column {
                    anchors {
                        left: iconBox.right; leftMargin: 10
                        right: tag.left; rightMargin: 8
                        verticalCenter: parent.verticalCenter
                    }
                    spacing: 1

                    Text {
                        width: parent.width
                        text: row.modelData.app || "Unknown application"
                        font.pixelSize: 12
                        font.family: Colors.fontFamily
                        color: Colors.text
                        elide: Text.ElideRight
                    }
                    Text {
                        visible: text !== ""
                        width: parent.width
                        text: row.modelData.detail
                        font.pixelSize: 10
                        font.family: Colors.fontFamily
                        color: Colors.overlay1
                        elide: Text.ElideRight
                    }
                }

                // Kind of inhibitor, and how many of them when it is more than one
                Rectangle {
                    id: tag
                    anchors { right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter }
                    width: tagText.implicitWidth + 14
                    height: 20
                    radius: 10
                    color: Colors.surface1

                    Text {
                        id: tagText
                        anchors.centerIn: parent
                        text: row.modelData.kind + (row.modelData.count > 1 ? " ×" + row.modelData.count : "")
                        font.pixelSize: 10
                        font.family: Colors.fontFamily
                        color: Colors.subtext0
                    }
                }
            }
        }
    }
}
