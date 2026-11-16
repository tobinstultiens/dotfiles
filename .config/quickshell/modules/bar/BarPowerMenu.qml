import Quickshell
import QtQuick
import Qs
import "../.." 1.0
import "../common"
import "../sidebar"

// Session controls dropping down from the bar's power button.
PopupWindow {
    id: root

    name: "power"
    panelWidth: 260
    alignRight: true
    padTop: 8; padSide: 8; padBottom: 8

    PowerButtons {
        width: parent.width
        onExecuted: root.close()
    }
}
