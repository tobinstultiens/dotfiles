import Quickshell
import QtQuick
import Qs
import "../.." 1.0

// Base for the popups that drop down from the bar.
//
// Provides the full-screen click-to-dismiss layer, the panel that slides out
// from behind the bar, and a Column that the popup's children land in.
// Open/close state lives in the Popups singleton, keyed by `name`:
//
//   PopupWindow {
//       name: "vpn"
//       panelWidth: 260
//       Text { text: "VPN" }
//       ...
//   }
PanelWindow {
    id: root

    required property string name
    property int  panelWidth:     300
    property int  contentSpacing: 10
    property int  padTop:    16
    property int  padSide:   16
    property int  padBottom: 14
    // Stick to the right screen edge instead of following the pill
    property bool alignRight: false

    default property alias content: contentCol.data

    readonly property bool open: Popups.current === name
    readonly property real contentWidth: panelWidth - 2 * padSide

    function close() { if (open) Popups.close() }

    screen: Popups.screen ?? Quickshell.screens[0]

    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"

    // Keep the surface alive until the slide-out animation has finished
    visible: open || closeTimer.running
    Timer { id: closeTimer; interval: 220 }
    onOpenChanged: if (!open) closeTimer.start()

    // Click anywhere outside the panel to dismiss
    MouseArea {
        anchors.fill: parent
        onClicked: root.close()
    }

    Rectangle {
        id: panel
        width: root.panelWidth
        height: contentCol.implicitHeight + root.padTop + root.padBottom

        x: root.alignRight ? root.width - width - 8
                           : Math.max(4, Math.min(Popups.x, root.width - width - 4))
        y: root.open ? 44 : -(height + 44)
        Behavior on y { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }

        color: Colors.mantle
        radius: 12

        // Square off the top corners so it looks attached to the bar
        Rectangle {
            anchors { top: parent.top; left: parent.left; right: parent.right }
            height: 12
            color: Colors.mantle
        }

        // Swallow clicks so they don't reach the dismiss layer
        MouseArea { anchors.fill: parent }

        Column {
            id: contentCol
            anchors {
                top: parent.top; topMargin: root.padTop
                left: parent.left; leftMargin: root.padSide
                right: parent.right; rightMargin: root.padSide
            }
            spacing: root.contentSpacing
        }
    }
}
