import QtQuick
import Qs
import "../.." 1.0

// One entry of NotificationService.history, as shown in the bar popup and the
// sidebar. Click to read the whole text.
Rectangle {
    id: root

    required property var entry          // {key, app, summary, body, urgency, time}
    property color cardColor: Colors.surface0
    property bool  expanded:  false

    readonly property string stamp: {
        const d = new Date(entry.time)
        const today = Qt.formatDate(d, "yyyyMMdd") === Qt.formatDate(new Date(), "yyyyMMdd")
        return Qt.formatDateTime(d, today ? "HH:mm" : "ddd HH:mm")
    }

    implicitHeight: col.implicitHeight + 18
    radius: 8
    color: area.containsMouse ? Qt.lighter(cardColor, 1.12) : cardColor
    Behavior on color { ColorAnimation { duration: 120 } }

    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        onClicked: root.expanded = !root.expanded
    }

    // Urgency bar
    Rectangle {
        anchors { left: parent.left; top: parent.top; bottom: parent.bottom }
        width: 3; radius: 3
        color: root.entry.urgency === "critical" ? Colors.red
             : root.entry.urgency === "low"      ? Colors.overlay0
             : Colors.blue
    }

    Column {
        id: col
        anchors {
            left: parent.left; leftMargin: 12
            right: parent.right; rightMargin: 10
            top: parent.top; topMargin: 9
        }
        spacing: 2

        // App name on the left, time and remove button on the right
        Item {
            width: parent.width
            height: 16

            Text {
                anchors { left: parent.left; right: stampText.left; rightMargin: 8; verticalCenter: parent.verticalCenter }
                text: root.entry.app
                elide: Text.ElideRight
                font.pixelSize: 10
                font.family: Colors.fontFamily
                color: Colors.overlay1
            }

            Text {
                id: stampText
                anchors { right: removeBtn.left; rightMargin: 8; verticalCenter: parent.verticalCenter }
                text: root.stamp
                font.pixelSize: 10
                font.family: Colors.fontFamily
                color: Colors.overlay0
            }

            Text {
                id: removeBtn
                anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                text: "󰅙"
                font.pixelSize: 13
                font.family: Colors.fontFamily
                color: removeArea.containsMouse ? Colors.text : Colors.overlay0

                MouseArea {
                    id: removeArea
                    anchors { fill: parent; margins: -4 }
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: NotificationService.forget(root.entry.key)
                }
            }
        }

        Text {
            width: parent.width
            visible: text !== ""
            text: root.entry.summary
            font.pixelSize: 12
            font.weight: Font.Medium
            font.family: Colors.fontFamily
            color: root.entry.urgency === "critical" ? Colors.red : Colors.text
            elide: Text.ElideRight
            wrapMode: root.expanded ? Text.WordWrap : Text.NoWrap
        }

        Text {
            width: parent.width
            visible: text !== ""
            text: root.entry.body
            font.pixelSize: 11
            font.family: Colors.fontFamily
            color: Colors.subtext0
            elide: Text.ElideRight
            wrapMode: Text.WordWrap
            maximumLineCount: root.expanded ? 200 : 2
        }
    }
}
