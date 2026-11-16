import QtQuick
import Qs
import "../.." 1.0

// On/off switch used across the bar popups and the sidebar.
// While `busy`, the knob turns into a spinner and clicks are ignored — set
// `checked` to the state being moved towards so the switch flips right away.
Item {
    id: root

    property bool  checked: false
    property bool  busy:    false
    property bool  small:   false
    property color accent:     Colors.blue
    property color trackColor: Colors.surface0     // "off" track; pick one that contrasts with the background
    signal toggled

    readonly property color _dimAccent: Qt.rgba(accent.r, accent.g, accent.b, 0.6)

    width:  small ? 34 : 44
    height: small ? 18 : 24
    opacity: enabled ? 1 : 0.4

    scale: area.pressed ? 0.94 : 1
    Behavior on scale { NumberAnimation { duration: 90 } }

    Rectangle {
        anchors.fill: parent
        radius: height / 2
        color: root.checked
               ? Qt.rgba(root.accent.r, root.accent.g, root.accent.b, root.busy ? 0.12 : 0.25)
               : area.containsMouse && !root.busy ? Qt.lighter(root.trackColor, 1.3) : root.trackColor
        border.width: 1
        border.color: root.checked ? (root.busy ? root._dimAccent : root.accent) : Colors.surface2
        Behavior on color        { ColorAnimation { duration: 200 } }
        Behavior on border.color { ColorAnimation { duration: 200 } }
    }

    // Knob: solid dot when settled, spinner while working
    Item {
        width: root.height - 8; height: width
        anchors.verticalCenter: parent.verticalCenter
        x: root.checked ? root.width - width - 4 : 4
        Behavior on x { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }

        Rectangle {
            anchors.centerIn: parent
            width: root.busy ? 6 : parent.width
            height: width
            radius: width / 2
            color: root.busy ? root._dimAccent
                 : root.checked ? root.accent
                 : Colors.overlay1
            Behavior on width { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }
            Behavior on color { ColorAnimation  { duration: 200 } }
        }

        Spinner {
            anchors.fill: parent
            color: root.accent
            running: root.busy
        }
    }

    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        enabled: !root.busy
        cursorShape: Qt.PointingHandCursor
        onClicked: root.toggled()
    }
}
