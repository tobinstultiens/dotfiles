import QtQuick
import Qs
import "../.." 1.0
import "../bar"

// Philips Hue controls shared by the bar popup and the sidebar widget.
// Setup (find bridge → press link button → pair) happens in here too.
Item {
    id: root

    // Set while the hosting surface is on screen; drives fast polling.
    property bool  active: false
    property color accent: Colors.yellow
    // Colour of the room cards (popup sits on mantle, sidebar on base)
    property color cardColor: Colors.surface0

    implicitHeight: col.implicitHeight

    property bool _counted: false
    function _sync() {
        if (active === _counted) return
        _counted = active
        HueService.activeUsers += active ? 1 : -1
        // First time it is shown without a bridge: go look for one
        if (active && HueService.status === "unconfigured" && HueService.error === "")
            HueService.discover()
    }
    onActiveChanged: _sync()
    Component.onCompleted: _sync()
    Component.onDestruction: if (_counted) HueService.activeUsers -= 1

    Column {
        id: col
        width: parent.width
        spacing: 8

        // ── Setup card ───────────────────────────────────────────────
        Rectangle {
            visible: HueService.status !== "ready" && HueService.status !== "loading"
            width: parent.width
            height: setupCol.implicitHeight + 24
            radius: 8
            color: root.cardColor

            Column {
                id: setupCol
                x: 12; y: 12
                width: parent.width - 24
                spacing: 10

                Text {
                    width: parent.width
                    wrapMode: Text.WordWrap
                    font.pixelSize: 11; font.family: "JetBrainsMono Nerd Font"
                    color: Colors.subtext0
                    text: {
                        switch (HueService.status) {
                        case "searching":  return "Looking for a Hue Bridge…"
                        case "needsLink":  return "Bridge found at " + HueService.bridgeIp
                                                + ". Click Pair, then press the round button on the bridge."
                        case "pairing":    return "Waiting for the link button — press the round button on the bridge now."
                        default:           return "No Hue Bridge set up yet."
                        }
                    }
                }

                Text {
                    visible: HueService.error !== ""
                    width: parent.width
                    wrapMode: Text.WordWrap
                    font.pixelSize: 10; font.family: "JetBrainsMono Nerd Font"
                    color: Colors.red
                    text: HueService.error
                }

                Row {
                    spacing: 8

                    HueButton {
                        visible: HueService.status === "needsLink" || HueService.status === "pairing"
                        label: HueService.status === "pairing" ? "Waiting…" : "Pair"
                        busy: HueService.status === "pairing"
                        primary: true
                        onClicked: HueService.pair()
                    }

                    HueButton {
                        visible: HueService.status === "pairing"
                        label: "Cancel"
                        onClicked: HueService.cancelPair()
                    }

                    HueButton {
                        visible: HueService.status !== "pairing"
                        label: HueService.status === "searching" ? "Searching…"
                             : HueService.bridgeIp === "" ? "Find bridge" : "Search again"
                        busy: HueService.status === "searching"
                        primary: HueService.status === "unconfigured"
                        onClicked: HueService.discover()
                    }
                }
            }
        }

        // ── Bridge not answering ─────────────────────────────────────
        Row {
            visible: HueService.status === "ready" && !HueService.reachable
            spacing: 8

            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: "Bridge unreachable"
                font.pixelSize: 10; font.family: "JetBrainsMono Nerd Font"
                color: Colors.red
            }

            HueButton {
                label: "Search again"
                onClicked: HueService.discover()
            }
        }

        // ── All lights ───────────────────────────────────────────────
        Item {
            visible: HueService.status === "ready" && HueService.roomInfo.length > 1
            width: parent.width
            height: 28

            Text {
                id: allIcon
                anchors { left: parent.left; leftMargin: 12; verticalCenter: parent.verticalCenter }
                text: HueService.anyOn ? "󱉓" : "󱉖"
                font.pixelSize: 16; font.family: "JetBrainsMono Nerd Font"
                color: HueService.anyOn ? root.accent : Colors.overlay1
                Behavior on color { ColorAnimation { duration: 200 } }
            }

            Text {
                anchors { left: allIcon.right; leftMargin: 10; verticalCenter: parent.verticalCenter }
                text: HueService.anyOn
                      ? HueService.roomsOn + " of " + HueService.roomInfo.length + " rooms on"
                      : "Everything is off"
                font.pixelSize: 11; font.family: "JetBrainsMono Nerd Font"
                color: Colors.subtext0
            }

            HueSwitch {
                anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter }
                checked: HueService.anyOn
                accent: root.accent
                onToggled: HueService.setAllOn(!HueService.anyOn)
            }
        }

        // ── Rooms ────────────────────────────────────────────────────
        Repeater {
            model: HueService.status === "ready" ? HueService.roomInfo : []

            Rectangle {
                id: room
                required property var modelData
                readonly property var st: HueService.roomState[modelData.id]
                                          || ({ on: false, onCount: 0, count: 0, reachable: false, bri: 0, dimmable: false })
                property bool expanded: false

                width: col.width
                height: roomCol.implicitHeight + 20
                radius: 8
                color: root.cardColor
                clip: true
                Behavior on height { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }

                Column {
                    id: roomCol
                    x: 12; y: 10
                    width: parent.width - 24
                    spacing: 8

                    // Header: icon, name, status, expand, switch
                    Item {
                        width: parent.width
                        height: 32

                        // Click anywhere on the header (except the switch) to expand
                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: room.expanded = !room.expanded
                        }

                        Rectangle {
                            id: roomIconBox
                            width: 30; height: 30; radius: 8
                            anchors.verticalCenter: parent.verticalCenter
                            color: room.st.on
                                   ? Qt.rgba(root.accent.r, root.accent.g, root.accent.b, 0.18)
                                   : Colors.surface1
                            Behavior on color { ColorAnimation { duration: 200 } }

                            Text {
                                anchors.centerIn: parent
                                text: room.st.on ? "󰌵" : "󰌶"
                                font.pixelSize: 16; font.family: "JetBrainsMono Nerd Font"
                                color: room.st.on ? root.accent : Colors.overlay1
                                // Glow follows brightness
                                opacity: room.st.on ? 0.45 + 0.55 * room.st.bri : 1
                                Behavior on color { ColorAnimation { duration: 200 } }
                            }
                        }

                        Column {
                            anchors {
                                left: roomIconBox.right; leftMargin: 10
                                right: chevron.left; rightMargin: 6
                                verticalCenter: parent.verticalCenter
                            }
                            spacing: 1

                            Text {
                                width: parent.width
                                text: room.modelData.name
                                font.pixelSize: 12; font.family: "JetBrainsMono Nerd Font"
                                color: room.st.reachable ? Colors.text : Colors.overlay1
                                elide: Text.ElideRight
                            }

                            Text {
                                width: parent.width
                                text: !room.st.reachable ? "Unreachable"
                                    : !room.st.on ? "Off"
                                    : (room.st.count > 1 ? room.st.onCount + " of " + room.st.count + " on" : "On")
                                      + (room.st.dimmable ? "  ·  " + Math.round(room.st.bri * 100) + "%" : "")
                                font.pixelSize: 10; font.family: "JetBrainsMono Nerd Font"
                                color: room.st.on ? root.accent : Colors.overlay0
                                elide: Text.ElideRight
                                Behavior on color { ColorAnimation { duration: 200 } }
                            }
                        }

                        Text {
                            id: chevron
                            anchors { right: roomSwitch.left; rightMargin: 10; verticalCenter: parent.verticalCenter }
                            text: "󰅀"
                            font.pixelSize: 16; font.family: "JetBrainsMono Nerd Font"
                            color: Colors.overlay1
                            rotation: room.expanded ? 180 : 0
                            Behavior on rotation { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }
                        }

                        HueSwitch {
                            id: roomSwitch
                            anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                            checked: room.st.on
                            accent: root.accent
                            enabled: room.st.reachable
                            onToggled: HueService.setRoomOn(room.modelData.id, !room.st.on)
                        }
                    }

                    HueSlider {
                        visible: room.st.dimmable
                        width: parent.width
                        value: room.st.bri
                        accent: root.accent
                        lit: room.st.on
                        enabled: room.st.reachable
                        onCommit: v => HueService.setRoomBri(room.modelData.id, v)
                    }

                    // Scenes
                    Flow {
                        visible: sceneRepeater.count > 0 && room.st.reachable
                        width: parent.width
                        spacing: 6

                        Repeater {
                            id: sceneRepeater
                            model: HueService.scenes[room.modelData.id] || []

                            Rectangle {
                                id: chip
                                required property var modelData
                                readonly property bool current:
                                    room.st.on && HueService.lastScene[room.modelData.id] === modelData.id

                                width: chipText.implicitWidth + 18
                                height: 22; radius: 11
                                color: current ? Qt.rgba(root.accent.r, root.accent.g, root.accent.b, 0.22)
                                     : chipArea.containsMouse ? Colors.surface2 : Colors.surface1
                                border.width: 1
                                border.color: current ? root.accent : "transparent"
                                scale: chipArea.pressed ? 0.94 : 1
                                Behavior on scale        { NumberAnimation { duration: 90 } }
                                Behavior on color        { ColorAnimation  { duration: 150 } }
                                Behavior on border.color { ColorAnimation  { duration: 150 } }

                                Text {
                                    id: chipText
                                    anchors.centerIn: parent
                                    text: chip.modelData.name
                                    font.pixelSize: 10; font.family: "JetBrainsMono Nerd Font"
                                    color: chip.current ? root.accent : Colors.subtext0
                                    Behavior on color { ColorAnimation { duration: 150 } }
                                }

                                MouseArea {
                                    id: chipArea
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: HueService.recallScene(room.modelData.id, chip.modelData.id)
                                }
                            }
                        }
                    }

                    // Individual lights
                    Column {
                        visible: room.expanded
                        width: parent.width
                        spacing: 4

                        Rectangle { width: parent.width; height: 1; color: Colors.surface1 }

                        Repeater {
                            model: room.expanded ? room.modelData.lightIds : []

                            Item {
                                id: lightRow
                                required property string modelData
                                readonly property var light: HueService.lights[modelData]
                                    || ({ name: "", on: false, bri: 0, reachable: false, dimmable: false })
                                readonly property bool lit: light.on && light.reachable

                                width: roomCol.width
                                height: 26

                                Text {
                                    id: lightName
                                    anchors { left: parent.left; verticalCenter: parent.verticalCenter }
                                    width: parent.width * 0.38
                                    text: lightRow.light.name
                                    font.pixelSize: 11; font.family: "JetBrainsMono Nerd Font"
                                    color: !lightRow.light.reachable ? Colors.overlay0
                                         : lightRow.lit ? Colors.text : Colors.subtext0
                                    elide: Text.ElideRight
                                }

                                HueSlider {
                                    visible: lightRow.light.dimmable && lightRow.light.reachable
                                    anchors {
                                        left: lightName.right; leftMargin: 8
                                        right: lightSwitch.left; rightMargin: 10
                                        verticalCenter: parent.verticalCenter
                                    }
                                    value: lightRow.light.bri
                                    accent: root.accent
                                    lit: lightRow.lit
                                    onCommit: v => HueService.setLightBri(lightRow.modelData, v)
                                }

                                Text {
                                    visible: !lightRow.light.reachable
                                    anchors { left: lightName.right; leftMargin: 8; verticalCenter: parent.verticalCenter }
                                    text: "unreachable"
                                    font.pixelSize: 10; font.family: "JetBrainsMono Nerd Font"
                                    color: Colors.overlay0
                                }

                                HueSwitch {
                                    id: lightSwitch
                                    anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                                    small: true
                                    checked: lightRow.lit
                                    accent: root.accent
                                    enabled: lightRow.light.reachable
                                    onToggled: HueService.setLightOn(lightRow.modelData, !lightRow.lit)
                                }
                            }
                        }
                    }
                }
            }
        }

        Text {
            visible: HueService.status === "ready" && HueService.reachable
                     && HueService.roomInfo.length === 0
            text: "No lights found on the bridge"
            font.pixelSize: 11; font.family: "JetBrainsMono Nerd Font"
            color: Colors.overlay0
        }
    }

    // ── Pieces ───────────────────────────────────────────────────────────

    component HueSwitch: Item {
        id: sw
        property bool  checked: false
        property bool  small:   false
        property color accent:  Colors.yellow
        signal toggled

        width:  small ? 34 : 44
        height: small ? 18 : 24
        opacity: enabled ? 1 : 0.4
        scale: swArea.pressed ? 0.94 : 1
        Behavior on scale { NumberAnimation { duration: 90 } }

        Rectangle {
            anchors.fill: parent
            radius: height / 2
            color: sw.checked ? Qt.rgba(sw.accent.r, sw.accent.g, sw.accent.b, 0.25)
                 : swArea.containsMouse ? Colors.surface2 : Colors.surface1
            border.width: 1
            border.color: sw.checked ? sw.accent : Colors.surface2
            Behavior on color        { ColorAnimation { duration: 200 } }
            Behavior on border.color { ColorAnimation { duration: 200 } }
        }

        Rectangle {
            width: sw.height - 8; height: width; radius: width / 2
            anchors.verticalCenter: parent.verticalCenter
            x: sw.checked ? sw.width - width - 4 : 4
            color: sw.checked ? sw.accent : Colors.overlay1
            Behavior on x     { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
            Behavior on color { ColorAnimation  { duration: 200 } }
        }

        MouseArea {
            id: swArea
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: sw.toggled()
        }
    }

    // Brightness slider. Shows its own value while dragged, so polls can't
    // yank the handle around; commits live (throttled) and on release.
    component HueSlider: Item {
        id: sl
        property real  value:  0            // 0..1, from the service
        property bool  lit:    true         // dim the fill when the light is off
        property color accent: Colors.yellow
        signal commit(real v)

        property real _drag: 0
        readonly property real shown: slArea.pressed ? _drag : value

        implicitHeight: 16
        opacity: enabled ? 1 : 0.4

        Rectangle {
            id: track
            anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter }
            height: 5; radius: 3
            color: Colors.surface1

            Rectangle {
                width: handle.x + handle.width / 2
                height: parent.height; radius: parent.radius
                color: sl.lit || slArea.pressed ? sl.accent : Colors.overlay0
                Behavior on color { ColorAnimation { duration: 200 } }
            }
        }

        Rectangle {
            id: handle
            width: slArea.pressed ? 16 : (slArea.containsMouse ? 14 : 12)
            height: width; radius: width / 2
            anchors.verticalCenter: parent.verticalCenter
            x: sl.shown * (sl.width - width)
            color: sl.lit || slArea.pressed ? sl.accent : Colors.overlay1
            Behavior on width { NumberAnimation { duration: 100 } }
            Behavior on color { ColorAnimation  { duration: 200 } }
        }

        Timer {
            id: throttle
            interval: 400
            onTriggered: sl.commit(sl._drag)
        }

        MouseArea {
            id: slArea
            anchors.fill: parent
            hoverEnabled: true
            preventStealing: true           // keep the drag inside a Flickable
            cursorShape: Qt.PointingHandCursor

            // (not "track" — that is the id of the track Rectangle and ids win)
            function follow(mx) {
                sl._drag = Math.max(0.01, Math.min(1, (mx - 6) / Math.max(1, sl.width - 12)))
            }
            onPressed:  mouse => follow(mouse.x)
            onPositionChanged: mouse => {
                if (!pressed) return
                follow(mouse.x)
                if (!throttle.running) throttle.start()
            }
            onReleased: { throttle.stop(); sl.commit(sl._drag) }
            onWheel: wheel => {
                sl.commit(Math.max(0.01, Math.min(1, sl.value + (wheel.angleDelta.y > 0 ? 0.1 : -0.1))))
            }
        }
    }

    component HueButton: Rectangle {
        id: btn
        property string label:   ""
        property bool   busy:    false
        property bool   primary: false
        signal clicked

        width: btnRow.implicitWidth + 24
        height: 26; radius: 13
        color: primary ? Qt.rgba(root.accent.r, root.accent.g, root.accent.b, btnArea.containsMouse ? 0.3 : 0.18)
             : btnArea.containsMouse ? Colors.surface2 : Colors.surface1
        border.width: 1
        border.color: primary ? root.accent : Colors.surface2
        scale: btnArea.pressed ? 0.95 : 1
        Behavior on scale { NumberAnimation { duration: 90 } }
        Behavior on color { ColorAnimation  { duration: 150 } }

        Row {
            id: btnRow
            anchors.centerIn: parent
            spacing: 6

            Spinner {
                visible: btn.busy
                anchors.verticalCenter: parent.verticalCenter
                width: 10; height: 10
                color: btn.primary ? root.accent : Colors.subtext0
                running: btn.busy
            }

            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: btn.label
                font.pixelSize: 10; font.family: "JetBrainsMono Nerd Font"
                color: btn.primary ? root.accent : Colors.subtext0
            }
        }

        MouseArea {
            id: btnArea
            anchors.fill: parent
            hoverEnabled: true
            enabled: !btn.busy
            cursorShape: Qt.PointingHandCursor
            onClicked: btn.clicked()
        }
    }
}
