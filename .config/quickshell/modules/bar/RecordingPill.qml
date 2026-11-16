import Quickshell
import QtQuick
import Qs
import "../.." 1.0
import "../common"

// Shown while recording: click stops, press-and-hold pauses.
BarPill {
    interactive: true
    spacing: 6
    borderColor: Qt.rgba(Colors.red.r, Colors.red.g, Colors.red.b, 0.5)
    onClicked: RecorderService.stop()
    onHeld: RecorderService.togglePause()

    // Pulsing red dot
    Rectangle {
        id: recDot
        width: 8; height: 8; radius: 4
        anchors.verticalCenter: parent.verticalCenter
        color: Colors.red
        // Paused: dim; not recording: full; recording: animation overrides
        opacity: RecorderService ? (RecorderService.paused ? 0.4 : 1.0) : 1.0

        SequentialAnimation {
            id: dotPulse
            running: RecorderService ? (RecorderService.running && !RecorderService.paused) : false
            loops: Animation.Infinite
            NumberAnimation { target: recDot; property: "opacity"; from: 1; to: 0.3; duration: 600 }
            NumberAnimation { target: recDot; property: "opacity"; from: 0.3; to: 1; duration: 600 }
        }
    }

    Text {
        anchors.verticalCenter: parent.verticalCenter
        text: RecorderService.formatElapsed()
        font.pixelSize: 12
        font.family: Colors.fontFamily
        color: Colors.text
    }
}
