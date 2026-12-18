import Quickshell
import Quickshell.Wayland
import QtQuick
import Qs
import "../.." 1.0
import "../hue"

PanelWindow {
    id: root

    property bool open: false

    visible: open || hideTimer.running
    onOpenChanged: {
        if (!open) hideTimer.start()
        // Opening or closing with the list in view counts as having seen it
        if (!notifications.collapsed) NotificationService.markRead()
    }

    // Which sections are folded (data/sidebar.json)
    SectionStore { id: sections }

    Timer {
        id: hideTimer
        interval: 280
        repeat: false
    }

    implicitWidth: 400

    anchors {
        right: true
        top: true
        bottom: true
    }

    exclusionMode: ExclusionMode.Ignore
    focusable: true
    color: "transparent"

    Rectangle {
        id: panel
        anchors {
            top: parent.top
            bottom: parent.bottom
            right: parent.right
        }
        width: root.width
        color: Colors.base

        property real slideX: root.open ? 0 : root.width
        transform: Translate { x: panel.slideX }
        Behavior on slideX {
            NumberAnimation { duration: 260; easing.type: Easing.OutCubic }
        }

        Rectangle {
            anchors { left: parent.left; top: parent.top; bottom: parent.bottom }
            width: 1
            color: Colors.surface1
        }

        // Scrollable content area
        Flickable {
            id: scrollArea
            anchors {
                top: parent.top; topMargin: 14
                left: parent.left; leftMargin: 14
                right: parent.right; rightMargin: 14
                bottom: footer.top; bottomMargin: 8
            }
            contentHeight: content.implicitHeight
            clip: true

            Column {
                id: content
                width: scrollArea.width
                spacing: 16

                Clock {
                    width: parent.width
                    active: root.open
                }

                Section {
                    width: parent.width
                    store: sections; key: "calendar"
                    label: calendar.title
                    accent: Colors.blue

                    Calendar { id: calendar; width: parent.width }
                }

                Section {
                    id: notifications
                    visible: NotificationService.history.length > 0
                    width: parent.width
                    store: sections; key: "notifications"
                    label: "NOTIFICATIONS"
                    accent: Colors.peach
                    summary: NotificationService.history.length
                             + (NotificationService.unread > 0 ? "  ·  " + NotificationService.unread + " new" : "")

                    actions: Text {
                        text: "Clear"
                        font.pixelSize: 11
                        font.family: Colors.fontFamily
                        color: clearArea.containsMouse ? Colors.text : Colors.overlay1

                        MouseArea {
                            id: clearArea
                            anchors { fill: parent; margins: -4 }
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: NotificationService.clearAll()
                        }
                    }

                    NotifWidget { width: parent.width; active: root.open }
                }

                Section {
                    width: parent.width
                    store: sections; key: "system"
                    label: "SYSTEM"
                    accent: Colors.blue
                    summary: "CPU " + Math.round(SystemInfo.cpuPercent) + "%  ·  RAM " + Math.round(SystemInfo.ramPercent) + "%"

                    SystemStats { width: parent.width }
                }

                Section {
                    width: parent.width
                    store: sections; key: "display"
                    label: "DISPLAY"
                    accent: Colors.peach
                    summary: (brightness.available ? Math.round(brightness.percent * 100) + "%  ·  " : "")
                             + "Night light " + (nightLight.running ? "on" : "off")

                    BrightnessWidget { id: brightness; width: parent.width; active: root.open }
                    WlsunsetWidget   { id: nightLight; width: parent.width; active: root.open }
                }

                Section {
                    width: parent.width
                    store: sections; key: "screensaver"
                    label: "SCREENSAVER"
                    accent: Colors.mauve
                    summary: idleInhibit.summary

                    IdleInhibitWidget { id: idleInhibit; width: parent.width; active: root.open }
                }

                Section {
                    id: lights
                    width: parent.width
                    store: sections; key: "lights"
                    label: "LIGHTS"
                    accent: Colors.yellow
                    summary: HueService.status !== "ready" ? ""
                           : HueService.roomsOn === 0 ? "All off"
                           : HueService.roomsOn + (HueService.roomsOn === 1 ? " room on" : " rooms on")

                    HueControls { width: parent.width; active: root.open && !lights.collapsed }
                }

                Section {
                    width: parent.width
                    store: sections; key: "weather"
                    label: "WEATHER"
                    accent: Colors.sapphire
                    summary: (WeatherService.hasData
                              ? WeatherService.currentIcon + "  " + WeatherService.currentTemp + "°C  ·  " + WeatherService.currentDesc
                              : "")
                             + (RainService.hasRain ? "  ·  rain soon" : "")

                    WeatherWidget { width: parent.width }
                    RainWidget    { width: parent.width }
                }
            }
        }

        Item {
            id: footer
            anchors {
                left: parent.left
                right: parent.right
                bottom: parent.bottom
                margins: 14
            }
            implicitHeight: powerBtns.implicitHeight
            height: implicitHeight

            PowerButtons {
                id: powerBtns
                width: parent.width
            }
        }
    }
}
