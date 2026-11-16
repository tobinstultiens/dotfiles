import Quickshell
import QtQuick
import Qs
import "../.." 1.0
import "../common"

// Current connection (WiFi SSID or LAN) from NetworkService.
BarPill {
    interactive: true

    Text {
        anchors.verticalCenter: parent.verticalCenter
        text: NetworkService.connType === "wifi"     ? "󰤨"
            : NetworkService.connType === "ethernet" ? "󰈁"
            : "󰤭"
        font.pixelSize: 14; font.family: Colors.fontFamily
        color: NetworkService.connType !== "none" ? Colors.green : Colors.overlay1
    }

    Text {
        anchors.verticalCenter: parent.verticalCenter
        visible: NetworkService.connName !== ""
        text: NetworkService.connName.length > 12
              ? NetworkService.connName.slice(0, 11) + "…" : NetworkService.connName
        font.pixelSize: 11; font.family: Colors.fontFamily
        color: Colors.text
    }
}
