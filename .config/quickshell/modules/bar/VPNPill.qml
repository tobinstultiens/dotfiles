import Quickshell
import QtQuick
import Qs
import "../.." 1.0
import "../common"

// VPN status: PIA / Tailscale / both, with a spinner while one is changing.
BarPill {
    id: vpnPillComp

    readonly property color _activeColor: {
        if (VPNService.piaShown && VPNService.tsShown) return Colors.teal
        if (VPNService.piaShown) return Colors.green
        if (VPNService.tsShown)  return Colors.mauve
        return Colors.overlay1
    }

    // Something is connecting/disconnecting right now
    readonly property bool _busy:
        VPNService.piaTransition !== "" || VPNService.tsTransition !== ""

    interactive: true
    borderColor: (VPNService.anyConnected || _busy)
                 ? Qt.rgba(_activeColor.r, _activeColor.g, _activeColor.b, 0.5)
                 : "transparent"

    Item {
        anchors.verticalCenter: parent.verticalCenter
        implicitWidth: vpnIcon.implicitWidth
        implicitHeight: vpnIcon.implicitHeight

        Text {
            id: vpnIcon
            text: "󰒄"
            font.pixelSize: 14
            font.family: Colors.fontFamily
            color: vpnPillComp._activeColor
            opacity: vpnPillComp._busy ? 0 : 1
            Behavior on color   { ColorAnimation  { duration: 300 } }
            Behavior on opacity { NumberAnimation { duration: 150 } }
        }

        Spinner {
            anchors.centerIn: parent
            width: 12; height: 12
            color: vpnPillComp._activeColor
            running: vpnPillComp._busy
        }
    }

    Text {
        anchors.verticalCenter: parent.verticalCenter
        text: {
            if (VPNService.piaTransition !== "")         return "PIA…"
            if (VPNService.tsTransition !== "")          return "TS…"
            if (VPNService.piaShown && VPNService.tsShown) return "PIA+TS"
            if (VPNService.piaShown)                     return "PIA"
            if (VPNService.tsShown)                      return "TS"
            return "VPN"
        }
        font.pixelSize: 11
        font.family: Colors.fontFamily
        color: vpnPillComp._activeColor
        Behavior on color { ColorAnimation { duration: 300 } }
    }
}
