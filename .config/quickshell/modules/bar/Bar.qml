import Quickshell
import Quickshell.Wayland
import Quickshell.Io
import Quickshell.Bluetooth
import QtQuick
import QtQuick.Layouts
import Qs
import "../.." 1.0
import "../common"

PanelWindow {
    id: root

    required screen

    implicitHeight: 44

    anchors {
        top: true
        left: true
        right: true
    }

    // Reserve space — windows won't overlap the bar
    exclusionMode: ExclusionMode.Auto

    color: "transparent"

    // WindowTitle anchored to the fixed bar height
    WindowTitle {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.verticalCenter: parent.verticalCenter
        height: parent.height
    }

    // Background
    Rectangle {
        anchors.fill: parent
        color: "transparent"

        RowLayout {
            anchors { fill: parent; leftMargin: 8; rightMargin: 8 }
            spacing: 0

            // ── Left ─────────────────────────────────────────────────
            Row {
                spacing: 8
                Layout.alignment: Qt.AlignVCenter

                WorkspacesWidget {
                    barScreen: root.screen
                    height: root.height
                }

                BarMediaWidget {
                    id: mediaWidget
                    height: root.height
                    onPopupToggled: {
                        Popups.toggle("media", mediaWidget.mapToItem(null, 0, 0).x, root.screen)
                    }
                }
            }

            // ── Spacer ────────────────────────────────────────────────
            Item { Layout.fillWidth: true }

            // ── Right ─────────────────────────────────────────────────
            Row {
                spacing: 6
                Layout.alignment: Qt.AlignVCenter

                // Recording indicator — only visible while recording
                RecordingPill {
                    height: root.height
                    visible: RecorderService.running
                }

                // Hue lights — click: popup, right-click: everything on/off
                HuePill {
                    height: root.height
                    onClicked: (x) => {
                        Popups.toggle("hue", x, root.screen)
                    }
                }

                // VPN indicator
                VPNPill {
                    id: vpnPillInst
                    height: root.height
                    onClicked: (x) => {
                        Popups.toggle("vpn", x, root.screen)
                    }
                }

                // Network indicator
                NetworkPill {
                    height: root.height
                    onClicked: (x) => {
                        Popups.toggle("network", x, root.screen)
                    }
                }

                // Bluetooth indicator
                BluetoothPill {
                    height: root.height
                    onClicked: (x) => {
                        Popups.toggle("bluetooth", x, root.screen)
                    }
                }

                UPowerDevice {
                    height: root.height
                    nativePath: "/org/bluez/hci0/dev_68_6C_E6_73_39_C9"
                    icon: "󰊴"
                }

                UPowerDevice {
                    height: root.height
                    nativePath: "/org/bluez/hci0/dev_AC_80_0A_22_A8_F9"
                    icon: "󱡏"
                }

                UPowerDevice {
                    height: root.height
                    nativePath: "hidpp_battery_9"
                    icon: "󰍽"
                }

                VolumeWidget {
                    height: root.height
                    onPopupRequested: (x) => {
                        Popups.toggle("audio", x, root.screen)
                    }
                }

                MicWidget {
                    height: root.height
                }

                // Weather pill
                StatPill {
                    height: root.height
                    visible: WeatherService.hasData
                    icon: WeatherService.currentIcon
                    iconColor: Colors.sapphire
                    iconSize: 14
                    value: WeatherService.currentTemp + "°"
                }

                // CPU pill
                StatPill {
                    height: root.height
                    icon: {
                        const p = SystemInfo ? SystemInfo.cpuPercent : 0
                        if (p >= 80) return "󰻘"
                        return "󰘚"
                    }
                    iconColor: {
                        const p = SystemInfo ? SystemInfo.cpuPercent : 0
                        if (p >= 80) return Colors.red
                        if (p >= 40) return Colors.yellow
                        return Colors.blue
                    }
                    value: SystemInfo ? Math.round(SystemInfo.cpuPercent) + "%" : "—%"
                }

                // RAM pill
                StatPill {
                    height: root.height
                    icon: "󰍛"
                    iconColor: Colors.mauve
                    value: SystemInfo ? Math.round(SystemInfo.ramPercent) + "%" : "—%"
                }

                // Temperature pill
                StatPill {
                    height: root.height
                    icon: SystemInfo && SystemInfo.tempCelsius >= 80 ? "󰈸" : "󰔏"
                    iconColor: SystemInfo && SystemInfo.tempCelsius >= 80 ? Colors.red : Colors.peach
                    value: SystemInfo ? SystemInfo.tempCelsius + "°" : "—°"
                }

                // Notification history — lights up while there is something new
                NotifPill {
                    height: root.height
                    onClicked: (x) => {
                        Popups.toggle("notifications", x, root.screen)
                    }
                }

                // Clock pill
                ClockPill {
                    height: root.height
                }

                // Tray pill
                BarPill {
                    height: root.height
                    padding: 16

                    TrayWidget {
                        height: Colors.pillHeight
                        barWindow: root
                    }
                }

                // Power menu toggle pill
                BarPill {
                    id: powerPill
                    height: root.height
                    padding: 24
                    interactive: true

                    readonly property bool menuOpen: Popups.current === "power"
                    fill: menuOpen ? Qt.rgba(Colors.red.r, Colors.red.g, Colors.red.b, 0.2) : Colors.surface0
                    onClicked: Popups.toggle("power", 0, root.screen)

                    Text {
                        text: "󰐥"
                        font.family: Colors.fontFamily
                        font.pixelSize: 16
                        color: powerPill.menuOpen ? Colors.red : Colors.subtext0
                        Behavior on color { ColorAnimation { duration: 120 } }
                    }
                }
            }
        }
    }
}
