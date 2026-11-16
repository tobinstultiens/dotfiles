import Quickshell
import QtQuick
import Qs
import "../.." 1.0
import "../common"

PopupWindow {
    id: root

    name: "vpn"
    panelWidth: 260
    contentSpacing: 12

    Text {
        text: "VPN"
        font.pixelSize: 10
        font.family: Colors.fontFamily
        font.letterSpacing: 2
        color: Colors.overlay1
    }

    // PIA row
    VPNRow {
        width: parent.width
        label:       "Private Internet Access"
        icon:        "󰦝"
        connected:   VPNService.piaConnected
        checked:     VPNService.piaShown
        busy:        VPNService.piaTransition !== ""
        busyText:    VPNService.piaTransition
        error:       VPNService.piaError
        detail:      {
            if (VPNService.piaConnected && VPNService.piaRegion !== "")
                return VPNService.piaRegion + (VPNService.piaIp !== "" ? "  ·  " + VPNService.piaIp : "")
            return ""
        }
        accentColor: Colors.green
        onToggled:   VPNService.piaToggle()
    }

    Rectangle { width: parent.width; height: 1; color: Colors.surface1 }

    // Tailscale row
    VPNRow {
        width: parent.width
        label:       "Tailscale"
        icon:        "󰈀"
        connected:   VPNService.tsConnected
        checked:     VPNService.tsShown
        busy:        VPNService.tsBusy
        busyText:    VPNService.tsTransition
        error:       VPNService.tsError
        detail:      VPNService.tsConnected && VPNService.tsIp !== "" ? VPNService.tsIp : ""
        accentColor: Colors.mauve
        onToggled:   VPNService.tsToggle()
    }

    component VPNRow: Item {
        id: vpnRow
        property string label:       ""
        property string icon:        ""
        property bool   connected:   false   // real state
        property bool   checked:     false   // switch position (optimistic while busy)
        property bool   busy:        false   // a connect/disconnect is in flight
        property string busyText:    ""
        property string error:       ""
        property string detail:      ""
        property color  accentColor: Colors.blue
        signal toggled

        // Lit = "on or heading there"
        readonly property bool  lit: checked || (busy && connected)
        readonly property color dimAccent:
            Qt.rgba(accentColor.r, accentColor.g, accentColor.b, 0.6)

        implicitHeight: 40

        Rectangle {
            id: iconBox
            width: 34; height: 34
            radius: 9
            anchors.verticalCenter: parent.verticalCenter
            color: vpnRow.lit
                   ? Qt.rgba(vpnRow.accentColor.r, vpnRow.accentColor.g, vpnRow.accentColor.b, 0.18)
                   : Colors.surface0
            Behavior on color { ColorAnimation { duration: 200 } }

            Text {
                id: iconText
                anchors.centerIn: parent
                text: vpnRow.icon
                font.pixelSize: 17
                font.family: Colors.fontFamily
                color: vpnRow.busy ? vpnRow.dimAccent
                     : vpnRow.connected ? vpnRow.accentColor
                     : Colors.overlay1
                Behavior on color { ColorAnimation { duration: 200 } }

                // Breathe while working
                SequentialAnimation on opacity {
                    running: vpnRow.busy
                    loops: Animation.Infinite
                    alwaysRunToEnd: true
                    NumberAnimation { to: 0.35; duration: 500; easing.type: Easing.InOutSine }
                    NumberAnimation { to: 1.0;  duration: 500; easing.type: Easing.InOutSine }
                }
            }
        }

        Column {
            anchors {
                left: iconBox.right; leftMargin: 10
                right: toggleSwitch.left; rightMargin: 10
                verticalCenter: parent.verticalCenter
            }
            spacing: 2

            Text {
                width: parent.width
                text: vpnRow.label
                font.pixelSize: 12
                font.family: Colors.fontFamily
                color: Colors.text
                elide: Text.ElideRight
            }

            Text {
                width: parent.width
                text: vpnRow.busy        ? vpnRow.busyText
                    : vpnRow.error !== "" ? vpnRow.error
                    : vpnRow.connected   ? (vpnRow.detail !== "" ? vpnRow.detail : "Connected")
                    : "Disconnected"
                font.pixelSize: 10
                font.family: Colors.fontFamily
                color: vpnRow.busy        ? vpnRow.dimAccent
                     : vpnRow.error !== "" ? Colors.red
                     : vpnRow.connected   ? vpnRow.accentColor
                     : Colors.overlay0
                elide: Text.ElideRight
                Behavior on color { ColorAnimation { duration: 200 } }
            }
        }

        ToggleSwitch {
            id: toggleSwitch
            anchors { right: parent.right; verticalCenter: parent.verticalCenter }
            checked: vpnRow.checked
            busy: vpnRow.busy
            accent: vpnRow.accentColor
            onToggled: vpnRow.toggled()
        }
    }
}
