import Quickshell
import Quickshell.Bluetooth
import QtQuick
import Qs
import "../.." 1.0
import "../common"

// Bluetooth: adapter state plus an icon and battery level per connected device.
BarPill {
    id: btPillComp

    readonly property bool _btEnabled:     Bluetooth.defaultAdapter !== null
                                           && Bluetooth.defaultAdapter.enabled
    readonly property var  _connDevices:   Bluetooth.devices.values.filter(d => d.connected)
    readonly property int  _btConnected:   _connDevices.length

    // Map BluetoothDevice.icon → Nerd Font glyph
    function deviceIcon(icon) {
        if (!icon) return "󰂱"
        const i = icon.toLowerCase()
        if (i.includes("mouse"))                          return "󰍽"
        if (i.includes("gaming") || i.includes("joystick") || i.includes("gamepad")) return "󰊗"
        if (i.includes("keyboard"))                       return "󰌌"
        if (i.includes("headset") || i.includes("headphone")) return "󰋋"
        if (i.includes("audio")   || i.includes("speaker"))   return "󰓃"
        if (i.includes("phone"))                          return "󰄕"
        if (i.includes("computer") || i.includes("laptop"))   return "󰌢"
        return "󰂱"
    }

    // Battery percentage → colour
    function batteryColor(pct) {
        if (pct > 50) return Colors.green
        if (pct > 20) return Colors.yellow
        return Colors.red
    }

    interactive: true
    spacing: 6
    borderColor: _btConnected > 0
                 ? Qt.rgba(Colors.blue.r, Colors.blue.g, Colors.blue.b, 0.6)
                 : _btEnabled
                   ? Qt.rgba(Colors.blue.r, Colors.blue.g, Colors.blue.b, 0.25)
                   : "transparent"

    // BT icon — identifies the pill type
    Text {
        anchors.verticalCenter: parent.verticalCenter
        text: "󰂯"
        font.pixelSize: 14; font.family: Colors.fontFamily
        color: btPillComp._btConnected > 0 ? Colors.blue
             : btPillComp._btEnabled       ? Colors.subtext0
             : Colors.overlay1
        Behavior on color { ColorAnimation { duration: 300 } }
    }

    // One entry per connected device: [type icon] [battery%]
    Repeater {
        model: btPillComp._connDevices

        Row {
            spacing: 3
            anchors.verticalCenter: parent.verticalCenter

            // Thin separator between devices and the BT icon
            Rectangle {
                width: 1; height: 14
                color: Colors.surface2
                anchors.verticalCenter: parent.verticalCenter
                visible: index === 0
            }

            // Device type icon
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: btPillComp.deviceIcon(modelData.icon)
                font.pixelSize: 13; font.family: Colors.fontFamily
                color: Colors.text
            }

            // Battery percentage (only when device reports it)
            Text {
                anchors.verticalCenter: parent.verticalCenter
                visible: modelData.batteryAvailable
                text: Math.round(modelData.battery * 100) + "%"
                font.pixelSize: 11; font.family: Colors.fontFamily
                color: btPillComp.batteryColor(Math.round(modelData.battery * 100))
            }
        }
    }
}
