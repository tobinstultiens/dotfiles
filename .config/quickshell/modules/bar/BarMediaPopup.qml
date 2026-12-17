import Quickshell
import Quickshell.Widgets
import Quickshell.Services.Mpris
import QtQuick
import QtQuick.Shapes
import Qt5Compat.GraphicalEffects
import Qs
import "../.." 1.0
import "../common"

// Media popup — slides down from the bar on the left side.
// Top: the current source (MediaService.current) with art, seek bar and
// transport controls. Bottom: every source, to switch between the running
// ones and to start the pinned ones that aren't.
PopupWindow {
    id: root

    name: "media"
    panelWidth: 300
    contentSpacing: 0

    readonly property var         source:  MediaService.current
    readonly property MprisPlayer player:  MediaService.player
    readonly property bool        playing: MediaService.playing
    readonly property color       accent:  source && source.color ? source.color : Colors.mauve
    readonly property string      artUrl:  player ? (player.trackArtUrl || "") : ""
    readonly property bool        hasLength: player !== null && player.lengthSupported && player.length > 0
    readonly property real        progress: hasLength ? Math.min(1, player.position / player.length) : 0

    function formatTime(secs) {
        if (!secs || secs <= 0) return "0:00"
        const m = Math.floor(secs / 60)
        const s = Math.floor(secs % 60)
        return m + ":" + (s < 10 ? "0" + s : s)
    }

    // Tick position forward while popup is open and player is playing
    Timer {
        interval: 1000
        running: root.open && root.playing
        repeat: true
        onTriggered: if (root.player) root.player.positionChanged()
    }

    // ── Current source ──────────────────────────────────────────────
    Column {
        visible: root.player !== null
        width: parent.width
        spacing: 0

        // Source name + equalizer
        Row {
            spacing: 6
            anchors.horizontalCenter: parent.horizontalCenter

            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: root.source ? root.source.name : ""
                font.pixelSize: 11
                font.family: Colors.fontFamily
                color: Colors.overlay1
            }

            EqualizerBars {
                anchors.verticalCenter: parent.verticalCenter
                playing: root.playing
                barColor: root.accent
            }
        }

        Item { width: 1; height: 10 }

        // Album art with circular progress ring + radial bars.
        // Art: 150×150 circle, progress ring radius 85, bars 92–102px
        // Container: 210×210  (2 × (102+3) padding)
        Item {
            id: artContainer
            width: 210; height: 210
            anchors.horizontalCenter: parent.horizontalCenter

            // 32 radial bars just outside the progress ring
            Repeater {
                model: 32
                delegate: Item {
                    anchors.centerIn: parent
                    width: 0; height: 0
                    rotation: index * 11.25

                    Rectangle {
                        id: popupBar
                        property bool playing: root.open && root.playing
                        property real barH: 2
                        width: 3
                        height: barH
                        x: -1
                        y: -(92 + barH)
                        radius: 1
                        color: root.accent
                        opacity: playing ? 1.0 : 0.25
                        Behavior on opacity { NumberAnimation { duration: 200 } }

                        SequentialAnimation on barH {
                            running: popupBar.playing
                            loops: Animation.Infinite
                            onRunningChanged: if (!running) popupBar.barH = 2
                            NumberAnimation {
                                to: 2 + (index % 5) * 1.8
                                duration: 300 + (index * 41) % 220
                                easing.type: Easing.InOutSine
                            }
                            NumberAnimation {
                                to: 9 - (index % 4) * 1.6
                                duration: 300 + ((index + 7) * 53) % 220
                                easing.type: Easing.InOutSine
                            }
                        }
                    }
                }
            }

            // Background ring (full circle)
            Shape {
                anchors.fill: parent
                preferredRendererType: Shape.CurveRenderer
                ShapePath {
                    strokeColor: Colors.surface1
                    strokeWidth: 4
                    fillColor: "transparent"
                    capStyle: ShapePath.RoundCap
                    PathAngleArc {
                        centerX: 105; centerY: 105
                        radiusX: 85; radiusY: 85
                        startAngle: -90; sweepAngle: 360
                    }
                }
            }

            // Progress arc (caelestia-style)
            Shape {
                anchors.fill: parent
                preferredRendererType: Shape.CurveRenderer
                visible: root.progress > 0.001
                ShapePath {
                    strokeColor: root.accent
                    strokeWidth: 4
                    fillColor: "transparent"
                    capStyle: ShapePath.RoundCap
                    PathAngleArc {
                        centerX: 105; centerY: 105
                        radiusX: 85; radiusY: 85
                        startAngle: -90
                        sweepAngle: 360 * root.progress
                        Behavior on sweepAngle {
                            NumberAnimation { duration: 1000; easing.type: Easing.Linear }
                        }
                    }
                }
            }

            // Circular album art
            Item {
                width: 150; height: 150
                anchors.centerIn: parent

                Rectangle {
                    anchors.fill: parent
                    color: Colors.surface0
                    radius: 75
                }

                Image {
                    anchors.fill: parent
                    source: root.artUrl
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                    visible: root.artUrl !== ""
                    layer.enabled: true
                    layer.effect: OpacityMask {
                        maskSource: Rectangle {
                            width: 150; height: 150
                            radius: 75
                        }
                    }
                }

                Text {
                    anchors.centerIn: parent
                    visible: root.artUrl === ""
                    text: root.source ? root.source.glyph : "󰝚"
                    font.pixelSize: 44
                    font.family: Colors.fontFamily
                    color: Colors.overlay0
                }
            }
        }

        Item { width: 1; height: 12 }

        // Title
        Text {
            readonly property string title: root.player ? (root.player.trackTitle || "") : ""
            width: parent.width
            text: title || "Nothing loaded"
            font.pixelSize: 15
            font.weight: Font.Medium
            font.family: Colors.fontFamily
            color: title ? Colors.text : Colors.overlay1
            elide: Text.ElideRight
            horizontalAlignment: Text.AlignHCenter
        }

        Item { width: 1; height: 4 }

        // Artist
        Text {
            visible: text !== ""
            width: parent.width
            text: root.player ? (root.player.trackArtist || "") : ""
            font.pixelSize: 12
            font.family: Colors.fontFamily
            color: Colors.subtext0
            elide: Text.ElideRight
            horizontalAlignment: Text.AlignHCenter
        }

        Item { width: 1; height: 12 }

        // Seek bar: drag or click to jump (when the player allows it)
        Item {
            width: parent.width
            height: 20
            visible: root.hasLength

            Text {
                id: posLabel
                anchors { left: parent.left; verticalCenter: parent.verticalCenter }
                width: 34
                text: root.formatTime(seek.liveValue)
                font.pixelSize: 10
                font.family: Colors.fontFamily
                color: seek.pressed ? Colors.text : Colors.overlay1
            }

            ValueSlider {
                id: seek
                anchors {
                    left: posLabel.right; leftMargin: 6
                    right: lenLabel.left; rightMargin: 6
                    verticalCenter: parent.verticalCenter
                }
                from: 0
                to: root.hasLength ? root.player.length : 1
                value: root.hasLength ? Math.min(root.player.position, root.player.length) : 0
                accent: root.accent
                enabled: root.hasLength && root.player.canSeek && root.player.positionSupported
                onReleased: v => { if (root.player) root.player.position = v }
            }

            Text {
                id: lenLabel
                anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                width: 34
                horizontalAlignment: Text.AlignRight
                text: root.formatTime(root.player ? root.player.length : 0)
                font.pixelSize: 10
                font.family: Colors.fontFamily
                color: Colors.overlay1
            }
        }

        Item { width: 1; height: 8 }

        // Transport controls, flanked by shuffle and repeat when the player has them
        Row {
            id: controls
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: 6

            readonly property bool canControl: root.player !== null && root.player.canControl
            readonly property bool modes: root.player !== null
                && (root.player.shuffleSupported || root.player.loopSupported)

            PopupBtn {
                accent: root.accent
                visible: controls.modes
                small: true
                icon: "󰒝"
                active: controls.canControl && root.player.shuffleSupported
                lit: active && root.player.shuffle
                onTap: root.player.shuffle = !root.player.shuffle
            }
            PopupBtn {
                accent: root.accent
                icon: "󰒮"
                active: root.player !== null && root.player.canGoPrevious
                onTap: root.player.previous()
            }
            PopupBtn {
                accent: root.accent
                icon: root.playing ? "󰏤" : "󰐊"
                active: root.player !== null && root.player.canTogglePlaying
                large: true
                lit: active && root.playing
                onTap: root.player.togglePlaying()
            }
            PopupBtn {
                accent: root.accent
                icon: "󰒭"
                active: root.player !== null && root.player.canGoNext
                onTap: root.player.next()
            }
            PopupBtn {
                accent: root.accent
                visible: controls.modes
                small: true
                icon: root.player !== null && root.player.loopState === MprisLoopState.Track
                      ? "󰑘" : "󰑖"
                active: controls.canControl && root.player.loopSupported
                lit: active && root.player.loopState !== MprisLoopState.None
                // off → whole queue → this track → off
                onTap: root.player.loopState =
                           root.player.loopState === MprisLoopState.None     ? MprisLoopState.Playlist
                         : root.player.loopState === MprisLoopState.Playlist ? MprisLoopState.Track
                         : MprisLoopState.None
            }
        }

        Item { width: 1; height: 12 }

        Rectangle { width: parent.width; height: 1; color: Colors.surface1 }

        Item { width: 1; height: 12 }
    }

    // ── Nothing running ─────────────────────────────────────────────
    Column {
        visible: root.player === null
        width: parent.width
        spacing: 4
        bottomPadding: 14

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: "󰝚"
            font.pixelSize: 26
            font.family: Colors.fontFamily
            color: Colors.overlay0
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: "Nothing is playing"
            font.pixelSize: 13
            font.weight: Font.Medium
            font.family: Colors.fontFamily
            color: Colors.text
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: "Start a player to get going"
            font.pixelSize: 11
            font.family: Colors.fontFamily
            color: Colors.overlay1
        }
    }

    // ── Sources ─────────────────────────────────────────────────────
    Text {
        text: "SOURCES"
        font.pixelSize: 10; font.letterSpacing: 2
        font.family: Colors.fontFamily
        color: Colors.overlay1
    }

    Item { width: 1; height: 6 }

    Repeater {
        model: MediaService.sources
        delegate: SourceRow {
            width: root.contentWidth
            isCurrent: root.source !== null && root.source.key === modelData.key
        }
    }

    // One source: click to make it the current one, or to start it when it isn't running
    component SourceRow: Rectangle {
        id: sr

        required property var modelData
        readonly property MprisPlayer player: modelData.player
        readonly property bool  running:   player !== null
        readonly property bool  playing:   running && player.isPlaying
        readonly property bool  starting:  MediaService.isStarting(modelData.key)
        property bool isCurrent: false      // the controls above belong to this one
        readonly property color accent:    modelData.color ? modelData.color : Colors.mauve
        readonly property string subtitle: {
            if (starting) return "Starting…"
            if (!running) return "Not running"
            const title = player.trackTitle || ""
            if (!title) return playing ? "Playing" : "Nothing loaded"
            return player.trackArtist ? title + " — " + player.trackArtist : title
        }

        height: 40
        radius: 8
        color: isCurrent ? Colors.surface0
             : rowHover.hovered ? Qt.rgba(Colors.surface0.r, Colors.surface0.g, Colors.surface0.b, 0.5)
             : "transparent"
        Behavior on color { ColorAnimation { duration: 100 } }

        HoverHandler { id: rowHover }

        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: sr.running ? MediaService.select(sr.modelData.key)
                                  : MediaService.launch(sr.modelData.key)
        }

        // Marks the source the controls above belong to
        Rectangle {
            visible: sr.isCurrent
            anchors { left: parent.left; verticalCenter: parent.verticalCenter }
            width: 3; height: 18; radius: 2
            color: sr.accent
        }

        Item {
            id: iconBox
            anchors { left: parent.left; leftMargin: 11; verticalCenter: parent.verticalCenter }
            width: 20; height: 20
            opacity: sr.running ? 1.0 : 0.55

            IconImage {
                id: srcIcon
                anchors.fill: parent
                implicitSize: 20
                source: sr.modelData.icon
                visible: sr.modelData.icon !== "" && status === Image.Ready
            }

            Text {
                anchors.centerIn: parent
                visible: !srcIcon.visible
                text: sr.modelData.glyph
                font.pixelSize: 17
                font.family: Colors.fontFamily
                color: sr.accent
            }
        }

        Column {
            anchors {
                left: iconBox.right; leftMargin: 10
                right: action.left; rightMargin: 8
                verticalCenter: parent.verticalCenter
            }
            spacing: 1

            Text {
                width: parent.width
                text: sr.modelData.name
                font.pixelSize: 12
                font.family: Colors.fontFamily
                color: sr.running ? Colors.text : Colors.subtext0
                elide: Text.ElideRight
            }
            Text {
                width: parent.width
                text: sr.subtitle
                font.pixelSize: 10
                font.family: Colors.fontFamily
                color: sr.playing ? sr.accent : Colors.overlay1
                elide: Text.ElideRight
            }
        }

        Item {
            id: action
            anchors { right: parent.right; rightMargin: 6; verticalCenter: parent.verticalCenter }
            width: sr.running || sr.starting ? 28 : startLabel.implicitWidth + 16
            height: 28

            // Running: play/pause this source without switching to it
            Rectangle {
                anchors.fill: parent
                radius: 14
                visible: sr.running
                color: toggleArea.containsMouse ? Colors.surface1 : "transparent"
                Behavior on color { ColorAnimation { duration: 100 } }

                Text {
                    anchors.centerIn: parent
                    text: sr.playing ? "󰏤" : "󰐊"
                    font.pixelSize: 15
                    font.family: Colors.fontFamily
                    color: !sr.player || !sr.player.canTogglePlaying ? Colors.overlay0
                         : sr.playing ? sr.accent : Colors.subtext1
                }

                MouseArea {
                    id: toggleArea
                    anchors.fill: parent
                    hoverEnabled: true
                    onClicked: if (sr.player && sr.player.canTogglePlaying) sr.player.togglePlaying()
                }
            }

            // Not running: the whole row starts it, this only says so
            Rectangle {
                anchors { fill: parent; topMargin: 4; bottomMargin: 4 }
                radius: 10
                visible: !sr.running && !sr.starting
                color: "transparent"
                border.width: 1
                border.color: rowHover.hovered ? sr.accent : Colors.surface2
                Behavior on border.color { ColorAnimation { duration: 100 } }

                Text {
                    id: startLabel
                    anchors.centerIn: parent
                    text: "Start"
                    font.pixelSize: 10
                    font.family: Colors.fontFamily
                    color: rowHover.hovered ? sr.accent : Colors.subtext0
                }
            }

            Spinner {
                anchors.centerIn: parent
                width: 14; height: 14
                color: sr.accent
                running: sr.starting
            }
        }
    }

    component PopupBtn: Item {
        id: btn
        property string icon: ""
        property bool   active: true    // false = the player can't do this right now
        property bool   large:  false
        property bool   small:  false
        property bool   lit:    false   // drawn in `accent`: playing, shuffle on, …
        property color  accent: Colors.mauve
        signal tap

        width: large ? 46 : small ? 32 : 38; height: width
        anchors.verticalCenter: parent ? parent.verticalCenter : undefined

        Rectangle {
            anchors.fill: parent; radius: width / 2
            color: btn.large && btn.lit ? Qt.rgba(btn.accent.r, btn.accent.g, btn.accent.b, 0.18)
                 : btn.active && ma.containsMouse ? Colors.surface1
                 : "transparent"
            Behavior on color { ColorAnimation { duration: 100 } }
        }

        Text {
            anchors.centerIn: parent
            text: btn.icon
            font.pixelSize: btn.large ? 24 : btn.small ? 15 : 18
            font.family: Colors.fontFamily
            color: !btn.active ? Colors.overlay0
                 : btn.lit     ? btn.accent
                 : btn.small   ? Colors.subtext0
                 : Colors.text
        }

        MouseArea {
            id: ma
            anchors.fill: parent
            hoverEnabled: true
            onClicked: if (btn.active) btn.tap()
        }
    }
}
