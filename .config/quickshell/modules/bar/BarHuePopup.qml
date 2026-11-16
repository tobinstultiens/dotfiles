import Quickshell
import QtQuick
import Qs
import "../.." 1.0
import "../common"
import "../hue"

// Philips Hue popup below the bar's light pill. The controls themselves
// live in modules/hue/HueControls.qml and are shared with the sidebar.
PopupWindow {
    id: root

    name: "hue"
    panelWidth: 320
    contentSpacing: 12

    Text {
        text: "LIGHTS"
        font.pixelSize: 10
        font.family: Colors.fontFamily
        font.letterSpacing: 2
        color: Colors.overlay1
    }

    // Scrolls once there are more rooms than fit on screen
    Flickable {
        width: parent.width
        height: Math.min(controls.implicitHeight, root.height - 140)
        contentHeight: controls.implicitHeight
        clip: true
        boundsBehavior: Flickable.StopAtBounds

        HueControls {
            id: controls
            width: parent.width
            active: root.open
        }
    }
}
