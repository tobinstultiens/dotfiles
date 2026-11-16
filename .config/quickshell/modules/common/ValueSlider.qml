import QtQuick
import Qs
import "../.." 1.0

// Horizontal slider used by the sidebar widgets and bar popups.
//
// `value` is the externally owned value. While the handle is dragged the
// slider shows its own position instead, so a poll that lands mid-drag can't
// yank the handle around. `moved` reports the new value during the drag
// (at most every `throttle` ms when set) and once more on release;
// `released` fires after that final `moved`.
Item {
    id: root

    property real  from:  0
    property real  to:    1
    property real  value: 0
    property color accent: Colors.blue
    property bool  lit:    true         // false dims the fill, e.g. for a light that is off
    property int   throttle: 0          // ms between `moved` signals while dragging; 0 = every change

    readonly property bool pressed: area.pressed
    readonly property real liveValue: area.pressed ? _drag : value

    signal moved(real value)
    signal released(real value)

    property real _drag: 0
    readonly property real _pos: to > from
        ? Math.max(0, Math.min(1, (liveValue - from) / (to - from))) : 0

    implicitHeight: 16
    opacity: enabled ? 1 : 0.4

    Rectangle {
        anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter }
        height: 5; radius: 3
        color: Colors.surface1

        Rectangle {
            width: handle.x + handle.width / 2
            height: parent.height; radius: parent.radius
            color: root.lit || area.pressed ? root.accent : Colors.overlay0
            Behavior on color { ColorAnimation { duration: 200 } }
        }
    }

    Rectangle {
        id: handle
        width: area.pressed ? 16 : (area.containsMouse ? 14 : 12)
        height: width; radius: width / 2
        anchors.verticalCenter: parent.verticalCenter
        x: root._pos * (root.width - width)
        color: root.lit || area.pressed ? root.accent : Colors.overlay1
        Behavior on width { NumberAnimation { duration: 100 } }
        Behavior on color { ColorAnimation  { duration: 200 } }
    }

    Timer {
        id: throttleTimer
        interval: Math.max(1, root.throttle)
        onTriggered: root.moved(root._drag)
    }

    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        preventStealing: true           // keep the drag when inside a Flickable
        cursorShape: Qt.PointingHandCursor

        function follow(mx) {
            var p = Math.max(0, Math.min(1, (mx - 6) / Math.max(1, root.width - 12)))
            root._drag = root.from + p * (root.to - root.from)
        }
        function report() {
            if (root.throttle <= 0) root.moved(root._drag)
            else if (!throttleTimer.running) throttleTimer.start()
        }

        onPressed: mouse => { follow(mouse.x); report() }
        onPositionChanged: mouse => { if (pressed) { follow(mouse.x); report() } }
        onReleased: {
            throttleTimer.stop()
            root.moved(root._drag)
            root.released(root._drag)
        }
    }
}
