import QtQuick
import Qs
import "../.." 1.0
import "../hue"

// Philips Hue section of the sidebar. Same controls as the bar popup.
Item {
    id: root
    implicitHeight: col.implicitHeight

    property bool active: false

    Column {
        id: col
        width: parent.width
        spacing: 8

        SectionHeader {
            width: parent.width
            label: "LIGHTS"
            accent: Colors.yellow
        }

        HueControls {
            width: parent.width
            active: root.active
        }
    }
}
