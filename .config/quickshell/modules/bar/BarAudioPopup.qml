import Quickshell
import Quickshell.Services.Pipewire
import QtQuick
import Qs
import "../.." 1.0
import "../common"

PopupWindow {
    id: root

    name: "audio"
    panelWidth: 300
    contentSpacing: 10
    onOpenChanged: if (open) AudioService.refresh()

    readonly property PwNode sink:   Pipewire.defaultAudioSink
    readonly property PwNode source: Pipewire.defaultAudioSource
    PwObjectTracker { objects: [root.sink, root.source].filter(n => n !== null) }

    // ── Output ─────────────────────────────────────────────────────
    Row {
        width: parent.width
        spacing: 0

        Text {
            text: "OUTPUT"
            font.pixelSize: 10; font.letterSpacing: 2
            font.family: Colors.fontFamily
            color: Colors.overlay1
            anchors.verticalCenter: parent.verticalCenter
        }

        Item { width: parent.width - parent.children[0].width - muteOut.width; height: 1 }

        // Mute toggle
        Text {
            id: muteOut
            anchors.verticalCenter: parent.verticalCenter
            text: root.sink && root.sink.audio && root.sink.audio.muted ? "󰋎" : "󰋋"
            font.pixelSize: 14; font.family: Colors.fontFamily
            color: root.sink && root.sink.audio && root.sink.audio.muted
                   ? Colors.overlay0 : Colors.text
            MouseArea {
                anchors.fill: parent
                onClicked: if (root.sink && root.sink.audio)
                               root.sink.audio.muted = !root.sink.audio.muted
            }
        }
    }

    // Sink list
    Repeater {
        model: AudioService.sinks
        DeviceRow {
            width: root.contentWidth
            label:     modelData.description
            isDefault: modelData.isDefault
            onSelected: AudioService.setSink(modelData.name)
        }
    }

    // Volume slider
    Item {
        width: parent.width
        height: 28

        Text {
            id: volPct
            anchors { left: parent.left; verticalCenter: parent.verticalCenter }
            text: root.sink && root.sink.audio
                  ? Math.round(root.sink.audio.volume * 100) + "%" : "—%"
            font.pixelSize: 11; font.family: Colors.fontFamily
            color: Colors.subtext0
            width: 32
        }

        ValueSlider {
            anchors {
                left: volPct.right; leftMargin: 8
                right: parent.right
                verticalCenter: parent.verticalCenter
            }
            value: root.sink && root.sink.audio ? Math.min(1, root.sink.audio.volume) : 0
            accent: Colors.blue
            enabled: root.sink !== null && root.sink.audio !== null
            onMoved: v => { if (root.sink && root.sink.audio) root.sink.audio.volume = v }
        }
    }

    Rectangle { width: parent.width; height: 1; color: Colors.surface1 }

    // ── Input ──────────────────────────────────────────────────────
    Row {
        width: parent.width

        Text {
            text: "INPUT"
            font.pixelSize: 10; font.letterSpacing: 2
            font.family: Colors.fontFamily
            color: Colors.overlay1
            anchors.verticalCenter: parent.verticalCenter
        }

        Item { width: parent.width - parent.children[0].width - muteIn.width; height: 1 }

        Text {
            id: muteIn
            anchors.verticalCenter: parent.verticalCenter
            text: root.source && root.source.audio && root.source.audio.muted ? "󰍭" : "󰍬"
            font.pixelSize: 14; font.family: Colors.fontFamily
            color: root.source && root.source.audio && root.source.audio.muted
                   ? Colors.overlay0 : Colors.text
            MouseArea {
                anchors.fill: parent
                onClicked: if (root.source && root.source.audio)
                               root.source.audio.muted = !root.source.audio.muted
            }
        }
    }

    Repeater {
        model: AudioService.sources
        DeviceRow {
            width: root.contentWidth
            label:     modelData.description
            isDefault: modelData.isDefault
            onSelected: AudioService.setSource(modelData.name)
        }
    }

    // Loading indicator
    Text {
        visible: AudioService.loading
        text: "Loading…"
        font.pixelSize: 11; font.family: Colors.fontFamily
        color: Colors.overlay0
        anchors.horizontalCenter: parent.horizontalCenter
    }

    // Radio-button-style device row
    component DeviceRow: Item {
        property string label:     ""
        property bool   isDefault: false
        signal selected

        implicitHeight: 28

        Rectangle {
            width: 14; height: 14; radius: 7
            anchors.verticalCenter: parent.verticalCenter
            color: "transparent"
            border.width: 1.5
            border.color: parent.isDefault ? Colors.blue : Colors.surface2

            Rectangle {
                width: 8; height: 8; radius: 4
                anchors.centerIn: parent
                color: Colors.blue
                visible: parent.parent.isDefault
            }
        }

        Text {
            anchors {
                left: parent.left; leftMargin: 22
                right: parent.right
                verticalCenter: parent.verticalCenter
            }
            text: parent.label
            font.pixelSize: 12; font.family: Colors.fontFamily
            color: parent.isDefault ? Colors.text : Colors.subtext0
            elide: Text.ElideRight
        }

        MouseArea {
            anchors.fill: parent
            onClicked: parent.selected()
        }
    }
}
