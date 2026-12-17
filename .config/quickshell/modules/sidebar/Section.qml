import QtQuick
import Qs
import "../.." 1.0

// One titled block of the sidebar. Clicking the header folds it away; while
// folded the header shows `summary` in place of the content.
//
//   Section {
//       store: sections; key: "system"
//       label: "SYSTEM"; accent: Colors.blue
//       summary: "CPU 12%"
//       SystemStats { width: parent.width }
//   }
//
// Children land in a Column. `key` is the name the folded state is stored
// under, so it has to be unique and should outlive a change of label.
Item {
    id: root

    required property string label
    required property string key
    required property SectionStore store
    property color  accent:  Colors.blue
    property string summary: ""

    default property alias content: body.data
    // Extra header controls, left of the chevron (hidden while folded)
    property alias actions: actionRow.data

    readonly property bool collapsed: store.collapsed[key] === true

    implicitHeight: header.height + bodyClip.height

    Item {
        id: header
        width: parent.width
        height: 20

        MouseArea {
            id: headerArea
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: root.store.toggle(root.key)
        }

        SectionHeader {
            anchors { left: parent.left; right: tail.left; rightMargin: 8 }
            label: root.label
            accent: root.accent
        }

        Row {
            id: tail
            anchors { right: parent.right; verticalCenter: parent.verticalCenter }
            spacing: 8

            Text {
                anchors.verticalCenter: parent.verticalCenter
                visible: root.collapsed && text !== ""
                width: Math.min(implicitWidth, 190)
                text: root.summary
                elide: Text.ElideRight
                font.pixelSize: 11
                font.family: Colors.fontFamily
                color: Colors.overlay1
            }

            Row {
                id: actionRow
                anchors.verticalCenter: parent.verticalCenter
                visible: !root.collapsed
                spacing: 8
            }

            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: "󰅀"
                font.pixelSize: 14
                font.family: Colors.fontFamily
                color: headerArea.containsMouse ? Colors.text : Colors.overlay0
                rotation: root.collapsed ? -90 : 0
                Behavior on rotation { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
                Behavior on color    { ColorAnimation  { duration: 120 } }
            }
        }
    }

    // The content keeps its size and is clipped away, so nothing inside has
    // to know about folding.
    Item {
        id: bodyClip
        anchors.top: header.bottom
        width: parent.width
        height: body.implicitHeight + body.y
        clip: true

        Column {
            id: body
            y: 8
            width: parent.width
            spacing: 8
        }
    }

    states: State {
        name: "collapsed"
        when: root.collapsed
        PropertyChanges { bodyClip.height: 0; body.opacity: 0 }
    }

    transitions: Transition {
        NumberAnimation { properties: "height,opacity"; duration: 180; easing.type: Easing.OutCubic }
    }
}
