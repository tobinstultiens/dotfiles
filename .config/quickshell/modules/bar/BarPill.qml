import QtQuick
import Qs
import "../.." 1.0

// Base for the rounded pills in the bar. Children are laid out in a Row.
// Set `interactive` to get hover feedback and the click signals.
Item {
    id: root

    default property alias content: row.data

    property color fill:        Colors.surface0
    property color borderColor: "transparent"
    property int   spacing:     5
    property int   padding:     18          // total horizontal padding
    property bool  interactive: false

    signal clicked(real screenX)            // left edge of the pill, for placing a popup
    signal rightClicked()
    signal held()

    implicitWidth: rect.implicitWidth
    implicitHeight: parent ? parent.height : 44

    Rectangle {
        id: rect
        anchors.verticalCenter: parent.verticalCenter
        implicitWidth: row.implicitWidth + root.padding
        height: Colors.pillHeight
        radius: 8
        color: root.interactive && area.containsMouse ? Qt.lighter(root.fill, 1.35) : root.fill
        border.width: 1
        border.color: root.borderColor
        Behavior on color        { ColorAnimation { duration: 150 } }
        Behavior on border.color { ColorAnimation { duration: 300 } }

        Row {
            id: row
            anchors.centerIn: parent
            spacing: root.spacing
        }

        MouseArea {
            id: area
            anchors.fill: parent
            visible: root.interactive
            hoverEnabled: true
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            onClicked: mouse => {
                if (mouse.button === Qt.RightButton) root.rightClicked()
                else root.clicked(root.mapToItem(null, 0, 0).x)
            }
            onPressAndHold: root.held()
        }
    }
}
