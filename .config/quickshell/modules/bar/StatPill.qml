import Quickshell
import QtQuick
import Qs
import "../.." 1.0
import "../common"

// Icon + value pill (weather, CPU, RAM, temperature).
BarPill {
    id: root

    property string icon:      ""
    property string value:     ""
    property color  iconColor: Colors.blue
    property color  textColor: Colors.text
    property int    iconSize:  16

    padding: 19

    Text {
        id: pillIcon
        text: root.icon
        font.family: Colors.fontFamily
        font.pixelSize: root.iconSize
        color: root.iconColor
        anchors.verticalCenter: parent.verticalCenter
    }

    Text {
        id: pillValue
        text: root.value
        font.pixelSize: 12
        font.family: Colors.fontFamily
        color: root.textColor
        anchors.verticalCenter: parent.verticalCenter
    }
}
