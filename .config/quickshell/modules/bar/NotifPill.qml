import QtQuick
import Qs
import "../.." 1.0

// Notification history: click opens the popup. Lights up and shows a count
// while there are notifications that haven't been looked at yet.
BarPill {
    id: root

    readonly property bool _unread: NotificationService.unread > 0

    interactive: true
    borderColor: _unread ? Qt.rgba(Colors.peach.r, Colors.peach.g, Colors.peach.b, 0.5) : "transparent"

    Text {
        anchors.verticalCenter: parent.verticalCenter
        text: root._unread ? "󰂚" : "󰂜"
        font.pixelSize: 14
        font.family: Colors.fontFamily
        color: root._unread ? Colors.peach : Colors.overlay1
        Behavior on color { ColorAnimation { duration: 300 } }
    }

    Text {
        anchors.verticalCenter: parent.verticalCenter
        visible: root._unread
        text: NotificationService.unread
        font.pixelSize: 11
        font.family: Colors.fontFamily
        color: Colors.peach
    }
}
