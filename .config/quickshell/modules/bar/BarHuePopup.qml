import Quickshell
import QtQuick
import Qs
import "../.." 1.0
import "../hue"

// Philips Hue popup below the bar's light pill. The controls themselves
// live in modules/hue/HueControls.qml and are shared with the sidebar.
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
        width: 320
        height: content.implicitHeight + 30

        x: Math.max(4, Math.min(root.popupX, root.width - width - 4))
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
                text: "LIGHTS"
                font.pixelSize: 10
                font.family: "JetBrainsMono Nerd Font"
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
    }
}
