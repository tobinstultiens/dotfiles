import Quickshell
import QtQuick
import Qs

// Large clock with the date underneath. Only ticks while `active`.
Column {
    id: root

    property bool active: true
    property var  now: new Date()

    onActiveChanged: if (active) now = new Date()

    spacing: 4

    SystemClock {
        enabled: root.active
        precision: SystemClock.Seconds
        onDateChanged: root.now = new Date()
    }

    Row {
        anchors.horizontalCenter: parent.horizontalCenter

        Text {
            text: Qt.formatDateTime(root.now, "HH:mm")
            font.pixelSize: 64
            font.weight: Font.Light
            color: Colors.text
            anchors.bottom: parent.bottom
        }

        Text {
            text: Qt.formatDateTime(root.now, ":ss")
            font.pixelSize: 36
            font.weight: Font.Light
            color: Colors.subtext0
            anchors.bottom: parent.bottom
            bottomPadding: 6
        }
    }

    Text {
        width: parent.width
        horizontalAlignment: Text.AlignHCenter
        text: Qt.formatDateTime(root.now, "dddd, MMMM d")
        font.pixelSize: 13
        color: Colors.subtext0
    }
}
