import Quickshell
import QtQuick
import Qs
import "../.." 1.0
import "../common"

// Hue lights: click opens the popup, right-click switches everything on/off.
BarPill {
    id: huePillComp

    readonly property bool _ready: HueService.status === "ready"
    readonly property bool _on:    _ready && HueService.anyOn

    interactive: true
    borderColor: _on ? Qt.rgba(Colors.yellow.r, Colors.yellow.g, Colors.yellow.b, 0.5) : "transparent"
    onRightClicked: if (_ready) HueService.setAllOn(!HueService.anyOn)

    Text {
        anchors.verticalCenter: parent.verticalCenter
        text: huePillComp._on ? "󰌵" : "󰌶"
        font.pixelSize: 14
        font.family: Colors.fontFamily
        color: huePillComp._on ? Colors.yellow : Colors.overlay1
        Behavior on color { ColorAnimation { duration: 300 } }
    }

    // Number of rooms with lights on
    Text {
        anchors.verticalCenter: parent.verticalCenter
        visible: huePillComp._on && HueService.roomInfo.length > 1
        text: HueService.roomsOn
        font.pixelSize: 11
        font.family: Colors.fontFamily
        color: Colors.yellow
    }
}
