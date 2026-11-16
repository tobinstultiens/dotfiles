import Quickshell
import QtQuick
import Qs
import "../.." 1.0
import "../common"

BarPill {
    id: clockPill
    padding: 20

    property var now: new Date()
    SystemClock {
        precision: SystemClock.Minutes
        onDateChanged: clockPill.now = new Date()
    }

    Text {
        text: Qt.formatDateTime(clockPill.now, "HH:mm")
        font.pixelSize: 13
        font.family: Colors.fontFamily
        color: Colors.text
    }
}
