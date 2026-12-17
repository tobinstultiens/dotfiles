//@ pragma UseQApplication
import Quickshell
import Quickshell.Io
import QtQuick
import "modules/sidebar"
import "modules/bar"
import "modules/wallpaper"
import "modules/notifications"
import "modules/osd"
import Qs

ShellRoot {
    // Shared state for the wallpaper picker
    QtObject { id: wps; property bool open: false }

    // Bar popups keep their open state in the Popups singleton.

    // One bar per screen
    Variants {
        model: Quickshell.screens
        Bar {
            required property var modelData
            screen: modelData
        }
    }

    // Bar popups (one instance each; they follow the bar that opened them)
    BarPowerMenu {}
    BarMediaPopup {}
    BarVPNPopup {}
    BarAudioPopup {}
    BarBluetoothPopup {}
    BarNetworkPopup {}
    BarHuePopup {}
    BarNotifPopup {}

    // One wallpaper renderer per screen — Layer.Background, dual-image crossfade
    Variants {
        model: Quickshell.screens
        WallpaperBackground {
            required property var modelData
            screen: modelData
        }
    }

    WallpaperPicker {
        open: wps.open
        onCloseRequested: wps.open = false
    }

    // Notification toasts — top-right below bar
    NotifPopups {}

    // On-screen display for volume/brightness
    OSD { id: osd }

    Sidebar {
        id: sidebar
    }

    // ── IPC Handlers ────────────────────────────────────────────────────

    IpcHandler {
        target: "osd"

        // Called from hyprland.conf brightness keybinds:
        //   qs ipc call osd brightness up
        //   qs ipc call osd brightness down
        function volumeApp(pct: string, muted: string, app: string): void {
            osd.showVolumeApp(parseInt(pct) / 100.0, muted === "1", app)
        }

        function brightness(direction: string): void {
            var step = 10
            var cur = 50  // fallback; brightnessctl reads actual value
            var cmd = direction === "up" ? "brightnessctl s 10%+" : "brightnessctl s 10%-"
            brightnessProc.command = ["bash", "-c", cmd + " && brightnessctl g && brightnessctl m"]
            brightnessProc.running = true
        }
    }

    // Reads brightness after setting it, then shows OSD
    Process {
        id: brightnessProc
        property string _buf: ""
        stdout: SplitParser { onRead: line => { brightnessProc._buf += line + "\n" } }
        onExited: {
            var lines = _buf.trim().split("\n").filter(l => l.length > 0)
            if (lines.length >= 2) {
                var cur = parseInt(lines[lines.length - 2]) || 0
                var max = parseInt(lines[lines.length - 1]) || 1
                osd.showBrightness(Math.round(cur / max * 100))
            }
            _buf = ""
        }
    }

    IpcHandler {
        target: "recorder"
        function toggle(): void {
            if (RecorderService.running) RecorderService.stop()
            else RecorderService.start()
        }
        function start(): void { RecorderService.start() }
        function stop(): void  { RecorderService.stop()  }
    }

    IpcHandler {
        target: "wallpaper"
        function toggle(): void { wps.open = !wps.open }
        function show(): void   { wps.open = true }
        function hide(): void   { wps.open = false }
    }

    // qs ipc call popup toggle <power|media|vpn|audio|bluetooth|network|hue|notifications>
    IpcHandler {
        target: "popup"
        function toggle(name: string): void { Popups.toggle(name, Popups.x, null) }
        function close(): void { Popups.close() }
    }

    IpcHandler {
        target: "sidebar"
        function toggle(): void { sidebar.open = !sidebar.open }
        function show(): void   { sidebar.open = true }
        function hide(): void   { sidebar.open = false }
    }
}
