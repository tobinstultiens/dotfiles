pragma Singleton
import QtQuick

// Which bar popup is open, and where. Only one can be open at a time.
// Pills call toggle(); popups (modules/common/PopupWindow.qml) watch `current`.
QtObject {
    id: root

    property string current: ""     // popup name, "" = none
    property real   x:       8      // left edge of the pill that opened it
    property var    screen:  null   // screen of the bar that opened it

    function toggle(name, x, screen) {
        if (current === name && (!screen || screen === root.screen)) {
            current = ""
            return
        }
        // Position first, so the popup never opens at the previous spot
        if (screen) root.screen = screen
        root.x  = x || 0
        current = name
    }

    function close() { current = "" }
}
