import Quickshell
import Quickshell.Widgets
import Quickshell.Services.Mpris
import QtQuick
import Qt5Compat.GraphicalEffects
import Qs
import "../.." 1.0
import "../common"

// Media pill. With a player on the bus: album art, transport controls and the
// track. With none: the pinned sources (MediaService.pinned) as start buttons.
// Clicking the pill itself opens the media popup in both cases.
Item {
    id: root
    implicitHeight: parent.height
    implicitWidth: pill.implicitWidth

    signal popupToggled

    readonly property var         source:  MediaService.current
    readonly property MprisPlayer player:  MediaService.player
    readonly property bool        playing: MediaService.playing
    readonly property bool        idle:    player === null
    readonly property color       accent:  source && source.color ? source.color : Colors.mauve
    readonly property string      artUrl:  player ? (player.trackArtUrl || "") : ""

    Rectangle {
        id: pill
        anchors.verticalCenter: parent.verticalCenter
        implicitWidth: (root.idle ? idleRow.implicitWidth : row.implicitWidth) + 18
        height: Colors.pillHeight
        radius: 10
        color: bgArea.containsMouse ? Qt.lighter(Colors.surface0, 1.35) : Colors.surface0
        clip: true
        border.width: 1
        border.color: root.playing ? Qt.rgba(root.accent.r, root.accent.g, root.accent.b, 0.7)
                                   : "transparent"

        Behavior on color         { ColorAnimation  { duration: 150 } }
        Behavior on border.color  { ColorAnimation  { duration: 300 } }
        Behavior on implicitWidth { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }

        // Background click toggles the popup; the controls on top take their own clicks
        MouseArea {
            id: bgArea
            anchors.fill: parent
            hoverEnabled: true
            onClicked: root.popupToggled()
        }

        // Subtle album art fill behind text
        Image {
            anchors.fill: parent
            source: root.artUrl
            fillMode: Image.PreserveAspectCrop
            opacity: 0.12
            asynchronous: true
        }

        // ── Nothing running: start buttons ──────────────────────────────
        Row {
            id: idleRow
            visible: root.idle
            anchors.centerIn: parent
            spacing: 4

            Text {
                anchors.verticalCenter: parent.verticalCenter
                rightPadding: 2
                text: "󰝚"
                font.pixelSize: 14
                font.family: Colors.fontFamily
                color: Colors.overlay1
            }

            Repeater {
                model: root.idle ? MediaService.sources : []

                delegate: Item {
                    id: launcher
                    required property var modelData
                    readonly property bool starting: MediaService.isStarting(modelData.key)

                    width: 24; height: 24
                    anchors.verticalCenter: parent.verticalCenter

                    Rectangle {
                        anchors.fill: parent
                        radius: 6
                        color: launchArea.containsMouse ? Colors.surface2 : "transparent"
                        Behavior on color { ColorAnimation { duration: 100 } }
                    }

                    IconImage {
                        id: launchIcon
                        anchors.centerIn: parent
                        implicitSize: 16
                        source: launcher.modelData.icon
                        visible: launcher.modelData.icon !== "" && status === Image.Ready && !launcher.starting
                        opacity: launchArea.containsMouse ? 1.0 : 0.7
                        Behavior on opacity { NumberAnimation { duration: 100 } }
                    }

                    Text {
                        anchors.centerIn: parent
                        visible: !launchIcon.visible && !launcher.starting
                        text: launcher.modelData.glyph
                        font.pixelSize: 15
                        font.family: Colors.fontFamily
                        color: launchArea.containsMouse ? launcher.modelData.color : Colors.subtext0
                    }

                    Spinner {
                        anchors.centerIn: parent
                        width: 14; height: 14
                        color: launcher.modelData.color
                        running: launcher.starting
                    }

                    MouseArea {
                        id: launchArea
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: MediaService.launch(launcher.modelData.key)
                    }
                }
            }
        }

        // ── A player is running ─────────────────────────────────────────
        Row {
            id: row
            visible: !root.idle
            anchors.centerIn: parent
            spacing: 6

            // Circular album art + radial equalizer ring
            Item {
                id: artWrap
                width: 34; height: 34
                anchors.verticalCenter: parent.verticalCenter

                Repeater {
                    model: 16
                    delegate: Item {
                        anchors.centerIn: parent
                        width: 0; height: 0
                        rotation: index * 22.5

                        Rectangle {
                            id: bar
                            property real barH: 1
                            width: 2
                            height: barH
                            x: -1
                            y: -(12 + barH)
                            radius: 1
                            color: root.accent
                            opacity: root.playing ? 1.0 : 0.25
                            Behavior on opacity { NumberAnimation { duration: 200 } }

                            SequentialAnimation on barH {
                                running: root.playing
                                loops: Animation.Infinite
                                onRunningChanged: if (!running) bar.barH = 1
                                NumberAnimation {
                                    to: 1 + (index % 3) * 1.5
                                    duration: 260 + (index * 37) % 180
                                    easing.type: Easing.InOutSine
                                }
                                NumberAnimation {
                                    to: 4 - (index % 2)
                                    duration: 260 + ((index + 5) * 43) % 180
                                    easing.type: Easing.InOutSine
                                }
                            }
                        }
                    }
                }

                Item {
                    anchors.centerIn: parent
                    width: 22; height: 22

                    Rectangle {
                        anchors.fill: parent
                        radius: 11
                        color: Colors.surface1
                    }

                    Image {
                        id: pillArtImg
                        anchors.fill: parent
                        source: root.artUrl
                        fillMode: Image.PreserveAspectCrop
                        asynchronous: true
                        visible: root.artUrl !== ""
                        layer.enabled: true
                        layer.effect: OpacityMask {
                            maskSource: Rectangle {
                                width: 22; height: 22
                                radius: 11
                            }
                        }
                    }

                    Text {
                        anchors.centerIn: parent
                        visible: root.artUrl === ""
                        text: root.source ? root.source.glyph : "󰝚"
                        font.pixelSize: 11
                        font.family: Colors.fontFamily
                        color: Colors.overlay1
                    }
                }
            }

            Row {
                anchors.verticalCenter: parent.verticalCenter
                spacing: 0

                BarCtrl {
                    icon: "󰒮"
                    size: 14
                    canUse: root.player !== null && root.player.canGoPrevious
                    textColor: Colors.subtext1
                    onTap: root.player.previous()
                }

                BarCtrl {
                    icon: root.playing ? "󰏤" : "󰐊"
                    size: 15
                    canUse: root.player !== null && root.player.canTogglePlaying
                    textColor: root.playing ? root.accent : Colors.text
                    onTap: root.player.togglePlaying()
                }

                BarCtrl {
                    icon: "󰒭"
                    size: 14
                    canUse: root.player !== null && root.player.canGoNext
                    textColor: Colors.subtext1
                    onTap: root.player.next()
                }
            }

            // Title, then the artist in a quieter colour. Both are capped and
            // elided, so a long title can't push the rest of the bar around.
            Row {
                anchors.verticalCenter: parent.verticalCenter
                spacing: 7

                Text {
                    readonly property string title: root.player ? (root.player.trackTitle || "") : ""
                    width: Math.min(implicitWidth, 190)
                    text: title || (root.source ? root.source.name : "")
                    font.pixelSize: 12
                    font.family: Colors.fontFamily
                    color: title ? Colors.text : Colors.subtext0
                    elide: Text.ElideRight
                }

                Text {
                    visible: text !== ""
                    width: Math.min(implicitWidth, 130)
                    text: root.player ? (root.player.trackArtist || "") : ""
                    font.pixelSize: 12
                    font.family: Colors.fontFamily
                    color: Colors.overlay1
                    elide: Text.ElideRight
                }
            }
        }
    }

    // Icon button for the transport controls
    component BarCtrl: Item {
        id: ctrl
        property string icon: ""
        property real   size: 14
        property bool   canUse: true
        property color  textColor: Colors.text
        signal tap

        width: 24; height: 24
        anchors.verticalCenter: parent ? parent.verticalCenter : undefined
        opacity: canUse ? 1.0 : 0.35

        Rectangle {
            anchors.fill: parent
            radius: 12
            color: ctrl.canUse && ctrlArea.containsMouse ? Colors.surface2 : "transparent"
            Behavior on color { ColorAnimation { duration: 100 } }
        }

        Text {
            anchors.centerIn: parent
            text: ctrl.icon
            font.pixelSize: ctrl.size
            font.family: Colors.fontFamily
            color: ctrl.textColor
        }

        // Swallows the click even when disabled, so a dead button doesn't open the popup
        MouseArea {
            id: ctrlArea
            anchors.fill: parent
            hoverEnabled: true
            onClicked: if (ctrl.canUse) ctrl.tap()
        }
    }
}
