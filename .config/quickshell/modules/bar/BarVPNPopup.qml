import Quickshell
import QtQuick
import Qs
import "../.." 1.0

PanelWindow {
    id: root

    property bool open:   false
    property real popupX: 8
    signal closeRequested()

    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"

    visible: open || closeTimer.running
    Timer { id: closeTimer; interval: 220 }
    onOpenChanged: if (!open) closeTimer.start()

    MouseArea {
        anchors.fill: parent
        onClicked: root.closeRequested()
    }

    Rectangle {
        id: panel
        width: 260
        height: content.implicitHeight + 30

        x: root.popupX
        y: root.open ? 44 : -(height + 44)
        Behavior on y { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }

        color: Colors.mantle
        radius: 12

        // Square off top corners so it looks attached to the bar
        Rectangle {
            anchors { top: parent.top; left: parent.left; right: parent.right }
            height: 12
            color: Colors.mantle
        }

        MouseArea { anchors.fill: parent }

        Column {
            id: content
            anchors {
                top: parent.top; topMargin: 16
                left: parent.left; leftMargin: 16
                right: parent.right; rightMargin: 16
            }
            spacing: 12

            Text {
                text: "VPN"
                font.pixelSize: 10
                font.family: "JetBrainsMono Nerd Font"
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
        }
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
                font.family: "JetBrainsMono Nerd Font"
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
                font.family: "JetBrainsMono Nerd Font"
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
                font.family: "JetBrainsMono Nerd Font"
                color: vpnRow.busy        ? vpnRow.dimAccent
                     : vpnRow.error !== "" ? Colors.red
                     : vpnRow.connected   ? vpnRow.accentColor
                     : Colors.overlay0
                elide: Text.ElideRight
                Behavior on color { ColorAnimation { duration: 200 } }
            }
        }

        Item {
            id: toggleSwitch
            anchors { right: parent.right; verticalCenter: parent.verticalCenter }
            width: 44; height: 24

            scale: switchArea.pressed ? 0.94 : 1
            Behavior on scale { NumberAnimation { duration: 90 } }

            Rectangle {
                anchors.fill: parent
                radius: 12
                color: vpnRow.checked
                       ? Qt.rgba(vpnRow.accentColor.r, vpnRow.accentColor.g, vpnRow.accentColor.b,
                                 vpnRow.busy ? 0.12 : 0.25)
                       : switchArea.containsMouse && !vpnRow.busy ? Colors.surface1 : Colors.surface0
                border.width: 1
                border.color: vpnRow.checked ? (vpnRow.busy ? vpnRow.dimAccent : vpnRow.accentColor)
                                             : Colors.surface2
                Behavior on color        { ColorAnimation { duration: 200 } }
                Behavior on border.color { ColorAnimation { duration: 200 } }
            }

            // Knob: solid dot when settled, spinner while working
            Item {
                id: knob
                width: 16; height: 16
                anchors.verticalCenter: parent.verticalCenter
                x: vpnRow.checked ? 24 : 4
                Behavior on x { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }

                Rectangle {
                    anchors.centerIn: parent
                    width: vpnRow.busy ? 6 : 16
                    height: width
                    radius: width / 2
                    color: vpnRow.busy ? vpnRow.dimAccent
                         : vpnRow.checked ? vpnRow.accentColor
                         : Colors.overlay1
                    Behavior on width { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }
                    Behavior on color { ColorAnimation  { duration: 200 } }
                }

                Spinner {
                    anchors.fill: parent
                    color: vpnRow.accentColor
                    running: vpnRow.busy
                }
            }

            MouseArea {
                id: switchArea
                anchors.fill: parent
                hoverEnabled: true
                enabled: !vpnRow.busy
                cursorShape: Qt.PointingHandCursor
                onClicked: vpnRow.toggled()
            }
        }
    }
}
