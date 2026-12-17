import QtQuick
import Qs
import "../.." 1.0
import "../notifications"

// Notification history in the sidebar: the latest few, the rest on demand.
// The bar's bell popup shows the same list.
Column {
    id: root

    property bool active:  false        // sidebar is open
    property int  preview: 4
    property bool showAll: false

    readonly property var entries: NotificationService.history

    onActiveChanged: if (!active) showAll = false

    spacing: 6

    Repeater {
        model: root.showAll ? root.entries : root.entries.slice(0, root.preview)

        NotifHistoryCard {
            required property var modelData
            width: root.width
            entry: modelData
        }
    }

    Text {
        visible: root.entries.length > root.preview
        width: parent.width
        horizontalAlignment: Text.AlignHCenter
        topPadding: 2
        text: root.showAll ? "Show fewer" : "Show all " + root.entries.length
        font.pixelSize: 11
        font.family: Colors.fontFamily
        color: moreArea.containsMouse ? Colors.text : Colors.overlay1

        MouseArea {
            id: moreArea
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: root.showAll = !root.showAll
        }
    }
}
