import Quickshell
import QtQuick
import Qs
import "../.." 1.0
import "../common"

PopupWindow {
    id: root

    name: "network"
    panelWidth: 300
    contentSpacing: 10
    onOpenChanged: if (open) NetworkService.refresh()

    // Header row: NETWORK label + WiFi toggle
    Row {
        width: parent.width

        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: "NETWORK"
            font.pixelSize: 10; font.letterSpacing: 2
            font.family: Colors.fontFamily
            color: Colors.overlay1
        }

        Item { width: parent.width - parent.children[0].width - wifiSwitch.width - 8; height: 1 }

        // WiFi on/off — flips immediately; the spinner shows it is still settling
        ToggleSwitch {
            id: wifiSwitch
            anchors.verticalCenter: parent.verticalCenter
            checked: NetworkService.wifiEnabled !== NetworkService.toggling
            busy: NetworkService.toggling
            enabled: !NetworkService.busy || NetworkService.toggling
            accent: Colors.green
            onToggled: NetworkService.toggleWifi()
        }
    }

    // Network list
    Repeater {
        model: NetworkService.networks.slice(0, 8)

        Item {
            id: netItem
            required property var modelData
            readonly property bool pending: NetworkService.pendingSsid === modelData.ssid
            width: root.contentWidth
            implicitHeight: 32

            // Signal icon
            Text {
                id: sigIcon
                anchors { left: parent.left; verticalCenter: parent.verticalCenter }
                text: {
                    const s = netItem.modelData.signal
                    if (s >= 80) return "󰤨"
                    if (s >= 60) return "󰤥"
                    if (s >= 40) return "󰤢"
                    if (s >= 20) return "󰤟"
                    return "󰤯"
                }
                font.pixelSize: 16; font.family: Colors.fontFamily
                color: netItem.modelData.active ? Colors.green : Colors.overlay1
            }

            // Lock icon for secured networks
            Text {
                anchors {
                    left: sigIcon.right; leftMargin: 4
                    verticalCenter: parent.verticalCenter
                }
                visible: netItem.modelData.secured
                text: "󰌾"
                font.pixelSize: 10; font.family: Colors.fontFamily
                color: Colors.overlay0
            }

            // SSID
            Text {
                anchors {
                    left: sigIcon.right; leftMargin: netItem.modelData.secured ? 18 : 6
                    right: connectNetBtn.left; rightMargin: 8
                    verticalCenter: parent.verticalCenter
                }
                text: netItem.modelData.ssid
                font.pixelSize: 12; font.family: Colors.fontFamily
                font.weight: netItem.modelData.active ? Font.Medium : Font.Normal
                color: netItem.modelData.active ? Colors.text : Colors.subtext0
                elide: Text.ElideRight
            }

            // Connect/disconnect button
            Rectangle {
                id: connectNetBtn
                anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                width: 56; height: 22; radius: 11
                color: netItem.pending ? Colors.surface0
                     : netItem.modelData.active ? Colors.green
                     : connectNetArea.containsMouse && !NetworkService.busy ? Colors.surface1
                     : Colors.surface0
                border.width: 1
                border.color: netItem.modelData.active || netItem.pending ? Colors.green : Colors.surface2
                // Other rows dim while one is working
                opacity: NetworkService.busy && !netItem.pending ? 0.5 : 1
                scale: connectNetArea.pressed ? 0.94 : 1
                Behavior on scale   { NumberAnimation { duration: 90 } }
                Behavior on color   { ColorAnimation  { duration: 150 } }
                Behavior on opacity { NumberAnimation { duration: 150 } }

                Text {
                    anchors.centerIn: parent
                    visible: !netItem.pending
                    text: netItem.modelData.active ? "Disconnect" : "Connect"
                    font.pixelSize: 9; font.family: Colors.fontFamily
                    color: netItem.modelData.active ? Colors.base : Colors.subtext0
                }

                Spinner {
                    anchors.centerIn: parent
                    width: 12; height: 12
                    color: Colors.green
                    running: netItem.pending
                }

                MouseArea {
                    id: connectNetArea
                    anchors.fill: parent
                    hoverEnabled: true
                    enabled: !NetworkService.busy
                    cursorShape: Qt.PointingHandCursor
                    onClicked: netItem.modelData.active
                               ? NetworkService.disconnect(netItem.modelData.ssid)
                               : NetworkService.connect(netItem.modelData.ssid)
                }
            }
        }
    }

    // Empty/loading states
    Text {
        visible: NetworkService.loading
        text: "Loading…"
        font.pixelSize: 11; font.family: Colors.fontFamily
        color: Colors.overlay0
    }

    Text {
        visible: !NetworkService.loading && NetworkService.networks.length === 0 && NetworkService.wifiEnabled
        text: "No networks found"
        font.pixelSize: 11; font.family: Colors.fontFamily
        color: Colors.overlay0
    }

    // Rescan button
    Rectangle {
        width: parent.width; height: 30; radius: 8
        color: Colors.surface0
        border.width: 1
        border.color: Colors.surface1
        visible: NetworkService.wifiEnabled

        Row {
            anchors.centerIn: parent
            spacing: 6

            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: NetworkService.scanning ? "󰑐" : "󰑐"
                font.pixelSize: 13; font.family: Colors.fontFamily
                color: Colors.subtext0

                RotationAnimation on rotation {
                    running: NetworkService.scanning
                    loops: Animation.Infinite
                    from: 0; to: 360; duration: 1000
                }
            }

            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: NetworkService.scanning ? "Scanning…" : "Rescan"
                font.pixelSize: 11; font.family: Colors.fontFamily
                color: Colors.subtext0
            }
        }

        MouseArea {
            anchors.fill: parent
            enabled: !NetworkService.scanning
            onClicked: NetworkService.rescan()
        }
    }
}
