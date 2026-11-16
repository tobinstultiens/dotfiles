# CLAUDE.md

QuickShell config (bar, sidebar, popups). Tracked in a bare-git dotfiles repo.

## Dotfiles tracking

After creating a new source file, register it:

```bash
config add <new-file-path>
```

`config` is an alias for `git --git-dir=$HOME/.cfg/ --work-tree=$HOME` and takes any git subcommand. Edits to already-tracked files need nothing.

Never `config add` anything under `data/` — it is runtime state and may hold secrets (`data/hue.json` contains the Hue Bridge API key).

## Reloading

- `.qml` edits hot-reload on save.
- Changes to `Qs/qmldir` or `//@ pragma` lines need a restart: `killall qs`. The supervisor (`scripts/qs-supervise.sh`) brings it back in ~2s — never start `qs` by hand.
- Check the result with `qs log | tail` (load errors show up after `Reloading configuration...`).

## Conventions

- Singletons are `pragma Singleton` + `QtObject` root, registered in `Qs/qmldir`; `Timer`/`Process` children go in `property var _impl: Item { ... }`.
- Files under `modules/` need `import Qs` and `import "../.." 1.0` to see `Colors` and the services.
- Sidebar widgets that poll take `active` and only poll while the sidebar is open.
- Shared building blocks live in `modules/common/` (`PopupWindow`, `ToggleSwitch`, `ValueSlider`, `Spinner`, `DataFile`); import with `import "../common"` (services: `import "../modules/common"`). Use `Colors.fontFamily` instead of repeating the font name.
- Bar popups extend `PopupWindow` with a `name` and are opened with `Popups.toggle(name, x, screen)` (or `qs ipc call popup toggle <name>`). Only one is open at a time; add new ones to the list in `shell.qml`.
- Bar pills are one file each in `modules/bar/` and extend `BarPill` (children go in a Row; `interactive: true` adds hover and click signals).
- Runtime state goes through `DataFile { name: "x.json" }` (reads/writes `data/x.json` without spawning a process); don't shell out to `cat`/`python3` for it.
- Anything polled by more than one widget belongs in a service singleton (`services/`), not in the widget — the bar exists once per monitor.
