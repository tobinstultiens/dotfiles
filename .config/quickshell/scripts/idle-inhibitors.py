#!/usr/bin/env python3
"""What is keeping hypridle from firing, as one line of JSON for the sidebar.

    {"hypridle": true, "items": [{"kind": "dbus", "app": "vesktop",
                                  "detail": "Video Wake Lock", "count": 3}, ...]}

hypridle holds off for three kinds of inhibitor, and each has to be asked for
differently:

  wayland  a window with an idle-inhibit object (or an `idleinhibit` window
           rule). Hyprland reports it per window.
  systemd  a logind inhibitor that blocks "idle" (`systemd-inhibit --what=idle`).
           Delay-mode sleep inhibitors don't count and are left out.
  dbus     org.freedesktop.ScreenSaver.Inhibit, which hypridle itself serves.
           It can't be asked who holds one, but it logs every call, so its
           journal is replayed to find the calls that were never undone.

Same three sources as ~/.config/hypr/scripts/check-idle-inhibitors.sh.
"""
import json
import re
import subprocess

DBUS_CALL  = re.compile(r"ScreenSaver inhibit: (true|false) dbus message from (.*) \(owner: (\S+)\) with content (.*)$")
OWNER_GONE = re.compile(r"App with owner (\S+) disconnected")
LOCKS      = re.compile(r"Inhibit locks: (\d+)")


def run(cmd):
    try:
        return subprocess.run(cmd, capture_output=True, text=True, timeout=5).stdout
    except (OSError, subprocess.TimeoutExpired):
        return ""


def load(text, fallback):
    try:
        return json.loads(text)
    except ValueError:
        return fallback


def wayland():
    return [{"kind": "wayland", "app": c.get("class") or c.get("initialClass") or "", "detail": c.get("title", ""), "count": 1}
            for c in load(run(["hyprctl", "clients", "-j"]), [])
            if c.get("inhibitingIdle")]


def systemd():
    return [{"kind": "systemd", "app": r.get("who") or r.get("comm") or "", "detail": r.get("why", ""), "count": 1}
            for r in load(run(["systemd-inhibit", "--list", "--json=short"]), [])
            if r.get("mode") == "block" and "idle" in r.get("what", "").split(":")]


def dbus(pid):
    # Only this hypridle process: an earlier one took its inhibits with it.
    log = run(["journalctl", "--user", "-b", "-u", "hypridle.service", "_PID=" + pid, "-o", "cat", "--no-pager"])

    held = []               # (app, owner, reason) per Inhibit that is still out
    locks = None            # hypridle's own count, which also includes the systemd flag
    via_systemd = False
    released = None

    for line in log.splitlines():
        # An UnInhibit only counted when hypridle knew the cookie, and then
        # its next line is the new lock count.
        pending, released = released, None

        if m := LOCKS.search(line):
            locks = int(m[1])
            if pending in held:
                held.remove(pending)
        elif m := DBUS_CALL.search(line):
            call = (m[2], m[3], m[4])
            if m[1] == "true":
                held.append(call)
            else:
                released = call
        elif m := OWNER_GONE.search(line):
            held = [h for h in held if h[1] != m[1]]
        elif "systemd idle inhibit active" in line:
            via_systemd = True
        elif "systemd idle inhibit inactive" in line:
            via_systemd = False

    # Trust hypridle's count over the replay: nothing held means nothing held,
    # and locks the log can't account for (journal rotated away) are shown too.
    unknown = 0
    if locks is not None:
        mine = locks - (1 if via_systemd else 0)
        if mine <= 0:
            held = []
        unknown = max(0, mine - len(held))

    counts = {}
    for app, _owner, reason in held:
        name = app.rsplit("/", 1)[-1] if app.startswith("/") else app
        counts[(name, reason)] = counts.get((name, reason), 0) + 1

    items = [{"kind": "dbus", "app": app, "detail": reason, "count": n} for (app, reason), n in counts.items()]
    if unknown:
        items.append({"kind": "dbus", "app": "", "detail": "Taken before hypridle's log begins", "count": unknown})
    return items


def main():
    pids = run(["pgrep", "-x", "hypridle"]).split()
    items = wayland() + (dbus(pids[0]) if pids else []) + systemd()
    print(json.dumps({"hypridle": bool(pids), "items": items}))


if __name__ == "__main__":
    main()
