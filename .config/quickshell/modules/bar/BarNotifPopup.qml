import QtQuick
import Qs
import "../.." 1.0
import "../common"
import "../notifications"

// Notification history below the bar's bell pill: everything received since
// boot, newest first. The sidebar shows the same list.
PopupWindow {
    id: root

    name: "notifications"
    panelWidth: 380
    contentSpacing: 12

    // Whatever was listed while the popup was open counts as seen
    onOpenChanged: NotificationService.markRead()

    Item {
        width: parent.width
        height: 16

        Text {
            anchors { left: parent.left; verticalCenter: parent.verticalCenter }
            text: "NOTIFICATIONS" + (list.count > 0 ? "  ·  " + list.count : "")
            font.pixelSize: 10
            font.family: Colors.fontFamily
            font.letterSpacing: 2
            color: Colors.overlay1
        }

        Text {
            anchors { right: parent.right; verticalCenter: parent.verticalCenter }
            visible: list.count > 0
            text: "Clear"
            font.pixelSize: 11
            font.family: Colors.fontFamily
            color: clearArea.containsMouse ? Colors.text : Colors.overlay1

            MouseArea {
                id: clearArea
                anchors { fill: parent; margins: -4 }
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: NotificationService.clearAll()
            }
        }
    }

    Text {
        visible: list.count === 0
        width: parent.width
        horizontalAlignment: Text.AlignHCenter
        topPadding: 6; bottomPadding: 8
        text: "No notifications since startup"
        font.pixelSize: 11
        font.family: Colors.fontFamily
        color: Colors.overlay0
    }

    ListView {
        id: list
        visible: count > 0
        width: parent.width
        height: Math.min(contentHeight, root.height - 140)
        model: NotificationService.history
        spacing: 6
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        cacheBuffer: 400

        delegate: NotifHistoryCard {
            required property var modelData
            width: list.width
            entry: modelData
        }
    }
}
